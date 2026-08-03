import 'dart:io';

import 'package:noter/screens/markdown_to_pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'dart:typed_data';

class PdfService {
  Future<Uint8List> buildPdf({
    required String title,
    required String markdown,
  }) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) {
          return [
            pw.Text(
              title,
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 20),
            ...MarkdownToPdf.convert(markdown),
          ];
        },
      ),
    );

    return pdf.save();
  }

  Future<File> createPdf({
    required String title,
    required String markdown,
  }) async {
    final bytes = await buildPdf(title: title, markdown: markdown);

    final dir = await getTemporaryDirectory();

    final file = File("${dir.path}/$title.pdf");

    await file.writeAsBytes(bytes);

    return file;
  }

  Future<void> previewPdf({
    required String title,
    required String markdown,
  }) async {
    final bytes = await buildPdf(title: title, markdown: markdown);

    await Printing.layoutPdf(name: "$title.pdf", onLayout: (_) async => bytes);
  }
}
