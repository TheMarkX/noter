import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:noter/services/autosave_service.dart';
import 'package:noter/services/file_service.dart';
import 'package:noter/services/rename_crash_injector.dart';
import 'package:noter/services/rename_crash_point.dart';

class SimulatedCrash implements Exception {
  final RenameCrashPoint point;

  SimulatedCrash(this.point);

  @override
  String toString() => 'Simulated crash at $point';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDirectory;
  late Directory documentsDirectory;
  late Directory recoveryDirectory;
  late FileService fileService;

  const oldName = 'Old Note';
  const newName = 'Renamed Note';

  const oldFileName = '$oldName.md';
  const newFileName = '$newName.md';

  const originalContent = '# Original note';
  const recoveryContent = '# Recovered note';

  Future<AutosaveService> createService({
    RenameCrashInjector injector = const RenameCrashInjector(),
  }) async {
    return AutosaveService(
      fileService: fileService,
      recoveryDirectory: recoveryDirectory,
      crashInjector: injector,
    );
  }

  Future<void> createFreshFilesystem() async {
    tempDirectory = await Directory.systemTemp.createTemp(
      'noter_recovery_test_',
    );

    documentsDirectory = Directory('${tempDirectory.path}/documents');

    recoveryDirectory = Directory('${tempDirectory.path}/recovery');

    await documentsDirectory.create(recursive: true);
    await recoveryDirectory.create(recursive: true);

    fileService = FileService(documentsDirectory: documentsDirectory);
  }

  Future<void> createInitialState() async {
    await fileService.write(oldFileName, originalContent);

    final service = await createService();

    await service.initialize();

    await service.saveRecoveryDraft(oldFileName, recoveryContent, revision: 1);
  }

  Future<void> verifySuccessfulRecovery() async {
    // Simulate a fresh application process.
    AutosaveService.resetForTesting();

    final restartedService = await createService();

    await restartedService.initialize();

    // The renamed Markdown file must exist.
    final renamedMarkdown = File('${documentsDirectory.path}/$newFileName');

    expect(
      await renamedMarkdown.exists(),
      isTrue,
      reason: 'The renamed Markdown file should exist.',
    );

    // The original Markdown file must no longer exist.
    final oldMarkdown = File('${documentsDirectory.path}/$oldFileName');

    expect(
      await oldMarkdown.exists(),
      isFalse,
      reason: 'The old Markdown file should not remain.',
    );

    // The recovery draft must exist under the new filename.
    final newDraft = await restartedService.getRecoveryDraft(newFileName);

    expect(
      newDraft,
      isNotNull,
      reason: 'The recovery draft should exist after migration.',
    );

    expect(newDraft!.fileName, newFileName);
    expect(newDraft.content, recoveryContent);

    // The original recovery draft must no longer exist.
    final oldDraft = await restartedService.getRecoveryDraft(oldFileName);

    expect(
      oldDraft,
      isNull,
      reason: 'The old recovery draft should have been migrated.',
    );
  }

  setUp(() async {
    AutosaveService.resetForTesting();
    await createFreshFilesystem();
  });

  tearDown(() async {
    AutosaveService.resetForTesting();

    if (await tempDirectory.exists()) {
      await tempDirectory.delete(recursive: true);
    }
  });

  group('Recovery rename integrity', () {
    test('renames Markdown and recovery draft successfully', () async {
      await createInitialState();

      final service = await createService();

      await service.renameNoteWithRecovery(oldName, newName);

      await verifySuccessfulRecovery();
    });

    test(
      'recovers correctly after a crash at every transaction phase',
      () async {
        final crashPoints = RenameCrashPoint.values;

        for (final crashPoint in crashPoints) {
          // Each crash point must use an independent filesystem.
          AutosaveService.resetForTesting();

          if (await tempDirectory.exists()) {
            await tempDirectory.delete(recursive: true);
          }

          await createFreshFilesystem();

          await createInitialState();

          final crashingService = await createService(
            injector: RenameCrashInjector(
              hook: (point) async {
                if (point == crashPoint) {
                  throw SimulatedCrash(point);
                }
              },
            ),
          );

          // Interrupt the rename at the selected transaction phase.
          await expectLater(
            crashingService.renameNoteWithRecovery(oldName, newName),
            throwsA(
              isA<SimulatedCrash>().having(
                (error) => error.point,
                'crash point',
                crashPoint,
              ),
            ),
            reason: 'Expected simulated crash at $crashPoint.',
          );

          // Restart and verify that recovery completes successfully.
          await verifySuccessfulRecovery();
        }
      },
    );

    test(
      'recovery is idempotent when initialization runs repeatedly',
      () async {
        await createInitialState();

        final crashingService = await createService(
          injector: RenameCrashInjector(
            hook: (point) async {
              if (point == RenameCrashPoint.afterMarkdownRenamed) {
                throw SimulatedCrash(point);
              }
            },
          ),
        );

        await expectLater(
          crashingService.renameNoteWithRecovery(oldName, newName),
          throwsA(isA<SimulatedCrash>()),
        );

        // First simulated application restart.
        AutosaveService.resetForTesting();

        final restartedService = await createService();

        await restartedService.initialize();

        // Second restart: recovery must remain idempotent.
        AutosaveService.resetForTesting();

        final secondRestart = await createService();

        await secondRestart.initialize();

        final markdown = File('${documentsDirectory.path}/$newFileName');

        expect(await markdown.exists(), isTrue);

        final draft = await secondRestart.getRecoveryDraft(newFileName);

        expect(draft, isNotNull);
        expect(draft!.content, recoveryContent);

        final oldDraft = await secondRestart.getRecoveryDraft(oldFileName);

        expect(oldDraft, isNull);
      },
    );

    test(
      'does not lose the recovery draft when the source draft is deleted',
      () async {
        await createInitialState();

        final crashingService = await createService(
          injector: RenameCrashInjector(
            hook: (point) async {
              if (point == RenameCrashPoint.afterSourceDraftDeleted) {
                throw SimulatedCrash(point);
              }
            },
          ),
        );

        await expectLater(
          crashingService.renameNoteWithRecovery(oldName, newName),
          throwsA(isA<SimulatedCrash>()),
        );

        await verifySuccessfulRecovery();
      },
    );

    test('preserves the journal when recovery cannot complete', () async {
      await createInitialState();

      final crashingService = await createService(
        injector: RenameCrashInjector(
          hook: (point) async {
            if (point == RenameCrashPoint.afterJournalPrepared) {
              throw SimulatedCrash(point);
            }
          },
        ),
      );

      await expectLater(
        crashingService.renameNoteWithRecovery(oldName, newName),
        throwsA(isA<SimulatedCrash>()),
      );

      final journal = File('${recoveryDirectory.path}/rename_journal.json');

      expect(
        await journal.exists(),
        isTrue,
        reason: 'An incomplete transaction must retain its journal.',
      );
    });
  });
}
