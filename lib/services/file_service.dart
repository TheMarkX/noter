import 'dart:io';

import 'package:path_provider/path_provider.dart';

class FileService {
  FileService({Directory? documentsDirectory})
    : _documentsDirectory = documentsDirectory;

  final Directory? _documentsDirectory;

  // ------------------------------------------------------------
  // STORAGE
  // ------------------------------------------------------------

  Future<Directory> _getDirectory() async {
    final directory =
        _documentsDirectory ?? await getApplicationDocumentsDirectory();

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    return directory;
  }

  Future<File> _getNoteFile(String fileName) async {
    _validateFileName(fileName);

    final directory = await _getDirectory();

    return File('${directory.path}/$fileName');
  }

  void _validateFileName(String fileName) {
    if (fileName.isEmpty ||
        fileName == '.' ||
        fileName == '..' ||
        fileName.contains('/') ||
        fileName.contains(r'\') ||
        fileName.contains('\u0000')) {
      throw ArgumentError.value(fileName, 'fileName', 'Invalid note filename.');
    }
  }

  void _validateNoteName(String name) {
    if (name.isEmpty ||
        name == '.' ||
        name == '..' ||
        name.contains('/') ||
        name.contains(r'\') ||
        name.contains('\u0000')) {
      throw ArgumentError.value(name, 'name', 'Invalid note name.');
    }
  }

  // ------------------------------------------------------------
  // LEGACY MIGRATION
  // ------------------------------------------------------------

  /// Migrates the old two-file system into unified Markdown files.
  ///
  /// Existing unified files are preserved.
  /// Legacy files are deleted only after successful verification.
  Future<void> migrateLegacyFiles() async {
    final directory = await _getDirectory();

    final files = await directory.list().toList();
    final names = <String>{};

    for (final entity in files) {
      if (entity is! File) continue;

      final path = entity.uri.pathSegments.last;

      if (path.endsWith('.rough.md')) {
        names.add(path.substring(0, path.length - '.rough.md'.length));
      } else if (path.endsWith('.notes.md')) {
        names.add(path.substring(0, path.length - '.notes.md'.length));
      }
    }

    for (final name in names) {
      _validateNoteName(name);

      final unifiedFile = File('${directory.path}/$name.md');

      final roughFile = File('${directory.path}/$name.rough.md');

      final notesFile = File('${directory.path}/$name.notes.md');

      if (!await unifiedFile.exists()) {
        String content = '';

        // Prefer the original editable Markdown source.
        if (await roughFile.exists()) {
          content = await roughFile.readAsString();
        } else if (await notesFile.exists()) {
          content = await notesFile.readAsString();
        }

        // Create and verify the unified file before deleting
        // the legacy files.
        await unifiedFile.writeAsString(content, flush: true);

        if (!await unifiedFile.exists() ||
            await unifiedFile.readAsString() != content) {
          throw FileSystemException(
            'Migration failed for $name',
            unifiedFile.path,
          );
        }
      }

      // Remove legacy files only after successful migration.
      if (await roughFile.exists()) {
        await roughFile.delete();
      }

      if (await notesFile.exists()) {
        await notesFile.delete();
      }
    }
  }

  // ------------------------------------------------------------
  // NOTE LISTING
  // ------------------------------------------------------------

  Future<List<String>> getNotes() async {
    final directory = await _getDirectory();

    await migrateLegacyFiles();

    final files = await directory.list().toList();

    final names = files
        .whereType<File>()
        .where((file) {
          final name = file.uri.pathSegments.last;

          return name.endsWith('.md') &&
              !name.endsWith('.rough.md') &&
              !name.endsWith('.notes.md');
        })
        .map((file) {
          final name = file.uri.pathSegments.last;

          return name.substring(0, name.length - 3);
        })
        .toList();

    names.sort();

    return names;
  }

  // ------------------------------------------------------------
  // NOTE CREATION
  // ------------------------------------------------------------

  Future<String> getNextUntitledName() async {
    final directory = await _getDirectory();

    var number = 1;

    while (true) {
      final name = number == 1 ? 'Untitled' : 'Untitled $number';

      final file = File('${directory.path}/$name.md');

      if (!await file.exists()) {
        return name;
      }

      number++;
    }
  }

  Future<File> createNewNote() async {
    final directory = await _getDirectory();

    final name = await getNextUntitledName();

    final file = File('${directory.path}/$name.md');

    await file.create(exclusive: true);

    return file;
  }

  // ------------------------------------------------------------
  // NOTE EXISTENCE
  // ------------------------------------------------------------

  Future<bool> noteExists(String name) async {
    _validateNoteName(name);

    final file = await _getNoteFile('$name.md');

    return file.exists();
  }

  // ------------------------------------------------------------
  // NOTE READ / WRITE
  // ------------------------------------------------------------

  Future<void> write(String filename, String content) async {
    final file = await _getNoteFile(filename);

    await file.writeAsString(content, flush: true);
  }

  Future<String> read(String filename) async {
    final file = await _getNoteFile(filename);

    if (!await file.exists()) {
      return '';
    }

    return file.readAsString();
  }

  Future<DateTime> getLastModified(String fileName) async {
    final file = await _getNoteFile(fileName);

    if (!await file.exists()) {
      return DateTime.fromMillisecondsSinceEpoch(0);
    }

    return (await file.stat()).modified;
  }

  // ------------------------------------------------------------
  // NOTE RENAMING
  // ------------------------------------------------------------

  /// Renames a note using its base name (without .md).
  Future<void> rename(String oldName, String newName) async {
    _validateNoteName(oldName);
    _validateNoteName(newName);

    final directory = await _getDirectory();

    final oldFile = File('${directory.path}/$oldName.md');

    final newFile = File('${directory.path}/$newName.md');

    if (!await oldFile.exists()) {
      throw FileSystemException('Note does not exist', oldFile.path);
    }

    if (await newFile.exists()) {
      throw FileSystemException(
        'A note with this name already exists',
        newFile.path,
      );
    }

    await oldFile.rename(newFile.path);
  }

  Future<void> renameNote(String oldName, String newName) async {
    await rename(oldName, newName);
  }

  // ------------------------------------------------------------
  // NOTE DELETION
  // ------------------------------------------------------------

  Future<void> delete(String name) async {
    _validateNoteName(name);

    final file = await _getNoteFile('$name.md');

    if (await file.exists()) {
      await file.delete();
    }
  }

  // ------------------------------------------------------------
  // UTILITIES
  // ------------------------------------------------------------

  String getBaseName(String fileName) {
    return fileName.endsWith('.md')
        ? fileName.substring(0, fileName.length - 3)
        : fileName;
  }

  Future<Directory> getDirectory() async {
    return _getDirectory();
  }
}
