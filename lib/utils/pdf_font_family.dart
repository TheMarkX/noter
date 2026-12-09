import 'package:pdf/widgets.dart' as pw;

/// A PDF font family containing only the font files/variants
/// that are actually available.
///
/// Weight keys use CSS-style numeric weights:
/// 100, 200, 300, 400, 500, 600, 700, 800, 900.
class PdfFontFamily {
  final String name;

  /// Available non-italic font variants.
  final Map<int, pw.Font> regular;

  /// Available italic font variants.
  ///
  /// This map is optional. If an italic weight is unavailable,
  /// the regular variant is used as a fallback.
  final Map<int, pw.Font> italic;

  PdfFontFamily({
    required this.name,
    required this.regular,
    Map<int, pw.Font> italic = const {},
  }) : italic = italic {
    if (regular.isEmpty) {
      throw ArgumentError(
        'PdfFontFamily "$name" must contain at least one regular font.',
      );
    }

    for (final weight in {...regular.keys, ...italic.keys}) {
      if (weight < 100 || weight > 900 || weight % 100 != 0) {
        throw ArgumentError.value(
          weight,
          'weight',
          'Font weights must be between 100 and 900 in increments of 100.',
        );
      }
    }
  }

  /// Resolves the nearest real font variant.
  ///
  /// If the requested weight is missing, the closest available weight
  /// is selected. If two weights are equally close, the heavier one wins.
  pw.Font resolve({required int weight, bool isItalic = false}) {
    final requestedWeight = weight.clamp(100, 900);

    final availableFonts = isItalic && italic.isNotEmpty ? italic : regular;

    final selectedWeight = _nearestWeight(requestedWeight, availableFonts.keys);

    return availableFonts[selectedWeight]!;
  }

  int _nearestWeight(int requested, Iterable<int> availableWeights) {
    final weights = availableWeights.toList()..sort();

    if (weights.isEmpty) {
      throw StateError('No font weights are registered for "$name".');
    }

    var nearest = weights.first;
    var smallestDifference = (requested - nearest).abs();

    for (final candidate in weights.skip(1)) {
      final difference = (requested - candidate).abs();

      if (difference < smallestDifference ||
          (difference == smallestDifference && candidate > nearest)) {
        nearest = candidate;
        smallestDifference = difference;
      }
    }

    return nearest;
  }
}
