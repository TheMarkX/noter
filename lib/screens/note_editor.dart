import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../models/recovery_draft.dart';
// import '../models/save_status.dart';

import '../services/autosave_service.dart';
import '../services/file_service.dart';
import '../services/favourites_service.dart';
import '../services/share_service.dart';
import '../services/pdf_service.dart';
import '../services/settings_service.dart';

import '../widgets/rename_dialog.dart';

// import '../widgets/save_status_indicator.dart';

enum UnsavedChangesAction { save, discard, cancel }

class NoteEditor extends StatefulWidget {
  final String fileName;

  // Called when the note is renamed.
  final ValueChanged<String>? onRenamed;

  // Called after a successful save.
  final void Function(String fileName, DateTime modified)? onSaved;

  const NoteEditor({
    super.key,
    required this.fileName,
    this.onRenamed,
    this.onSaved,
  });

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  final FileService fileService = FileService();
  final FavoritesService favoritesService = FavoritesService();
  final ShareService shareService = ShareService();
  final PdfService pdfService = PdfService();
  final AutosaveService autosaveService = AutosaveService();
  final SettingsService settingsService = SettingsService.instance;

  final TextEditingController controller = TextEditingController();

  bool isLoading = true;
  bool isSaving = false;
  bool isExporting = false;
  bool isNavigatingBack = false;
  bool hasEditedContent = false;

  // Global autosave preference.
  bool get isAutosaveEnabled => settingsService.isAutosaveEnabled;

  int _recoveryRevision = 0;

  // Current save status.
  // SaveStatus saveStatus = SaveStatus.saved;

  // Debounce timers.
  Timer? _autosaveTimer;
  Timer? _recoveryTimer;

  static const Duration autosaveDelay = Duration(seconds: 1);
  static const Duration recoveryDelay = Duration(milliseconds: 400);

  late String currentFileName;

  String get noteName => fileService.getBaseName(currentFileName);

  @override
  void initState() {
    super.initState();

    currentFileName = widget.fileName;

    settingsService.addListener(_onAutosavePreferenceChanged);

    loadFile();
  }

  // ------------------------------------------------------------
  // GLOBAL AUTOSAVE PREFERENCE
  // ------------------------------------------------------------
  Future<UnsavedChangesAction> _showUnsavedChangesDialog() async {
    final result = await showDialog<UnsavedChangesAction>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Unsaved changes'),
          content: const Text(
            'You have unsaved changes in this note. '
            'Would you like to save them before continuing?',
          ),
          actions: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () {
                          Navigator.pop(
                            dialogContext,
                            UnsavedChangesAction.save,
                          );
                        },
                        child: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            'Save Changes',
                            maxLines: 1,
                            softWrap: false,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          Navigator.pop(
                            dialogContext,
                            UnsavedChangesAction.discard,
                          );
                        },
                        child: const Text('Discard'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext, UnsavedChangesAction.cancel);
                  },
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ],
        );
      },
    );

    return result ?? UnsavedChangesAction.cancel;
  }

  void _onAutosavePreferenceChanged() {
    if (!mounted) return;

    setState(() {});

    if (isAutosaveEnabled) {
      if (hasEditedContent) {
        _scheduleAutosave();
        _scheduleRecoveryDraft();
      }
    } else {
      _autosaveTimer?.cancel();
      _recoveryTimer?.cancel();

      // Remove any existing recovery draft.
      autosaveService.deleteRecoveryDraft(currentFileName);
    }
  }

  Future<void> toggleAutosave() async {
    final newValue = !isAutosaveEnabled;

    try {
      await settingsService.setAutosaveEnabled(newValue);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Autosave ${newValue ? 'enabled' : 'disabled'}'),
          duration: const Duration(seconds: 1),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to update autosave preference')),
      );
    }
  }

  Future<void> manuallySaveNote() async {
    if (isLoading || isSaving || isExporting || isNavigatingBack) {
      return;
    }

    await saveFile(showMessage: true);
  }
  // ------------------------------------------------------------
  // LOAD NOTE AND RECOVERY
  // ------------------------------------------------------------

  Future<void> loadFile() async {
    try {
      // Load the persisted application settings first.
      await settingsService.ready;
      await autosaveService.initialize();

      final text = await fileService.read(currentFileName);

      RecoveryDraft? recoveryDraft;

      if (isAutosaveEnabled) {
        recoveryDraft = await autosaveService.getRecoveryDraft(currentFileName);
      } else {
        // Never restore recovery drafts while autosave is disabled.
        await autosaveService.deleteRecoveryDraft(currentFileName);
      }

      String finalContent = text;
      bool recovered = false;

      if (recoveryDraft != null) {
        if (recoveryDraft.content == text) {
          // The Markdown file already contains the recovered content.
          await autosaveService.deleteRecoveryDraft(currentFileName);
        } else {
          if (!mounted) return;

          final shouldRecover = await showDialog<bool>(
            context: context,
            barrierDismissible: false,
            builder: (dialogContext) {
              return AlertDialog(
                title: const Text('Recover unsaved changes?'),
                content: const Text(
                  'Noter found a recovery draft from an earlier '
                  'editing session. Would you like to restore it?',
                ),
                actions: [
                  TextButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, false);
                    },
                    child: const Text('Discard'),
                  ),
                  FilledButton(
                    onPressed: () {
                      Navigator.pop(dialogContext, true);
                    },
                    child: const Text('Recover'),
                  ),
                ],
              );
            },
          );

          if (!mounted) return;

          if (shouldRecover == true) {
            finalContent = recoveryDraft.content;
            recovered = true;
          } else {
            await autosaveService.deleteRecoveryDraft(currentFileName);
          }
        }
      }

      if (!mounted) return;

      controller.text = finalContent;

      setState(() {
        isLoading = false;
        hasEditedContent = recovered;
      });

      if (recovered) {
        // Establish a new revision for the restored content.
        _recoveryRevision++;

        if (isAutosaveEnabled) {
          _scheduleRecoveryDraft();
          _scheduleAutosave();
        }

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Recovery draft restored')),
        );
      }
    } catch (_) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to load note')));
    }
  }

  // ------------------------------------------------------------
  // TEXT CHANGES
  // ------------------------------------------------------------

  void _onTextChanged() {
    hasEditedContent = true;
    _recoveryRevision++;

    if (isAutosaveEnabled) {
      _scheduleRecoveryDraft();
      _scheduleAutosave();
    } else {
      _recoveryTimer?.cancel();
      _autosaveTimer?.cancel();
    }
  }

  // ------------------------------------------------------------
  // RECOVERY DRAFT
  // ------------------------------------------------------------

  void _scheduleRecoveryDraft() {
    if (!isAutosaveEnabled) return;

    _recoveryTimer?.cancel();

    final fileName = currentFileName;
    final content = controller.text;
    final revision = _recoveryRevision;

    _recoveryTimer = Timer(recoveryDelay, () async {
      if (!mounted || !isAutosaveEnabled) return;

      try {
        await autosaveService.saveRecoveryDraft(
          fileName,
          content,
          revision: revision,
        );
      } catch (_) {
        // Recovery failure must not crash the editor.
      }
    });
  }

  // ------------------------------------------------------------
  // DEBOUNCED AUTOSAVE
  // ------------------------------------------------------------

  void _scheduleAutosave() {
    if (!isAutosaveEnabled) return;

    _autosaveTimer?.cancel();

    _autosaveTimer = Timer(autosaveDelay, () {
      _performAutosave();
    });
  }

  Future<void> _performAutosave() async {
    if (!isAutosaveEnabled || !hasEditedContent) return;

    if (isLoading || isSaving || isExporting || isNavigatingBack) {
      _scheduleAutosave();
      return;
    }

    await saveFile(showMessage: false);
  }

  // ------------------------------------------------------------
  // SAVE NOTE
  // ------------------------------------------------------------

  Future<bool> saveFile({bool showMessage = true}) async {
    if (isSaving || isLoading || isExporting) return false;

    final fileName = currentFileName;
    final content = controller.text;

    _autosaveTimer?.cancel();
    _recoveryTimer?.cancel();

    setState(() {
      isSaving = true;
      // saveStatus = SaveStatus.saving;
    });

    bool saveSucceeded = false;
    bool contentChangedDuringSave = false;

    try {
      await fileService.write(fileName, content);

      final modified = await fileService.getLastModified(fileName);

      saveSucceeded = true;

      contentChangedDuringSave = controller.text != content;

      if (!contentChangedDuringSave) {
        hasEditedContent = false;

        // Recovery cleanup must not invalidate a successful save.
        try {
          await autosaveService.deleteRecoveryDraft(fileName);
        } catch (_) {
          // A stale recovery draft can be cleaned up later.
        }
      } else {
        hasEditedContent = true;
      }

      if (!mounted) return true;

      widget.onSaved?.call(fileName, modified);

      // setState(() {
      //   saveStatus = contentChangedDuringSave
      //       ? SaveStatus.unsaved
      //       : SaveStatus.saved;
      // });

      if (showMessage) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Note saved'),
            duration: Duration(seconds: 1),
          ),
        );
      }

      return true;
    } catch (_) {
      // Preserve the latest content if the actual save fails.
      try {
        await autosaveService.saveRecoveryDraft(
          fileName,
          controller.text,
          revision: _recoveryRevision,
        );
      } catch (_) {
        // Recovery failure should not hide the original save error.
      }

      if (!mounted) return false;

      setState(() {
        // saveStatus = SaveStatus.error;
      });

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to save')));

      return false;
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });

        // The user may have continued typing during the save.
        if (saveSucceeded && contentChangedDuringSave && isAutosaveEnabled) {
          _scheduleRecoveryDraft();
          _scheduleAutosave();
        }
      }
    }
  }

  // ------------------------------------------------------------
  // RENAME NOTE
  // ------------------------------------------------------------

  Future<void> renameFile() async {
    if (isLoading || isSaving || isExporting || isNavigatingBack) {
      return;
    }

    final oldName = noteName;

    final newName = await showRenameDialog(context, oldName);

    if (!mounted || newName == null) return;

    final trimmedName = newName.trim();

    if (trimmedName.isEmpty || trimmedName == oldName) return;

    try {
      // Save pending editor changes before starting the rename transaction.
      if (isAutosaveEnabled && hasEditedContent) {
        final saved = await saveFile(showMessage: false);

        if (!saved || !mounted) return;
      }

      final oldFileName = currentFileName;
      final newFileName = '$trimmedName.md';

      // Prevent delayed timers from writing against the old filename.
      _autosaveTimer?.cancel();
      _recoveryTimer?.cancel();

      // The service handles both Markdown and recovery-draft migration.
      if (isAutosaveEnabled) {
        await autosaveService.renameNoteWithRecovery(oldName, trimmedName);
      } else {
        // Without autosave, rename the Markdown file directly and
        // remove any stale recovery drafts associated with either name.
        await fileService.rename(oldName, trimmedName);

        await autosaveService.deleteRecoveryDraft(oldFileName);
        await autosaveService.deleteRecoveryDraft(newFileName);
      }

      if (!mounted) return;

      setState(() {
        currentFileName = newFileName;
      });

      widget.onRenamed?.call(trimmedName);

      // Update favorites independently; a failure must not undo the rename.
      try {
        await favoritesService.rename(oldName, trimmedName);
      } catch (_) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Note renamed, but favorite status could not be updated',
              ),
            ),
          );
        }
      }

      final modified = await fileService.getLastModified(newFileName);

      if (!mounted) return;

      widget.onSaved?.call(newFileName, modified);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Renamed')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Rename failed: $e')));
    }
  }

  // ------------------------------------------------------------
  // EXPORT PDF
  // ------------------------------------------------------------

  Future<void> exportPdf() async {
    if (isExporting || isSaving || isLoading) return;

    // Save the Markdown note only when autosave is enabled.
    if (isAutosaveEnabled) {
      final saved = await saveFile(showMessage: false);

      if (!saved || !mounted) return;
    }

    setState(() {
      isExporting = true;
    });

    File? file;
    bool loadingDialogShown = false;

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const Center(child: CircularProgressIndicator()),
      );

      loadingDialogShown = true;

      file = await pdfService.createPdf(
        title: noteName,
        markdown: controller.text,
      );

      if (!mounted) return;

      Navigator.of(context).pop();
      loadingDialogShown = false;

      await shareService.shareFile(file.path);
    } catch (_) {
      if (!mounted) return;

      if (loadingDialogShown) {
        Navigator.of(context).pop();
        loadingDialogShown = false;
      }

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to export PDF')));
    } finally {
      if (file != null) {
        try {
          if (await file.exists()) {
            await file.delete();
          }
        } catch (_) {
          // Temporary PDF cleanup failure should not interrupt the editor.
        }
      }

      if (mounted) {
        setState(() {
          isExporting = false;
        });
      }
    }
  }

  // ------------------------------------------------------------
  // PRINT LAYOUT PLACEHOLDER
  // ------------------------------------------------------------

  void showPrintLayoutPlaceholder() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Print Layout is coming soon'),
        duration: Duration(seconds: 1),
      ),
    );
  }

  // ------------------------------------------------------------
  // BACK NAVIGATION
  // ------------------------------------------------------------

  Future<void> handleBack() async {
    if (isLoading || isSaving || isExporting || isNavigatingBack) {
      return;
    }

    _autosaveTimer?.cancel();
    _recoveryTimer?.cancel();

    if (!isAutosaveEnabled && hasEditedContent) {
      final action = await _showUnsavedChangesDialog();

      if (!mounted) return;

      if (action == UnsavedChangesAction.cancel) return;

      if (action == UnsavedChangesAction.save) {
        final saved = await saveFile(showMessage: false);

        if (!saved || !mounted) return;
      }
    } else if (isAutosaveEnabled) {
      final saved = await saveFile(showMessage: false);

      if (!saved || !mounted) return;
    }

    if (!mounted) return;

    setState(() {
      isNavigatingBack = true;
    });

    Navigator.of(context).pop();
  }

  // ------------------------------------------------------------
  // DISPOSE
  // ------------------------------------------------------------

  @override
  void dispose() {
    settingsService.removeListener(_onAutosavePreferenceChanged);

    _autosaveTimer?.cancel();
    _recoveryTimer?.cancel();

    controller.dispose();

    super.dispose();
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final isBusy = isLoading || isSaving || isExporting || isNavigatingBack;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        handleBack();
      },
      child: Scaffold(
        appBar: AppBar(
          title: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: isBusy ? null : renameFile,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(noteName),
            ),
          ),
          actions: [
            // Show manual save button only when autosave is disabled.
            if (!isAutosaveEnabled)
              IconButton(
                tooltip: 'Save note',
                onPressed: isBusy ? null : manuallySaveNote,
                icon: const Icon(Icons.check),
              ),

            PopupMenuButton<String>(
              enabled: !isBusy,
              onSelected: (value) {
                switch (value) {
                  case 'autosave':
                    toggleAutosave();
                    break;

                  case 'print_layout':
                    showPrintLayoutPlaceholder();
                    break;

                  case 'export':
                    exportPdf();
                    break;
                }
              },
              itemBuilder: (_) => [
                PopupMenuItem(
                  value: 'autosave',
                  child: ListTile(
                    leading: Icon(
                      isAutosaveEnabled
                          ? Icons.check
                          : Icons.check_box_outline_blank,
                    ),
                    title: const Text('Autosave'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'print_layout',
                  child: ListTile(
                    leading: Icon(Icons.print_outlined),
                    title: Text('Print Layout'),
                  ),
                ),
                const PopupMenuItem(
                  value: 'export',
                  child: ListTile(
                    leading: Icon(Icons.picture_as_pdf),
                    title: Text('Export PDF'),
                  ),
                ),
              ],
            ),
          ],
        ),
        body: isLoading
            ? const Center(child: CircularProgressIndicator())
            : Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    // SaveStatusIndicator(status: saveStatus),

                    // const SizedBox(height: 12),
                    Expanded(
                      child: TextField(
                        controller: controller,
                        expands: true,
                        maxLines: null,
                        minLines: null,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        enableInteractiveSelection: true,
                        onChanged: (_) {
                          _onTextChanged();
                        },
                        decoration: const InputDecoration(
                          hintText: 'Start writing your note...',
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}
