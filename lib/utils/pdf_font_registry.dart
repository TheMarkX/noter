import 'package:pdf/widgets.dart' as pw;

import 'pdf_font_family.dart';

class PdfFontRegistry {
  PdfFontRegistry._();

  static final Map<String, PdfFontFamily> _families = {
    'helvetica': PdfFontFamily(
      name: 'Helvetica',
      regular: {400: pw.Font.helvetica(), 700: pw.Font.helveticaBold()},
      italic: {
        400: pw.Font.helveticaOblique(),
        700: pw.Font.helveticaBoldOblique(),
      },
    ),

    'arial': PdfFontFamily(
      name: 'Arial',
      regular: {400: pw.Font.helvetica(), 700: pw.Font.helveticaBold()},
      italic: {
        400: pw.Font.helveticaOblique(),
        700: pw.Font.helveticaBoldOblique(),
      },
    ),

    'roboto': PdfFontFamily(
      name: 'Roboto',
      regular: {400: pw.Font.helvetica(), 700: pw.Font.helveticaBold()},
      italic: {
        400: pw.Font.helveticaOblique(),
        700: pw.Font.helveticaBoldOblique(),
      },
    ),

    'courier': PdfFontFamily(
      name: 'Courier',
      regular: {400: pw.Font.courier(), 700: pw.Font.courierBold()},
      italic: {
        400: pw.Font.courierOblique(),
        700: pw.Font.courierBoldOblique(),
      },
    ),

    'couriernew': PdfFontFamily(
      name: 'Courier New',
      regular: {400: pw.Font.courier(), 700: pw.Font.courierBold()},
      italic: {
        400: pw.Font.courierOblique(),
        700: pw.Font.courierBoldOblique(),
      },
    ),

    'times': PdfFontFamily(
      name: 'Times',
      regular: {400: pw.Font.times(), 700: pw.Font.timesBold()},
      italic: {400: pw.Font.timesItalic(), 700: pw.Font.timesBoldItalic()},
    ),

    'timesnewroman': PdfFontFamily(
      name: 'Times New Roman',
      regular: {400: pw.Font.times(), 700: pw.Font.timesBold()},
      italic: {400: pw.Font.timesItalic(), 700: pw.Font.timesBoldItalic()},
    ),

    'georgia': PdfFontFamily(
      name: 'Georgia',
      regular: {400: pw.Font.times(), 700: pw.Font.timesBold()},
      italic: {400: pw.Font.timesItalic(), 700: pw.Font.timesBoldItalic()},
    ),
  };

  /// Registers or replaces a font family.
  ///
  /// This will allow us to add custom TTF/OTF fonts later without
  /// changing the Markdown renderer.
  static void register(PdfFontFamily family) {
    _families[_normalize(family.name)] = family;
  }

  /// Returns a registered family, or Helvetica as the fallback.
  static PdfFontFamily getFamily(String familyName) {
    final key = _normalize(familyName);

    return _families[key] ?? _families['helvetica']!;
  }

  /// Resolves a font using a Flutter FontWeight index.
  ///
  /// FormattingTemplate indexes:
  /// 0 = w100, 1 = w200, ... 8 = w900.
  static pw.Font resolve({
    required String family,
    required int weightIndex,
    bool italic = false,
  }) {
    final weight = weightFromIndex(weightIndex);

    return getFamily(family).resolve(weight: weight, isItalic: italic);
  }

  /// Converts FormattingTemplate's weight index into a real weight.
  static int weightFromIndex(int index) {
    final safeIndex = index.clamp(0, 8);
    return (safeIndex + 1) * 100;
  }

  static String _normalize(String value) {
    return value.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
  }
}
