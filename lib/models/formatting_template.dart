import 'package:flutter/material.dart';

class FormattingTemplate {
  final String id;
  final String name;
  final String description;

  final bool isBuiltIn;

  // Typography
  final String fontFamily;
  final double bodyFontSize;
  final double h1FontSize;
  final double h2FontSize;
  final double h3FontSize;
  final double h4FontSize;
  final double h5FontSize;
  final double h6FontSize;

  // Font weights
  final int bodyFontWeight;
  final int headingFontWeight;

  // Colors
  final int backgroundColor;
  final int textColor;
  final int headingColor;
  final int primaryColor;
  final int secondaryColor;
  final int accentColor;
  final int quoteColor;
  final int codeBackgroundColor;
  final int codeTextColor;
  final int dividerColor;

  // Layout
  final double paragraphSpacing;
  final double headingSpacing;
  final double lineHeight;
  final double pageMargin;

  const FormattingTemplate({
    required this.id,
    required this.name,
    required this.description,
    required this.isBuiltIn,
    required this.fontFamily,
    required this.bodyFontSize,
    required this.h1FontSize,
    required this.h2FontSize,
    required this.h3FontSize,
    required this.h4FontSize,
    required this.h5FontSize,
    required this.h6FontSize,
    required this.bodyFontWeight,
    required this.headingFontWeight,
    required this.backgroundColor,
    required this.textColor,
    required this.headingColor,
    required this.primaryColor,
    required this.secondaryColor,
    required this.accentColor,
    required this.quoteColor,
    required this.codeBackgroundColor,
    required this.codeTextColor,
    required this.dividerColor,
    required this.paragraphSpacing,
    required this.headingSpacing,
    required this.lineHeight,
    required this.pageMargin,
  });

  Color get background => Color(backgroundColor);
  Color get text => Color(textColor);
  Color get heading => Color(headingColor);
  Color get primary => Color(primaryColor);
  Color get secondary => Color(secondaryColor);
  Color get accent => Color(accentColor);
  Color get quote => Color(quoteColor);
  Color get codeBackground => Color(codeBackgroundColor);
  Color get codeText => Color(codeTextColor);
  Color get divider => Color(dividerColor);

  TextStyle get bodyStyle => TextStyle(
    fontFamily: fontFamily,
    fontSize: bodyFontSize,
    fontWeight: FontWeight.values[bodyFontWeight],
    color: text,
    height: lineHeight,
  );

  TextStyle headingStyle(double size) => TextStyle(
    fontFamily: fontFamily,
    fontSize: size,
    fontWeight: FontWeight.values[headingFontWeight],
    color: heading,
    height: 1.25,
  );

  TextStyle get h1Style => headingStyle(h1FontSize);
  TextStyle get h2Style => headingStyle(h2FontSize);
  TextStyle get h3Style => headingStyle(h3FontSize);
  TextStyle get h4Style => headingStyle(h4FontSize);
  TextStyle get h5Style => headingStyle(h5FontSize);
  TextStyle get h6Style => headingStyle(h6FontSize);

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'isBuiltIn': isBuiltIn,
    'fontFamily': fontFamily,
    'bodyFontSize': bodyFontSize,
    'h1FontSize': h1FontSize,
    'h2FontSize': h2FontSize,
    'h3FontSize': h3FontSize,
    'h4FontSize': h4FontSize,
    'h5FontSize': h5FontSize,
    'h6FontSize': h6FontSize,
    'bodyFontWeight': bodyFontWeight,
    'headingFontWeight': headingFontWeight,
    'backgroundColor': backgroundColor,
    'textColor': textColor,
    'headingColor': headingColor,
    'primaryColor': primaryColor,
    'secondaryColor': secondaryColor,
    'accentColor': accentColor,
    'quoteColor': quoteColor,
    'codeBackgroundColor': codeBackgroundColor,
    'codeTextColor': codeTextColor,
    'dividerColor': dividerColor,
    'paragraphSpacing': paragraphSpacing,
    'headingSpacing': headingSpacing,
    'lineHeight': lineHeight,
    'pageMargin': pageMargin,
  };

  factory FormattingTemplate.fromJson(Map<String, dynamic> json) {
    return FormattingTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
      fontFamily: json['fontFamily'] as String? ?? 'Roboto',
      bodyFontSize: (json['bodyFontSize'] as num).toDouble(),
      h1FontSize: (json['h1FontSize'] as num).toDouble(),
      h2FontSize: (json['h2FontSize'] as num).toDouble(),
      h3FontSize: (json['h3FontSize'] as num).toDouble(),
      h4FontSize: (json['h4FontSize'] as num).toDouble(),
      h5FontSize: (json['h5FontSize'] as num).toDouble(),
      h6FontSize: (json['h6FontSize'] as num).toDouble(),
      bodyFontWeight: json['bodyFontWeight'] as int? ?? 3,
      headingFontWeight: json['headingFontWeight'] as int? ?? 5,
      backgroundColor: json['backgroundColor'] as int,
      textColor: json['textColor'] as int,
      headingColor: json['headingColor'] as int,
      primaryColor: json['primaryColor'] as int,
      secondaryColor: json['secondaryColor'] as int,
      accentColor: json['accentColor'] as int,
      quoteColor: json['quoteColor'] as int,
      codeBackgroundColor: json['codeBackgroundColor'] as int,
      codeTextColor: json['codeTextColor'] as int,
      dividerColor: json['dividerColor'] as int,
      paragraphSpacing: (json['paragraphSpacing'] as num).toDouble(),
      headingSpacing: (json['headingSpacing'] as num).toDouble(),
      lineHeight: (json['lineHeight'] as num).toDouble(),
      pageMargin: (json['pageMargin'] as num).toDouble(),
    );
  }

  FormattingTemplate copyWith({
    String? name,
    String? description,
    String? fontFamily,
    double? bodyFontSize,
    double? h1FontSize,
    double? h2FontSize,
    double? h3FontSize,
    double? h4FontSize,
    double? h5FontSize,
    double? h6FontSize,
    int? bodyFontWeight,
    int? headingFontWeight,
    int? backgroundColor,
    int? textColor,
    int? headingColor,
    int? primaryColor,
    int? secondaryColor,
    int? accentColor,
    int? quoteColor,
    int? codeBackgroundColor,
    int? codeTextColor,
    int? dividerColor,
    double? paragraphSpacing,
    double? headingSpacing,
    double? lineHeight,
    double? pageMargin,
  }) {
    return FormattingTemplate(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      isBuiltIn: isBuiltIn,
      fontFamily: fontFamily ?? this.fontFamily,
      bodyFontSize: bodyFontSize ?? this.bodyFontSize,
      h1FontSize: h1FontSize ?? this.h1FontSize,
      h2FontSize: h2FontSize ?? this.h2FontSize,
      h3FontSize: h3FontSize ?? this.h3FontSize,
      h4FontSize: h4FontSize ?? this.h4FontSize,
      h5FontSize: h5FontSize ?? this.h5FontSize,
      h6FontSize: h6FontSize ?? this.h6FontSize,
      bodyFontWeight: bodyFontWeight ?? this.bodyFontWeight,
      headingFontWeight: headingFontWeight ?? this.headingFontWeight,
      backgroundColor: backgroundColor ?? this.backgroundColor,
      textColor: textColor ?? this.textColor,
      headingColor: headingColor ?? this.headingColor,
      primaryColor: primaryColor ?? this.primaryColor,
      secondaryColor: secondaryColor ?? this.secondaryColor,
      accentColor: accentColor ?? this.accentColor,
      quoteColor: quoteColor ?? this.quoteColor,
      codeBackgroundColor: codeBackgroundColor ?? this.codeBackgroundColor,
      codeTextColor: codeTextColor ?? this.codeTextColor,
      dividerColor: dividerColor ?? this.dividerColor,
      paragraphSpacing: paragraphSpacing ?? this.paragraphSpacing,
      headingSpacing: headingSpacing ?? this.headingSpacing,
      lineHeight: lineHeight ?? this.lineHeight,
      pageMargin: pageMargin ?? this.pageMargin,
    );
  }
}
