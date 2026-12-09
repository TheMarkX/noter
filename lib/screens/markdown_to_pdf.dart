import 'package:flutter/material.dart' show Color;
import 'package:markdown/markdown.dart' as md;
import 'package:noter/models/code_theme.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import 'package:noter/models/formatting_template.dart';
import 'package:noter/utils/pdf_syntax_highlighter.dart';
import 'package:noter/utils/pdf_font_registry.dart';

class MarkdownDocumentStyles {
  final pw.EdgeInsets pageMargin;
  final pw.ThemeData theme;
  final pw.TextStyle titleStyle;
  final double titleSpacing;

  const MarkdownDocumentStyles({
    required this.pageMargin,
    required this.theme,
    required this.titleStyle,
    required this.titleSpacing,
  });
}

class MarkdownToPdf {
  static MarkdownDocumentStyles getDocumentStyles(FormattingTemplate template) {
    return MarkdownDocumentStyles(
      pageMargin: pw.EdgeInsets.all(template.pageMargin),

      theme: pw.ThemeData.withFont(
        base: PdfFontRegistry.resolve(
          family: template.fontFamily,
          weightIndex: template.bodyFontWeight,
        ),

        bold: PdfFontRegistry.resolve(
          family: template.fontFamily,
          weightIndex: 6, // w700
        ),

        italic: PdfFontRegistry.resolve(
          family: template.fontFamily,
          weightIndex: template.bodyFontWeight,
          italic: true,
        ),

        boldItalic: PdfFontRegistry.resolve(
          family: template.fontFamily,
          weightIndex: 6, // w700
          italic: true,
        ),
      ),

      titleStyle: pw.TextStyle(
        font: PdfFontRegistry.resolve(
          family: template.fontFamily,
          weightIndex: template.headingFontWeight,
        ),
        fontSize: template.h1FontSize + 4,
        color: _pdfColor(template.headingColor),
      ),

      titleSpacing: template.headingSpacing,
    );
  }

  /// Converts Markdown into PDF widgets.
  ///
  /// Supports GitHub-flavored Markdown syntax.
  ///
  /// Supported links:
  /// - HTTP
  /// - HTTPS
  /// - Mailto
  ///
  /// Unsupported or invalid links remain readable but are not clickable.
  ///
  /// A standalone `/p` paragraph is treated as an explicit page break.
  static List<pw.Widget> convert(
    String markdown, {
    required FormattingTemplate template,
    CodeTheme codeTheme = CodeTheme.dark,
  }) {
    final document = md.Document(extensionSet: md.ExtensionSet.gitHubWeb);

    final nodes = document.parseLines(
      markdown.replaceAll('\r\n', '\n').split('\n'),
    );

    final styles = _TemplateStyles.fromTemplate(template);

    return _buildBlocks(
      nodes,
      template: template,
      styles: styles,
      codeTheme: codeTheme,
    );
  }

  // ---------------------------------------------------------------------------
  // BLOCK RENDERING
  // ---------------------------------------------------------------------------

  static List<pw.Widget> _buildBlocks(
    List<md.Node> nodes, {
    required FormattingTemplate template,
    required _TemplateStyles styles,
    required CodeTheme codeTheme,
  }) {
    final widgets = <pw.Widget>[];

    for (final node in nodes) {
      if (node is! md.Element) continue;

      // Explicit page break.
      if (node.tag == 'p' && _plainText(node).trim() == '/p') {
        widgets.add(pw.NewPage());
        continue;
      }

      switch (node.tag) {
        case 'h1':
        case 'h2':
        case 'h3':
        case 'h4':
        case 'h5':
        case 'h6':
          widgets.add(_buildHeading(node, template: template, styles: styles));
          break;

        case 'p':
          widgets.add(
            _buildParagraph(node, template: template, styles: styles),
          );
          break;

        case 'ul':
        case 'ol':
          widgets.add(_buildList(node, template: template, styles: styles));
          break;

        case 'blockquote':
          widgets.add(
            _buildBlockquote(
              node,
              template: template,
              styles: styles,
              codeTheme: codeTheme,
            ),
          );
          break;

        case 'pre':
          widgets.add(
            _buildCodeBlock(
              node,
              template: template,
              styles: styles,
              codeTheme: codeTheme,
            ),
          );
          break;

        case 'hr':
          widgets.add(_buildHorizontalRule(styles));
          break;

        case 'table':
          widgets.add(_buildTable(node, template: template, styles: styles));
          break;

        case 'div':
          widgets.addAll(
            _buildBlocks(
              node.children ?? const [],
              template: template,
              styles: styles,
              codeTheme: codeTheme,
            ),
          );
          break;

        default:
          if (_plainText(node).trim().isNotEmpty) {
            widgets.add(
              _buildParagraph(node, template: template, styles: styles),
            );
          }
      }
    }

    return widgets;
  }

  // ---------------------------------------------------------------------------
  // HEADINGS AND PARAGRAPHS
  // ---------------------------------------------------------------------------

  static pw.Widget _buildHeading(
    md.Element node, {
    required FormattingTemplate template,
    required _TemplateStyles styles,
  }) {
    final level = int.parse(node.tag.substring(1));
    final headingStyle = styles.headingStyles[level - 1];

    return pw.Padding(
      padding: pw.EdgeInsets.only(
        top: template.headingSpacing,
        bottom: template.headingSpacing / 2,
      ),
      child: _buildRichText(
        node.children ?? const [],
        baseStyle: headingStyle,
        template: template,
        styles: styles,
      ),
    );
  }

  static pw.Widget _buildParagraph(
    md.Element node, {
    required FormattingTemplate template,
    required _TemplateStyles styles,
  }) {
    return pw.Padding(
      padding: pw.EdgeInsets.only(bottom: template.paragraphSpacing),
      child: _buildRichText(
        node.children ?? const [],
        baseStyle: styles.bodyStyle,
        template: template,
        styles: styles,
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // BLOCKQUOTES
  // ---------------------------------------------------------------------------

  static pw.Widget _buildBlockquote(
    md.Element node, {
    required FormattingTemplate template,
    required _TemplateStyles styles,
    required CodeTheme codeTheme,
  }) {
    final children = _buildBlocks(
      node.children ?? const [],
      template: template,
      styles: styles,
      codeTheme: codeTheme,
    );

    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(left: 8, top: 4, bottom: 12),
      padding: const pw.EdgeInsets.only(left: 12, top: 8, bottom: 8),
      decoration: pw.BoxDecoration(
        border: pw.Border(
          left: pw.BorderSide(color: styles.accentColor, width: 3),
        ),
      ),
      child: pw.DefaultTextStyle(
        style: styles.quoteStyle,
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: children,
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // HORIZONTAL RULES
  // ---------------------------------------------------------------------------

  static pw.Widget _buildHorizontalRule(_TemplateStyles styles) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 12),
      child: pw.Divider(color: styles.dividerColor, thickness: 0.8),
    );
  }

  // ---------------------------------------------------------------------------
  // CODE BLOCKS
  // ---------------------------------------------------------------------------

  static pw.Widget _buildCodeBlock(
    md.Element node, {
    required FormattingTemplate template,
    required _TemplateStyles styles,
    required CodeTheme codeTheme,
  }) {
    // Find the <code> element inside the <pre> element.
    final codeElement = node.children
        ?.whereType<md.Element>()
        .where((element) => element.tag == 'code')
        .firstOrNull;

    if (codeElement != null) {}

    // Extract code text.
    final code = _plainText(
      codeElement ?? node,
    ).replaceFirst(RegExp(r'\n$'), '');

    // Extract language.
    final classes = codeElement?.attributes['class'] ?? '';

    final match = RegExp(r'language-([a-zA-Z0-9_+#.-]+)').firstMatch(classes);

    final language = match?.group(1);

    final fontSize = template.bodyFontSize * 0.9;

    // Generate syntax-highlighted spans.
    final List<pw.InlineSpan> spans;

    if (language == null) {
      spans = [
        pw.TextSpan(
          text: code,
          style: pw.TextStyle(
            font: pw.Font.courier(),
            fontSize: fontSize,
            color: PdfColor(
              codeTheme.foreground.r,
              codeTheme.foreground.g,
              codeTheme.foreground.b,
            ),
          ),
        ),
      ];
    } else {
      spans = PdfSyntaxHighlighter.highlightCode(
        code: code,
        language: language,
        theme: codeTheme,
        fontSize: fontSize,
      );

      for (var i = 0; i < spans.length; i++) {
        final span = spans[i];
        if (span is pw.TextSpan) {
        } else {}
      }
    }

    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 12, top: 4),
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: PdfColor(
          codeTheme.background.r,
          codeTheme.background.g,
          codeTheme.background.b,
        ),
        borderRadius: pw.BorderRadius.circular(6),
        border: pw.Border.all(color: styles.dividerColor, width: 0.5),
      ),
      child: pw.RichText(text: pw.TextSpan(children: spans)),
    );
  }

  // ---------------------------------------------------------------------------
  // LISTS
  // ---------------------------------------------------------------------------

  static pw.Widget _buildList(
    md.Element node, {
    required FormattingTemplate template,
    required _TemplateStyles styles,
  }) {
    final isOrdered = node.tag == 'ol';

    final items = (node.children ?? const [])
        .whereType<md.Element>()
        .where((element) => element.tag == 'li')
        .toList();

    var start = int.tryParse(node.attributes['start'] ?? '') ?? 1;

    return pw.Padding(
      padding: const pw.EdgeInsets.only(left: 12, bottom: 8),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: items.map((item) {
          final currentNumber = start++;

          return _buildListItem(
            item,
            marker: isOrdered ? '$currentNumber.' : '•',
            template: template,
            styles: styles,
          );
        }).toList(),
      ),
    );
  }

  static pw.Widget _buildListItem(
    md.Element item, {
    required String marker,
    required FormattingTemplate template,
    required _TemplateStyles styles,
  }) {
    final children = <pw.Widget>[];
    final inlineNodes = <md.Node>[];

    void flushInline() {
      if (inlineNodes.isEmpty) return;

      children.add(
        _buildRichText(
          List<md.Node>.from(inlineNodes),
          baseStyle: styles.bodyStyle,
          template: template,
          styles: styles,
        ),
      );

      inlineNodes.clear();
    }

    for (final child in item.children ?? const []) {
      if (child is md.Element && (child.tag == 'ul' || child.tag == 'ol')) {
        flushInline();

        children.add(_buildList(child, template: template, styles: styles));
      } else if (child is md.Element && child.tag == 'p') {
        flushInline();

        children.add(
          _buildRichText(
            child.children ?? const [],
            baseStyle: styles.bodyStyle,
            template: template,
            styles: styles,
          ),
        );
      } else {
        inlineNodes.add(child);
      }
    }

    flushInline();

    final isTask =
        item.children?.any(
          (child) => child is md.Element && child.tag == 'input',
        ) ??
        false;

    final checked =
        item.children?.any(
          (child) =>
              child is md.Element &&
              child.tag == 'input' &&
              child.attributes.containsKey('checked'),
        ) ??
        false;

    final displayMarker = isTask ? (checked ? '☑' : '☐') : marker;

    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 5),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.SizedBox(
            width: 24,
            child: pw.Text(
              displayMarker,
              style: pw.TextStyle(
                color: styles.primaryColor,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // TABLES
  // ---------------------------------------------------------------------------

  static pw.Widget _buildTable(
    md.Element table, {
    required FormattingTemplate template,
    required _TemplateStyles styles,
  }) {
    final rows = <pw.TableRow>[];

    final rowElements = _descendants(
      table,
    ).where((element) => element.tag == 'tr');

    for (final row in rowElements) {
      final cells = (row.children ?? const [])
          .whereType<md.Element>()
          .where((element) => element.tag == 'th' || element.tag == 'td')
          .toList();

      if (cells.isEmpty) continue;

      final isHeader = cells.any((cell) => cell.tag == 'th');

      rows.add(
        pw.TableRow(
          decoration: isHeader
              ? pw.BoxDecoration(color: _pdfColor(template.codeBackgroundColor))
              : null,
          children: cells.map((cell) {
            return pw.Container(
              padding: const pw.EdgeInsets.all(7),
              child: _buildRichText(
                cell.children ?? const [],
                baseStyle: isHeader
                    ? styles.tableHeaderStyle
                    : styles.bodyStyle,
                template: template,
                styles: styles,
              ),
            );
          }).toList(),
        ),
      );
    }

    if (rows.isEmpty) {
      return pw.SizedBox();
    }

    return pw.Container(
      width: double.infinity,
      margin: const pw.EdgeInsets.only(bottom: 12, top: 4),
      child: pw.Table(
        border: pw.TableBorder.all(color: styles.dividerColor, width: 0.6),
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        children: rows,
      ),
    );
  }

  static Iterable<md.Element> _descendants(md.Element element) sync* {
    for (final child in element.children ?? const []) {
      if (child is md.Element) {
        yield child;
        yield* _descendants(child);
      }
    }
  }

  // ---------------------------------------------------------------------------
  // INLINE RICH TEXT
  // ---------------------------------------------------------------------------

  static pw.RichText _buildRichText(
    List<md.Node> nodes, {
    required pw.TextStyle baseStyle,
    required FormattingTemplate template,
    required _TemplateStyles styles,
  }) {
    return pw.RichText(
      text: pw.TextSpan(
        style: baseStyle,
        children: _buildInlineSpans(
          nodes,
          baseStyle: baseStyle,
          template: template,
          styles: styles,
        ),
      ),
    );
  }

  static List<pw.InlineSpan> _buildInlineSpans(
    List<md.Node> nodes, {
    required pw.TextStyle baseStyle,
    required FormattingTemplate template,
    required _TemplateStyles styles,
    String? activeLink,
  }) {
    final spans = <pw.InlineSpan>[];

    for (final node in nodes) {
      if (node is md.Text) {
        spans.add(pw.TextSpan(text: node.text, style: baseStyle));
        continue;
      }

      if (node is! md.Element) continue;

      final children = node.children ?? const [];

      pw.TextStyle nextStyle = baseStyle;

      switch (node.tag) {
        case 'strong':
        case 'b':
          nextStyle = baseStyle.copyWith(fontWeight: pw.FontWeight.bold);
          break;

        case 'em':
        case 'i':
          nextStyle = baseStyle.copyWith(fontStyle: pw.FontStyle.italic);
          break;

        case 'del':
        case 's':
          nextStyle = baseStyle.copyWith(
            decoration: pw.TextDecoration.lineThrough,
          );
          break;

        case 'code':
          final codeStyle = baseStyle.copyWith(
            font: _getFont('Courier', 0),
            fontSize: template.bodyFontSize * 0.9,
            color: _pdfColor(template.codeTextColor),
            background: pw.BoxDecoration(
              color: _pdfColor(template.codeBackgroundColor),
            ),
          );

          final codeText = _plainText(node);

          // If this code is already inside a Markdown link,
          // preserve the parent link destination.
          if (activeLink != null) {
            spans.add(
              pw.TextSpan(
                style: codeStyle,
                annotation: pw.AnnotationUrl(activeLink),
                text: codeText,
              ),
            );
          } else {
            // Otherwise, automatically detect HTTP/HTTPS URLs.
            spans.addAll(_buildInlineCodeSpans(codeText, codeStyle));
          }

          continue;

        case 'a':
          final destination = _validatedLinkDestination(
            node.attributes['href'],
          );

          final linkStyle = baseStyle.copyWith(
            color: styles.primaryColor,
            decoration: pw.TextDecoration.underline,
          );

          final linkChildren = _buildInlineSpans(
            children,
            baseStyle: linkStyle,
            template: template,
            styles: styles,
            activeLink: destination,
          );

          if (destination == null) {
            // Keep invalid or unsupported links readable,
            // but do not attach a clickable annotation.
            spans.add(pw.TextSpan(style: linkStyle, children: linkChildren));
          } else {
            // Attach the URL annotation directly to the text span.
            // This preserves natural text wrapping and nested styling.
            spans.add(
              pw.TextSpan(
                style: linkStyle,
                annotation: pw.AnnotationUrl(destination),
                children: linkChildren,
              ),
            );
          }

          continue;

        case 'br':
          spans.add(pw.TextSpan(text: '\n', style: baseStyle));
          continue;

        case 'img':
          final alt = node.attributes['alt'] ?? 'Image';
          final src = node.attributes['src'] ?? '';

          spans.add(
            pw.TextSpan(
              text: '[$alt${src.isNotEmpty ? ' — $src' : ''}]',
              style: baseStyle.copyWith(
                color: styles.secondaryColor,
                fontStyle: pw.FontStyle.italic,
              ),
            ),
          );
          continue;

        case 'input':
          // Task-list checkbox is rendered by the list-item renderer.
          continue;
      }

      spans.addAll(
        _buildInlineSpans(
          children,
          baseStyle: nextStyle,
          template: template,
          styles: styles,
          activeLink: activeLink,
        ),
      );
    }

    return spans;
  }

  static List<pw.InlineSpan> _buildInlineCodeSpans(
    String text,
    pw.TextStyle codeStyle,
  ) {
    final spans = <pw.InlineSpan>[];

    // Match HTTP and HTTPS URLs inside inline code.
    final urlPattern = RegExp(r'https?://[^\s<>()]+', caseSensitive: false);

    var currentIndex = 0;

    for (final match in urlPattern.allMatches(text)) {
      final matchedUrl = match.group(0)!;

      // Exclude trailing punctuation from the clickable URL.
      var url = matchedUrl;

      while (url.isNotEmpty && RegExp(r'[.,!?;:]$').hasMatch(url)) {
        url = url.substring(0, url.length - 1);
      }

      if (url.isEmpty) continue;

      final destination = _validatedLinkDestination(url);

      if (destination == null) continue;

      final urlEnd = match.start + url.length;

      // Preserve text before the URL.
      if (match.start > currentIndex) {
        spans.add(
          pw.TextSpan(
            style: codeStyle,
            text: text.substring(currentIndex, match.start),
          ),
        );
      }

      // Render the URL with its code styling and PDF annotation.
      spans.add(
        pw.TextSpan(
          style: codeStyle.copyWith(decoration: pw.TextDecoration.underline),
          annotation: pw.AnnotationUrl(destination),
          text: url,
        ),
      );

      currentIndex = urlEnd;
    }

    // Preserve any remaining text.
    if (currentIndex < text.length) {
      spans.add(
        pw.TextSpan(style: codeStyle, text: text.substring(currentIndex)),
      );
    }

    // No valid URLs were found.
    if (spans.isEmpty) {
      spans.add(pw.TextSpan(style: codeStyle, text: text));
    }

    return spans;
  }

  // ---------------------------------------------------------------------------
  // LINK VALIDATION
  // ---------------------------------------------------------------------------

  /// Validates Markdown link destinations.
  ///
  /// Only HTTP, HTTPS and mailto links are allowed.
  ///
  /// Returns null for invalid, empty or unsupported destinations.
  static String? _validatedLinkDestination(String? rawUrl) {
    if (rawUrl == null || rawUrl.trim().isEmpty) {
      return null;
    }

    final uri = Uri.tryParse(rawUrl.trim());

    if (uri == null || !uri.hasScheme) {
      return null;
    }

    switch (uri.scheme.toLowerCase()) {
      case 'http':
      case 'https':
        if (uri.host.isEmpty || uri.userInfo.isNotEmpty) {
          return null;
        }

        return uri.toString();

      case 'mailto':
        if (uri.path.trim().isEmpty) {
          return null;
        }

        return uri.toString();

      default:
        return null;
    }
  }

  // ---------------------------------------------------------------------------
  // GENERAL HELPERS
  // ---------------------------------------------------------------------------

  static String _plainText(md.Node node) {
    if (node is md.Text) {
      return node.text;
    }

    if (node is md.Element) {
      return (node.children ?? const []).map(_plainText).join();
    }

    return '';
  }

  static PdfColor _pdfColor(int colorValue) {
    final color = Color(colorValue);

    return PdfColor(color.r, color.g, color.b, color.a);
  }

  // FormattingTemplate stores FontWeight list indexes:
  // 0 = w100, 1 = w200, ... 8 = w900.
  //
  // Built-in PDF fonts provide regular and bold variants.
  static pw.FontWeight _pdfFontWeight(int weightIndex) {
    return weightIndex >= 5 ? pw.FontWeight.bold : pw.FontWeight.normal;
  }

  static pw.Font _getFont(
    String family,
    int weightIndex, {
    bool italic = false,
    bool forceBold = false,
  }) {
    final normalized = family
        .toLowerCase()
        .replaceAll(' ', '')
        .replaceAll('-', '');

    final isBold = forceBold || weightIndex >= 5;

    switch (normalized) {
      case 'courier':
      case 'couriernew':
        if (italic && isBold) {
          return pw.Font.courierBoldOblique();
        }

        if (italic) {
          return pw.Font.courierOblique();
        }

        if (isBold) {
          return pw.Font.courierBold();
        }

        return pw.Font.courier();

      case 'times':
      case 'timesnewroman':
      case 'georgia':
        if (italic && isBold) {
          return pw.Font.timesBoldItalic();
        }

        if (italic) {
          return pw.Font.timesItalic();
        }

        if (isBold) {
          return pw.Font.timesBold();
        }

        return pw.Font.times();

      case 'helvetica':
      case 'arial':
      case 'roboto':
      default:
        if (italic && isBold) {
          return pw.Font.helveticaBoldOblique();
        }

        if (italic) {
          return pw.Font.helveticaOblique();
        }

        if (isBold) {
          return pw.Font.helveticaBold();
        }

        return pw.Font.helvetica();
    }
  }
}

// =============================================================================
// TEMPLATE STYLES
// =============================================================================

class _TemplateStyles {
  final PdfColor primaryColor;
  final PdfColor secondaryColor;
  final PdfColor accentColor;
  final PdfColor dividerColor;

  final pw.TextStyle bodyStyle;
  final pw.TextStyle quoteStyle;
  final pw.TextStyle tableHeaderStyle;
  final List<pw.TextStyle> headingStyles;

  const _TemplateStyles({
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.dividerColor,
    required this.bodyStyle,
    required this.quoteStyle,
    required this.tableHeaderStyle,
    required this.headingStyles,
  });

  factory _TemplateStyles.fromTemplate(FormattingTemplate template) {
    final headingSizes = [
      template.h1FontSize,
      template.h2FontSize,
      template.h3FontSize,
      template.h4FontSize,
      template.h5FontSize,
      template.h6FontSize,
    ];

    return _TemplateStyles(
      primaryColor: MarkdownToPdf._pdfColor(template.primaryColor),
      secondaryColor: MarkdownToPdf._pdfColor(template.secondaryColor),
      accentColor: MarkdownToPdf._pdfColor(template.accentColor),
      dividerColor: MarkdownToPdf._pdfColor(template.dividerColor),

      bodyStyle: pw.TextStyle(
        fontSize: template.bodyFontSize,
        fontWeight: MarkdownToPdf._pdfFontWeight(template.bodyFontWeight),
        color: MarkdownToPdf._pdfColor(template.textColor),
        lineSpacing: template.bodyFontSize * (template.lineHeight - 1),
      ),

      quoteStyle: pw.TextStyle(
        fontSize: template.bodyFontSize,
        color: MarkdownToPdf._pdfColor(template.quoteColor),
        fontStyle: pw.FontStyle.italic,
        lineSpacing: template.bodyFontSize * (template.lineHeight - 1),
      ),

      tableHeaderStyle: pw.TextStyle(
        fontSize: template.bodyFontSize,
        fontWeight: pw.FontWeight.bold,
        color: MarkdownToPdf._pdfColor(template.headingColor),
      ),

      headingStyles: headingSizes.map((size) {
        return pw.TextStyle(
          font: PdfFontRegistry.resolve(
            family: template.fontFamily,
            weightIndex: template.headingFontWeight,
          ),
          fontSize: size,
          color: MarkdownToPdf._pdfColor(template.headingColor),
        );
      }).toList(),
    );
  }
}
