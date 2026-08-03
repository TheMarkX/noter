import 'package:pdf/widgets.dart' as pw;

class MarkdownToPdf {
  static List<pw.Widget> convert(String markdown) {
    final widgets = <pw.Widget>[];

    final lines = markdown.split("\n");

    for (final line in lines) {
      if (line.trim() == "/p") {
        widgets.add(pw.NewPage());
        continue;
      }

      if (line.startsWith("# ")) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(top: 16, bottom: 8),
            child: pw.Text(
              line.substring(2),
              style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold),
            ),
          ),
        );
      } else if (line.startsWith("- ")) {
        widgets.add(pw.Bullet(text: line.substring(2)));
      } else if (line.trim().isNotEmpty) {
        widgets.add(
          pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 8),
            child: pw.Text(line),
          ),
        );
      }
    }

    return widgets;
  }
}
