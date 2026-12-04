import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../models/recovery_draft.dart';
import 'file_service.dart';
import 'rename_crash_injector.dart';
import 'rename_crash_point.dart';

class AutosaveService {
  AutosaveService({
    FileService? fileService,
    Directory? recoveryDirectory,
    RenameCrashInjector crashInjector = const RenameCrashInjector(),
  }) : _fileService = fileService ?? FileService(),
       _recoveryDirectoryOverride = recoveryDirectory,
       _crashInjector = crashInjector;

  final FileService _fileService;
  final Directory? _recoveryDirectoryOverride;
  final RenameCrashInjector _crashInjector;

  // ------------------------------------------------------------
  // SERIALIZATION
  // ------------------------------------------------------------

  static Future<void> _operationQueue = Future<void>.value();

  static Future<void>? _initialization;

  static final Map<String, int> _latestRevisions = {};

  static final Set<String> _retiredFileNames = {};

  Future<T> _runExclusive<T>(Future<T> Function() action) {
    final completer = Completer<T>();

    _operationQueue = _operationQueue.then((_) async {
      try {
        completer.complete(await action());
      } catch (error, stackTrace) {
        completer.completeError(error, stackTrace);
      }
    });

    return completer.future;
  }

  /// Resets static state between isolated tests.
  ///
  /// Only call this after all outstanding operations have completed.
  static void resetForTesting() {
    _operationQueue = Future<void>.value();
    _initialization = null;
    _latestRevisions.clear();
    _retiredFileNames.clear();
  }

  // ------------------------------------------------------------
  // INITIALIZATION
  // ------------------------------------------------------------

  Future<void> initialize() {
    return _initialization ??= _runExclusive(_recoverPendingRename).catchError((
      Object error,
      StackTrace stackTrace,
    ) {
      _initialization = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<void> _ensureInitialized() async {
    await initialize();
  }

  // ------------------------------------------------------------
  // STORAGE
  // ------------------------------------------------------------

  Future<Directory> _getRecoveryDirectory() async {
    final directory =
        _recoveryDirectoryOverride ??
        Directory(
          '${(await getApplicationSupportDirectory()).path}'
          '/noter_recovery',
        );

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<File> _getRecoveryFile(String fileName) async {
    final directory = await _getRecoveryDirectory();

    final encodedName = base64Url.encode(utf8.encode(fileName));

    return File('${directory.path}/$encodedName.json');
  }

  Future<File> _getJournalFile() async {
    final directory = await _getRecoveryDirectory();
    return File('${directory.path}/rename_journal.json');
  }

  Future<File> _getJournalTemp() async {
    final directory = await _getRecoveryDirectory();
    return File('${directory.path}/rename_journal.tmp');
  }

  Future<File> _getJournalBackup() async {
    final directory = await _getRecoveryDirectory();
    return File('${directory.path}/rename_journal.bak');
  }

  // ------------------------------------------------------------
  // FILE VALIDATION
  // ------------------------------------------------------------

  Future<Map<String, dynamic>?> _readValidJournal(File file) async {
    if (!await file.exists()) return null;

    try {
      final content = await file.readAsString();
      final decoded = jsonDecode(content);

      if (decoded is! Map<String, dynamic>) return null;

      final oldName = decoded['oldName'];
      final newName = decoded['newName'];

      if (oldName is! String ||
          newName is! String ||
          oldName.isEmpty ||
          newName.isEmpty) {
        return null;
      }

      return decoded;
    } catch (_) {
      return null;
    }
  }

  // ------------------------------------------------------------
  // JOURNAL WRITES
  // ------------------------------------------------------------

  Future<void> _writeJournal(Map<String, dynamic> journal) async {
    final file = await _getJournalFile();
    final temporary = await _getJournalTemp();
    final backup = await _getJournalBackup();

    if (await temporary.exists()) {
      await temporary.delete();
    }

    await temporary.writeAsString(jsonEncode(journal), flush: true);

    if (await backup.exists()) {
      await backup.delete();
    }

    if (await file.exists()) {
      await file.rename(backup.path);
    }

    try {
      await temporary.rename(file.path);

      if (await backup.exists()) {
        await backup.delete();
      }
    } catch (_) {
      if (await backup.exists() && !await file.exists()) {
        await backup.rename(file.path);
      }

      rethrow;
    }
  }

  Future<Map<String, dynamic>?> _readJournal() async {
    final file = await _getJournalFile();
    final temporary = await _getJournalTemp();
    final backup = await _getJournalBackup();

    final current = await _readValidJournal(file);

    if (current != null) return current;

    final pending = await _readValidJournal(temporary);

    if (pending != null) return pending;

    final previous = await _readValidJournal(backup);

    if (previous != null) return previous;

    final artifactsExist =
        await file.exists() ||
        await temporary.exists() ||
        await backup.exists();

    if (artifactsExist) {
      throw const FormatException(
        'Rename journal exists but no valid journal could be read.',
      );
    }

    return null;
  }

  Future<void> _deleteJournal() async {
    final file = await _getJournalFile();
    final temporary = await _getJournalTemp();
    final backup = await _getJournalBackup();

    // If interrupted, an older journal may remain.
    // Replaying the transaction is designed to be idempotent.
    for (final candidate in [file, temporary, backup]) {
      if (await candidate.exists()) {
        await candidate.delete();
      }
    }
  }

  // ------------------------------------------------------------
  // RECOVERY FILE REPLACEMENT
  // ------------------------------------------------------------

  Future<void> _writeAtomically(File destination, List<int> bytes) async {
    final temporary = File('${destination.path}.tmp');
    final backup = File('${destination.path}.bak');

    try {
      // Restore a backup if replacement was interrupted after
      // the original destination was moved.
      if (!await destination.exists() && await backup.exists()) {
        await backup.rename(destination.path);
      }

      if (await temporary.exists()) {
        await temporary.delete();
      }

      await temporary.writeAsBytes(bytes, flush: true);

      if (await backup.exists()) {
        await backup.delete();
      }

      if (await destination.exists()) {
        await destination.rename(backup.path);
      }

      try {
        await temporary.rename(destination.path);
      } catch (_) {
        if (await backup.exists() && !await destination.exists()) {
          await backup.rename(destination.path);
        }

        rethrow;
      }

      if (await backup.exists()) {
        await backup.delete();
      }
    } catch (_) {
      // Preserve a backup if replacement fails.
      rethrow;
    }
  }

  // ------------------------------------------------------------
  // JOURNALED MARKDOWN + RECOVERY RENAME
  // ------------------------------------------------------------

  Future<void> renameNoteWithRecovery(String oldName, String newName) async {
    await _ensureInitialized();

    await _runExclusive(() async {
      if (oldName == newName) return;

      final oldFileName = '$oldName.md';
      final newFileName = '$newName.md';

      if (!await _fileService.noteExists(oldName)) {
        throw FileSystemException('Original note does not exist', oldFileName);
      }

      if (await _fileService.noteExists(newName)) {
        throw FileSystemException(
          'Destination note already exists',
          newFileName,
        );
      }

      final destinationDraft = await _getRecoveryFile(newFileName);

      if (await destinationDraft.exists()) {
        throw FileSystemException(
          'Destination recovery draft already exists',
          destinationDraft.path,
        );
      }

      // Write-ahead journal must exist before modifying Markdown.
      await _writeJournal({
        'oldName': oldName,
        'newName': newName,
        'phase': 'prepared',
      });

      await _crashInjector.hit(RenameCrashPoint.afterJournalPrepared);

      await _completeRename(oldName, newName);
    });
  }

  Future<void> _completeRename(String oldName, String newName) async {
    final oldFileName = '$oldName.md';
    final newFileName = '$newName.md';

    // ----------------------------------------------------------
    // PHASE 1: RECONCILE MARKDOWN FILES
    // ----------------------------------------------------------

    final oldExists = await _fileService.noteExists(oldName);
    final newExists = await _fileService.noteExists(newName);

    if (oldExists && !newExists) {
      await _fileService.renameNote(oldName, newName);

      await _crashInjector.hit(RenameCrashPoint.afterMarkdownRenamed);
    } else if (!oldExists && newExists) {
      // Markdown rename already completed.
    } else {
      throw FileSystemException(
        'Cannot safely reconcile note rename',
        '$oldFileName -> $newFileName',
      );
    }
    await _writeJournal({
      'oldName': oldName,
      'newName': newName,
      'phase': 'markdown_committed',
    });

    await _crashInjector.hit(RenameCrashPoint.afterJournalMarkdownRenamed);

    // ----------------------------------------------------------
    // PHASE 2: RECONCILE RECOVERY DRAFTS
    // ----------------------------------------------------------

    final source = await _getRecoveryFile(oldFileName);
    final destination = await _getRecoveryFile(newFileName);

    final sourceExists = await source.exists();
    final destinationExists = await destination.exists();

    if (sourceExists && !destinationExists) {
      final content = await source.readAsString();
      final decoded = jsonDecode(content);

      if (decoded is! Map<String, dynamic>) {
        throw const FormatException(
          'Invalid recovery draft during rename migration.',
        );
      }

      final migratedDraft = RecoveryDraft(
        fileName: newFileName,
        content: decoded['content'] as String,
        savedAt: DateTime.parse(decoded['savedAt'] as String),
      );

      final migratedBytes = utf8.encode(jsonEncode(migratedDraft.toJson()));

      await _writeAtomically(destination, migratedBytes);

      await _crashInjector.hit(RenameCrashPoint.afterRecoveryDraftCopied);
    } else if (sourceExists && destinationExists) {

      if (sourceExists && destinationExists) {
        final sourceContent =
            jsonDecode(await source.readAsString()) as Map<String, dynamic>;

        final destinationContent =
            jsonDecode(await destination.readAsString())
                as Map<String, dynamic>;

        final sameContent =
            sourceContent['content'] == destinationContent['content'] &&
            sourceContent['savedAt'] == destinationContent['savedAt'] &&
            destinationContent['fileName'] == newFileName;

        if (!sameContent) {
          throw FileSystemException(
            'Recovery drafts differ during migration',
            destination.path,
          );
        }
      }
    }

    // Destination-only means migration already completed.
    // Neither file means no recovery draft existed.

    await _writeJournal({
      'oldName': oldName,
      'newName': newName,
      'phase': 'draft_committed',
    });

    await _crashInjector.hit(RenameCrashPoint.afterJournalRecoveryCopied);

    // ----------------------------------------------------------
    // PHASE 3: REMOVE ORIGINAL DRAFT
    // ----------------------------------------------------------

    if (await source.exists()) {
      await source.delete();
    }

    await _crashInjector.hit(RenameCrashPoint.afterSourceDraftDeleted);

    await _writeJournal({
      'oldName': oldName,
      'newName': newName,
      'phase': 'source_deleted',
    });

    // ----------------------------------------------------------
    // PHASE 4: COMPLETE TRANSACTION
    // ----------------------------------------------------------

    final oldRevision = _latestRevisions.remove(oldFileName);

    if (oldRevision != null) {
      _latestRevisions[newFileName] = oldRevision;
    }

    _retiredFileNames.add(oldFileName);
    _retiredFileNames.remove(newFileName);

    await _crashInjector.hit(RenameCrashPoint.beforeJournalDeleted);

    await _deleteJournal();
  }

  // ------------------------------------------------------------
  // STARTUP JOURNAL RECONCILIATION
  // ------------------------------------------------------------

  Future<void> _recoverPendingRename() async {
    final journal = await _readJournal();

    if (journal == null) return;

    final oldName = journal['oldName'] as String;
    final newName = journal['newName'] as String;

    if (oldName == newName) {
      await _deleteJournal();
      return;
    }

    await _completeRename(oldName, newName);
  }

  // ------------------------------------------------------------
  // RECOVERY DRAFT SAVE
  // ------------------------------------------------------------

  Future<void> saveRecoveryDraft(
    String fileName,
    String content, {
    int revision = 0,
  }) async {
    await _ensureInitialized();

    if (_retiredFileNames.contains(fileName)) return;

    final latest = _latestRevisions[fileName] ?? -1;

    if (revision < latest) return;

    _latestRevisions[fileName] = revision;

    await _runExclusive(() async {
      if (_retiredFileNames.contains(fileName)) return;

      if (_latestRevisions[fileName] != revision) return;

      final draft = RecoveryDraft(
        fileName: fileName,
        content: content,
        savedAt: DateTime.now(),
      );

      final file = await _getRecoveryFile(fileName);

      await _writeAtomically(file, utf8.encode(jsonEncode(draft.toJson())));
    });
  }

  // ------------------------------------------------------------
  // RECOVERY DRAFT READ
  // ------------------------------------------------------------

  Future<RecoveryDraft?> getRecoveryDraft(String fileName) async {
    await _ensureInitialized();

    return _runExclusive(() async {
      final file = await _getRecoveryFile(fileName);

      if (!await file.exists()) return null;

      try {
        final content = await file.readAsString();
        final decoded = jsonDecode(content);

        if (decoded is! Map<String, dynamic>) {
          throw const FormatException('Invalid recovery draft format.');
        }

        return RecoveryDraft.fromJson(decoded);
      } catch (error) {
        // Preserve the file for diagnosis or manual recovery.
        throw FormatException(
          'Could not read recovery draft for "$fileName": $error',
        );
      }
    });
  }

  // ------------------------------------------------------------
  // RECOVERY DRAFT DELETE
  // ------------------------------------------------------------

  Future<void> deleteRecoveryDraft(String fileName) async {
    await _ensureInitialized();

    await _runExclusive(() async {
      final file = await _getRecoveryFile(fileName);

      if (await file.exists()) {
        await file.delete();
      }

      _latestRevisions.remove(fileName);
      _retiredFileNames.remove(fileName);
    });
  }
}
