import 'package:flutter/material.dart';

class CodeTheme {
  final String id;
  final String name;
  final Color background;
  final Color foreground;
  final Color keyword;
  final Color string;
  final Color comment;
  final Color number;
  final Color function;
  final Color type;
  final Color operator;
  final Color punctuation;
  final Color variable;

  const CodeTheme({
    required this.id,
    required this.name,
    required this.background,
    required this.foreground,
    required this.keyword,
    required this.string,
    required this.comment,
    required this.number,
    required this.function,
    required this.type,
    required this.operator,
    required this.punctuation,
    required this.variable,
  });

  static const dark = CodeTheme(
    id: 'dark',
    name: 'Dark',
    background: Color(0xFF242424),
    foreground: Color(0xFFE6E6E6),
    keyword: Color(0xFFC792EA),
    string: Color(0xFFC3E88D),
    comment: Color(0xFF777777),
    number: Color(0xFFF78C6C),
    function: Color(0xFF82AAFF),
    type: Color(0xFFFFCB6B),
    operator: Color(0xFF89DDFF),
    punctuation: Color(0xFFB0BEC5),
    variable: Color(0xFFE6E6E6),
  );

  static const light = CodeTheme(
    id: 'light',
    name: 'Light',
    background: Color(0xFFF5F5F5),
    foreground: Color(0xFF242424),
    keyword: Color(0xFF7B1FA2),
    string: Color(0xFF388E3C),
    comment: Color(0xFF808080),
    number: Color(0xFFE65100),
    function: Color(0xFF1565C0),
    type: Color(0xFF795548),
    operator: Color(0xFF00838F),
    punctuation: Color(0xFF616161),
    variable: Color(0xFF242424),
  );

  static const githubDark = CodeTheme(
    id: 'github_dark',
    name: 'GitHub Dark',
    background: Color(0xFF0D1117),
    foreground: Color(0xFFE6EDF3),
    keyword: Color(0xFFFF7B72),
    string: Color(0xFFA5D6FF),
    comment: Color(0xFF8B949E),
    number: Color(0xFF79C0FF),
    function: Color(0xFFD2A8FF),
    type: Color(0xFFFFA657),
    operator: Color(0xFFFF7B72),
    punctuation: Color(0xFFE6EDF3),
    variable: Color(0xFFE6EDF3),
  );
}
