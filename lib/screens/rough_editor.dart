import 'package:flutter/material.dart';
import 'package:noter/widgets/rename_dialog.dart';

import '../services/file_service.dart';
import '../services/markdown_formatter.dart';

class RoughEditor extends StatefulWidget {
  final String fileName;

  const RoughEditor({super.key, required this.fileName});

  @override
  State<RoughEditor> createState() => _RoughEditorState();
}

class _RoughEditorState extends State<RoughEditor> {
  final FileService fileService = FileService();
  final TextEditingController controller = TextEditingController();

  bool isSaving = false;
  late String currentFileName;

  @override
  void initState() {
    super.initState();
    currentFileName = widget.fileName;
    loadFile();
  }

  Future<void> loadFile() async {
    final text = await fileService.read(currentFileName);

    controller.text = text;
  }

  Future<void> renameFile() async {
    final baseName = fileService.getBaseName(currentFileName);

    final newName = await showRenameDialog(context, baseName);

    if (newName == null ||
        newName.trim().isEmpty ||
        newName.trim() == baseName) {
      return;
    }

    await fileService.rename(baseName, newName.trim());

    setState(() {
      currentFileName = "$newName.rough.md";
    });

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Renamed"), duration: Duration(seconds: 1)),
    );
  }

  Future<void> saveFile() async {
    setState(() => isSaving = true);

    try {
      await fileService.write(currentFileName, controller.text);

      final markdown = MarkdownFormatter.format(controller.text);

      final notesFile = currentFileName.replaceAll(".rough.md", ".notes.md");

      await fileService.write(notesFile, markdown);

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Notes updated"),
          duration: Duration(seconds: 1),
        ),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Failed to save")));
    } finally {
      if (mounted) {
        setState(() => isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: renameFile,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Text(currentFileName.replaceAll(".rough.md", "")),
          ),
        ),
        actions: [
          IconButton(
            onPressed: isSaving ? null : saveFile,
            icon: isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.save),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: TextField(
          controller: controller,
          expands: true,
          maxLines: null,
          minLines: null,
          keyboardType: TextInputType.multiline,
          textCapitalization: TextCapitalization.sentences,
          enableInteractiveSelection: true,
          decoration: const InputDecoration(
            hintText: "Start typing...",
            border: InputBorder.none,
          ),
        ),
      ),
    );
  }
}
