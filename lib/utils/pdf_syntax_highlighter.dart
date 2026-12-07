import 'package:flutter/material.dart' show Color;
import 'package:highlight/highlight.dart' as highlight;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../models/code_theme.dart';

class PdfSyntaxHighlighter {
  static PdfColor _color(Color color) {
    return PdfColor(color.r, color.g, color.b, color.a);
  }

  static pw.TextStyle _style(
    Color color, {
    bool bold = false,
    bool italic = false,
    double fontSize = 9,
  }) {
    return pw.TextStyle(
      font: bold ? pw.Font.courierBold() : pw.Font.courier(),
      color: _color(color),
      fontSize: fontSize,
      fontStyle: italic ? pw.FontStyle.italic : pw.FontStyle.normal,
    );
  }

  static Color _resolveColor(String? className, CodeTheme theme) {
    final token = className?.toLowerCase() ?? '';

    if (token.contains('keyword')) return theme.keyword;
    if (token.contains('string')) return theme.string;
    if (token.contains('comment')) return theme.comment;
    if (token.contains('number')) return theme.number;
    if (token.contains('title')) return theme.function;
    if (token.contains('function')) return theme.function;
    if (token.contains('type')) return theme.type;
    if (token.contains('built_in')) return theme.type;
    if (token.contains('literal')) return theme.number;
    if (token.contains('operator')) return theme.operator;
    if (token.contains('punctuation')) return theme.punctuation;
    if (token.contains('variable')) return theme.variable;

    return theme.foreground;
  }

  static List<pw.InlineSpan> highlightCode({
    required String code,
    required String language,
    required CodeTheme theme,
    double fontSize = 9,
  }) {
    try {
      final normalizedLanguage = language.trim().toLowerCase();

      final result = highlight.highlight.parse(
        code,
        language: normalizedLanguage.isEmpty ? null : normalizedLanguage,
        autoDetection: false,
      );

      final spans = _convertNodes(result.nodes ?? [], theme, fontSize);

      if (spans.isEmpty) {
        return [
          pw.TextSpan(
            text: code,
            style: _style(theme.foreground, fontSize: fontSize),
          ),
        ];
      }

      return spans;
    } catch (_) {
      return [
        pw.TextSpan(
          text: code,
          style: _style(theme.foreground, fontSize: fontSize),
        ),
      ];
    }
  }

  static List<pw.InlineSpan> _convertNodes(
    List<highlight.Node> nodes,
    CodeTheme theme,
    double fontSize,
  ) {
    final spans = <pw.InlineSpan>[];

    for (final node in nodes) {
      final className = node.className;
      final children = node.children;

      if (children != null && children.isNotEmpty) {
        spans.add(
          pw.TextSpan(
            style: _style(
              _resolveColor(className, theme),
              bold: className?.contains('strong') ?? false,
              italic: className?.contains('emphasis') ?? false,
              fontSize: fontSize,
            ),
            children: _convertNodes(children, theme, fontSize),
          ),
        );
      } else {
        spans.add(
          pw.TextSpan(
            text: node.value ?? '',
            style: _style(_resolveColor(className, theme), fontSize: fontSize),
          ),
        );
      }
    }

    return spans;
  }
}
