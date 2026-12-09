import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:noter/models/code_theme.dart';

import '../models/formatting_template.dart';
import '../models/recovery_draft.dart';

import '../services/autosave_service.dart';
import '../services/file_service.dart';
import '../services/formatting_template_service.dart';
import '../services/pdf_service.dart';
import '../services/settings_service.dart';
import '../services/share_service.dart';

import '../widgets/rename_dialog.dart';

enum UnsavedChangesAction { save, discard, cancel }

class NoteEditor extends StatefulWidget {
  final String fileName;
  final String templateId;

  // Called when the note is renamed.
  final ValueChanged<String>? onRenamed;

  // Called after a successful save.
  final void Function(String fileName, DateTime modified)? onSaved;

  const NoteEditor({
    super.key,
    required this.fileName,
    required this.templateId,
    this.onRenamed,
    this.onSaved,
  });

  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  // ------------------------------------------------------------
  // SERVICES
  // ------------------------------------------------------------

  final FileService fileService = FileService();

  final ShareService shareService = ShareService();

  final PdfService pdfService = PdfService();

  final AutosaveService autosaveService = AutosaveService();

  final SettingsService settingsService = SettingsService.instance;

  final FormattingTemplateService templateService = FormattingTemplateService();

  // ------------------------------------------------------------
  // CONTROLLERS
  // ------------------------------------------------------------

  final TextEditingController controller = TextEditingController();

  // ------------------------------------------------------------
  // STATE
  // ------------------------------------------------------------

  bool isLoading = true;
  bool isSaving = false;
  bool isExporting = false;
  bool isNavigatingBack = false;
  bool hasEditedContent = false;
  bool isOutputView = false;

  FormattingTemplate? formattingTemplate;
  CodeTheme codeTheme = CodeTheme.dark;

  // Global autosave preference.
  bool get isAutosaveEnabled => settingsService.isAutosaveEnabled;

  int _recoveryRevision = 0;

  // ------------------------------------------------------------
  // TIMERS
  // ------------------------------------------------------------

  Timer? _autosaveTimer;
  Timer? _recoveryTimer;

  static const Duration autosaveDelay = Duration(seconds: 1);

  static const Duration recoveryDelay = Duration(milliseconds: 400);

  // ------------------------------------------------------------
  // FILE INFORMATION
  // ------------------------------------------------------------

  late String currentFileName;

  String get noteName => fileService.getBaseName(currentFileName);

  // ------------------------------------------------------------
  // INITIALIZATION
  // ------------------------------------------------------------

  @override
  void initState() {
    super.initState();

    currentFileName = widget.fileName;

    settingsService.addListener(_onAutosavePreferenceChanged);

    loadFile();
  }

  // ------------------------------------------------------------
  // LOAD FORMATTING TEMPLATE
  // ------------------------------------------------------------

  Future<void> _loadFormattingTemplate() async {
    final template = await templateService.getTemplateById(widget.templateId);

    if (!mounted) return;

    setState(() {
      formattingTemplate = template;
    });
  }

  // ------------------------------------------------------------
  // UNSAVED CHANGES DIALOG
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

  // ------------------------------------------------------------
  // GLOBAL AUTOSAVE PREFERENCE
  // ------------------------------------------------------------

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
      await settingsService.ready;
      await autosaveService.initialize();

      // Load the selected formatting template.
      await _loadFormattingTemplate();

      if (!mounted) return;

      final text = await fileService.read(currentFileName);

      RecoveryDraft? recoveryDraft;

      if (isAutosaveEnabled) {
        recoveryDraft = await autosaveService.getRecoveryDraft(currentFileName);
      } else {
        await autosaveService.deleteRecoveryDraft(currentFileName);
      }

      String finalContent = text;
      bool recovered = false;

      if (recoveryDraft != null) {
        if (recoveryDraft.content == text) {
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

    // Update editor state if necessary.
    if (mounted) {
      setState(() {});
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

    _autosaveTimer = Timer(autosaveDelay, _performAutosave);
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
    if (isSaving || isLoading || isExporting) {
      return false;
    }

    final fileName = currentFileName;
    final content = controller.text;

    _autosaveTimer?.cancel();
    _recoveryTimer?.cancel();

    setState(() {
      isSaving = true;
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

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to save')));

      return false;
    } finally {
      if (mounted) {
        setState(() {
          isSaving = false;
        });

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

    if (trimmedName.isEmpty || trimmedName == oldName) {
      return;
    }

    try {
      // Save pending changes before renaming.
      if (isAutosaveEnabled && hasEditedContent) {
        final saved = await saveFile(showMessage: false);

        if (!saved || !mounted) return;
      }

      final oldFileName = currentFileName;
      final newFileName = '$trimmedName.md';

      _autosaveTimer?.cancel();
      _recoveryTimer?.cancel();

      if (isAutosaveEnabled) {
        await autosaveService.renameNoteWithRecovery(oldName, trimmedName);
      } else {
        await fileService.rename(oldName, trimmedName);

        await autosaveService.deleteRecoveryDraft(oldFileName);

        await autosaveService.deleteRecoveryDraft(newFileName);
      }

      if (!mounted) return;

      setState(() {
        currentFileName = newFileName;
      });

      // Dashboard updates the template assignment when notified.
      widget.onRenamed?.call(trimmedName);

      // Update favorite metadata.
      try {} catch (_) {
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
  // PREVIEW PDF
  // ------------------------------------------------------------

  Future<void> previewPdf() async {
    if (isExporting || isSaving || isLoading || isNavigatingBack) {
      return;
    }

    setState(() {
      isExporting = true;
    });

    try {
      await pdfService.previewPdf(
        title: noteName,
        markdown: controller.text,
        template: formattingTemplate!,
        codeTheme: codeTheme,
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Failed to preview PDF')));
    } finally {
      if (mounted) {
        setState(() {
          isExporting = false;
        });
      }
    }
  }

  // ------------------------------------------------------------
  // EXPORT PDF
  // ------------------------------------------------------------

  Future<void> exportPdf() async {
    if (isExporting || isSaving || isLoading || isNavigatingBack) {
      return;
    }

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
        builder: (_) {
          return const Center(child: CircularProgressIndicator());
        },
      );

      loadingDialogShown = true;

      file = await pdfService.createPdf(
        title: noteName,
        markdown: controller.text,
        template: formattingTemplate!,
        codeTheme: codeTheme,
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

      if (action == UnsavedChangesAction.cancel) {
        return;
      }

      if (action == UnsavedChangesAction.save) {
        final saved = await saveFile(showMessage: false);

        if (!saved || !mounted) return;
      }
    } else if (isAutosaveEnabled && hasEditedContent) {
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

  Widget _buildOutputView(FormattingTemplate template) {
    // These colors belong to the app UI, not the actual document.
    const backgroundColor = Color(0xFF121212);
    const textColor = Color(0xFFE6E6E6);
    const headingColor = Color(0xFFFFFFFF);
    const mutedColor = Color(0xFFB0B0B0);
    const codeBackgroundColor = Color(0xFF242424);
    const codeTextColor = Color(0xFFCEB8FF);
    const dividerColor = Color(0xFF383838);

    return Container(
      color: backgroundColor,
      width: double.infinity,
      child: SingleChildScrollView(
        padding: EdgeInsets.all(template.pageMargin),
        child: MarkdownBody(
          data: controller.text,
          selectable: true,
          softLineBreak: true,
          styleSheet: MarkdownStyleSheet(
            p: template.bodyStyle.copyWith(
              color: textColor,
              height: template.lineHeight,
            ),

            h1: template.h1Style.copyWith(color: headingColor),
            h2: template.h2Style.copyWith(color: headingColor),
            h3: template.h3Style.copyWith(color: headingColor),
            h4: template.h4Style.copyWith(color: headingColor),
            h5: template.h5Style.copyWith(color: headingColor),
            h6: template.h6Style.copyWith(color: headingColor),

            blockquote: TextStyle(
              fontFamily: template.fontFamily,
              fontSize: template.bodyFontSize,
              color: mutedColor,
              height: template.lineHeight,
              fontStyle: FontStyle.italic,
            ),

            code: TextStyle(
              fontFamily: 'monospace',
              fontSize: template.bodyFontSize * 0.9,
              color: codeTextColor,
              backgroundColor: codeBackgroundColor,
            ),

            codeblockDecoration: BoxDecoration(
              color: codeBackgroundColor,
              borderRadius: BorderRadius.circular(8),
            ),

            codeblockPadding: const EdgeInsets.all(12),

            horizontalRuleDecoration: const BoxDecoration(
              border: Border(top: BorderSide(color: dividerColor, width: 1)),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = isLoading || isSaving || isExporting || isNavigatingBack;

    final template = formattingTemplate;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;

        handleBack();
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF121212),

        appBar: AppBar(
          backgroundColor: const Color(0xFF121212),
          foregroundColor: const Color(0xFFE6E6E6),

          title: InkWell(
            borderRadius: BorderRadius.circular(8),
            onTap: isBusy ? null : renameFile,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: Text(noteName),
            ),
          ),
          actions: [
            IconButton(
              tooltip: isOutputView ? 'Edit Markdown' : 'View formatted output',
              onPressed: isBusy || template == null
                  ? null
                  : () {
                      setState(() {
                        isOutputView = !isOutputView;
                      });
                    },
              icon: Icon(
                isOutputView ? Icons.edit_outlined : Icons.article_outlined,
              ),
            ),
            // Manual save button appears only when autosave is disabled.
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

                  case 'preview':
                    previewPdf();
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
                  value: 'preview',
                  child: ListTile(
                    leading: Icon(Icons.picture_as_pdf_outlined),
                    title: Text('Preview PDF'),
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
            : isOutputView && template != null
            ? _buildOutputView(template)
            : Padding(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: controller,
                  expands: true,
                  maxLines: null,
                  minLines: null,
                  keyboardType: TextInputType.multiline,
                  textCapitalization: TextCapitalization.sentences,
                  enableInteractiveSelection: true,
                  cursorColor: Theme.of(context).colorScheme.primary,
                  style: const TextStyle(
                    fontSize: 16,
                    height: 1.5,
                    color: Color(0xFFE6E6E6),
                  ),
                  onChanged: (_) => _onTextChanged(),
                  decoration: InputDecoration(
                    hintText: 'Start writing your note...',
                    hintStyle: TextStyle(
                      color: template?.secondary.withValues(alpha: 0.7),
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
      ),
    );
  }
}
