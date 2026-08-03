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

  void _showFormattingGuide() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) {
        return SizedBox(
          height: MediaQuery.of(context).size.height * 0.75,
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: const [
              Text(
                "Quick Guide",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 20),

              Text(
                "Headings & Lists",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 10),

              SelectableText(
                "Type                         Result\n"
                "────────────────────────────────────\n"
                "Chapter\n"
                "(blank line)          → Heading\n\n"
                "Apple\n"
                "Banana\n"
                "Carrot                → Bullet list\n\n"
                "Long wrapped paragraph\n"
                "without pressing Enter\n"
                "                      → Paragraph",
                style: TextStyle(fontFamily: "monospace", height: 1.5),
              ),

              SizedBox(height: 25),

              Text(
                "Special Lines",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 10),

              SelectableText(
                "= Definition          → 📖 Definition\n"
                "! Important           → ⚠ Important\n"
                "? Question            → ❓ Question\n"
                "// Comment            → 💬 Comment\n"
                "=> Code               → Code block\n"
                "/p                    → New PDF page\n"
                "[ ] Task              → Checkbox\n"
                "[x] Task              → Completed checkbox",
                style: TextStyle(fontFamily: "monospace", height: 1.5),
              ),

              SizedBox(height: 25),

              Text(
                "Inline Formatting",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 10),

              SelectableText(
                "*bold*                → Bold\n"
                "_italic_              → Italic\n"
                "~strike~              → Strikethrough\n"
                "`code`                → Inline code\n"
                "==text==              → Bold (highlight)\n"
                "^(text)               → Superscript\n"
                "_(text)               → Subscript",
                style: TextStyle(fontFamily: "monospace", height: 1.5),
              ),

              SizedBox(height: 25),

              Text(
                "Symbols",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 10),

              SelectableText(
                "->        →\n"
                "<-        ←\n"
                "<=>       ⇔\n"
                "<=        ⇐",
                style: TextStyle(fontFamily: "monospace", height: 1.5),
              ),

              SizedBox(height: 25),

              Text(
                "Greek Letters",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),

              SizedBox(height: 10),

              SelectableText(
                r"\alpha   → α"
                "\n"
                r"\beta    → β"
                "\n"
                r"\gamma   → γ"
                "\n"
                r"\delta   → δ"
                "\n"
                r"\epsilon → ε"
                "\n"
                r"\theta   → θ"
                "\n"
                r"\lambda  → λ"
                "\n"
                r"\mu      → μ"
                "\n"
                r"\pi      → π"
                "\n"
                r"\sigma   → σ"
                "\n"
                r"\omega   → ω",
                style: TextStyle(fontFamily: "monospace", height: 1.5),
              ),

              SizedBox(height: 30),
            ],
          ),
        );
      },
    );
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
            tooltip: "Formatting guide",
            onPressed: () => _showFormattingGuide(),
            icon: const Icon(Icons.help),
          ),
          IconButton(
            onPressed: isSaving ? null : saveFile,
            icon: isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.check),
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
