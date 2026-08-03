import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_markdown/flutter_markdown.dart';

import '../services/file_service.dart';
import '../services/share_service.dart';
import '../services/pdf_service.dart';

class NotesViewer extends StatefulWidget {
  final String fileName;

  const NotesViewer({super.key, required this.fileName});

  @override
  State<NotesViewer> createState() => _NotesViewerState();
}

class _NotesViewerState extends State<NotesViewer> {
  final FileService fileService = FileService();
  final ShareService shareService = ShareService();
  final pdfService = PdfService();

  String markdown = "";
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadMarkdown();
  }

  Future<void> loadMarkdown() async {
    final text = await fileService.read(widget.fileName);

    setState(() {
      markdown = text;
      loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.fileName.replaceAll(".notes.md", "")),
        actions: [
          PopupMenuButton<String>(
            onSelected: (value) async {
              switch (value) {
                case "preview":
                  await pdfService.previewPdf(
                    title: widget.fileName.replaceAll(".notes.md", ""),
                    markdown: markdown,
                  );
                  break;

                case "export":
                  showDialog(
                    context: context,
                    barrierDismissible: false,
                    builder: (_) =>
                        const Center(child: CircularProgressIndicator()),
                  );

                  try {
                    File? file;

                    try {
                      file = await pdfService.createPdf(
                        title: widget.fileName.replaceAll(".notes.md", ""),
                        markdown: markdown,
                      );

                      if (!mounted) return;

                      Navigator.pop(context);

                      await shareService.shareFile(file.path);
                    } finally {
                      if (file != null && await file.exists()) {
                        await file.delete();
                      }
                    }
                  } catch (_) {
                    if (!mounted) return;

                    Navigator.pop(context);

                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Failed to export PDF")),
                    );
                  }

                  break;
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: "preview",
                child: ListTile(
                  leading: Icon(Icons.visibility),
                  title: Text("Preview PDF"),
                ),
              ),
              PopupMenuItem(
                value: "export",
                child: ListTile(
                  leading: Icon(Icons.picture_as_pdf),
                  title: Text("Export PDF"),
                ),
              ),
            ],
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Markdown(
              data: markdown,
              selectable: true,
              padding: const EdgeInsets.all(16),
            ),
    );
  }
}
