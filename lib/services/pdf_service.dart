import 'dart:io';
import 'dart:typed_data';

import 'package:noter/models/code_theme.dart';
import 'package:noter/models/formatting_template.dart';
import 'package:noter/screens/markdown_to_pdf.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class PdfService {
  /// Builds a PDF document and returns its bytes.
  Future<Uint8List> buildPdf({
    required String title,
    required String markdown,
    required FormattingTemplate template,
    CodeTheme codeTheme = CodeTheme.dark,
  }) async {
    final pdf = pw.Document();

    final documentStyles = MarkdownToPdf.getDocumentStyles(template);

    final content = MarkdownToPdf.convert(
      markdown,
      template: template,
      codeTheme: codeTheme,
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: documentStyles.pageMargin,
        theme: documentStyles.theme,
        build: (context) => content,
      ),
    );

    return pdf.save();
  }

  /// Creates a temporary PDF file and returns its location.
  Future<File> createPdf({
    required String title,
    required String markdown,
    required FormattingTemplate template,
    CodeTheme codeTheme = CodeTheme.dark,
  }) async {
    final bytes = await buildPdf(
      title: title,
      markdown: markdown,
      template: template,
      codeTheme: codeTheme,
    );

    final directory = await getTemporaryDirectory();
    final safeFileName = _sanitizeFileName(title);
    final file = File('${directory.path}/$safeFileName.pdf');

    await file.writeAsBytes(bytes, flush: true);

    // Verify that the generated file is a valid PDF.
    final savedBytes = await file.readAsBytes();

    if (savedBytes.length < 5 ||
        String.fromCharCodes(savedBytes.take(5)) != '%PDF-') {
      throw Exception('Generated PDF is invalid.');
    }

    return file;
  }

  /// Opens the platform PDF preview / print interface.
  Future<void> previewPdf({
    required String title,
    required String markdown,
    required FormattingTemplate template,
    CodeTheme codeTheme = CodeTheme.dark,
  }) async {
    final bytes = await buildPdf(
      title: title,
      markdown: markdown,
      template: template,
      codeTheme: codeTheme,
    );

    final safeFileName = _sanitizeFileName(title);

    await Printing.layoutPdf(
      name: '$safeFileName.pdf',
      onLayout: (format) async => bytes,
    );
  }

  /// Sanitizes a document title for use as a filename.
  String _sanitizeFileName(String title) {
    final sanitized = title
        .trim()
        .replaceAll(RegExp(r'[<>:"/\\|?*\x00-\x1F]'), '_')
        .replaceAll(RegExp(r'\s+'), '_');

    return sanitized.isEmpty ? 'Noter_Document' : sanitized;
  }
}
