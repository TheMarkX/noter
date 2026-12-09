import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/formatting_template.dart';

class FormattingTemplateService {
  static const String defaultTemplateId = 'academic';
  static const String customTemplateId = 'custom';

  static const String _customTemplateKey = 'noter_custom_template';
  static const String _noteTemplatesKey = 'noter_note_templates';

  late SharedPreferences _preferences;
  bool _initialized = false;

  late final List<FormattingTemplate> _builtInTemplates =
      _createBuiltInTemplates();

  Future<void> initialize() async {
    if (_initialized) return;

    _preferences = await SharedPreferences.getInstance();
    _initialized = true;
  }

  List<FormattingTemplate> _createBuiltInTemplates() {
    FormattingTemplate create({
      required String id,
      required String name,
      required String description,
      required String font,
      required double body,
      required double h1,
      required double h2,
      required double h3,
      required double h4,
      required double h5,
      required double h6,
      required int weight,
      required int background,
      required int text,
      required int heading,
      required int primary,
      required int secondary,
      required int accent,
      required int quote,
      required int codeBackground,
      required int codeText,
      required int divider,
      required double paragraph,
      required double headingSpacing,
      required double lineHeight,
      required double margin,
    }) {
      return FormattingTemplate(
        id: id,
        name: name,
        description: description,
        isBuiltIn: true,
        fontFamily: font,
        bodyFontSize: body,
        h1FontSize: h1,
        h2FontSize: h2,
        h3FontSize: h3,
        h4FontSize: h4,
        h5FontSize: h5,
        h6FontSize: h6,
        bodyFontWeight: 3,
        headingFontWeight: weight,
        backgroundColor: background,
        textColor: text,
        headingColor: heading,
        primaryColor: primary,
        secondaryColor: secondary,
        accentColor: accent,
        quoteColor: quote,
        codeBackgroundColor: codeBackground,
        codeTextColor: codeText,
        dividerColor: divider,
        paragraphSpacing: paragraph,
        headingSpacing: headingSpacing,
        lineHeight: lineHeight,
        pageMargin: margin,
      );
    }

    return [
      // 1. ACADEMIC — The Scholar
      create(
        id: 'academic',
        name: 'Academic',
        description: 'Structured scholarly typography for research and study.',
        font: 'Roboto',
        body: 11,
        h1: 27,
        h2: 21,
        h3: 17,
        h4: 15,
        h5: 13,
        h6: 11,
        weight: 5,
        background: 0xFFFFFFFF,
        text: 0xFF30343B,
        heading: 0xFF183B66,
        primary: 0xFF245B91,
        secondary: 0xFF62758A,
        accent: 0xFF2878C8,
        quote: 0xFF52677E,
        codeBackground: 0xFFF0F3F7,
        codeText: 0xFF263B53,
        divider: 0xFFD8E0E8,
        paragraph: 11,
        headingSpacing: 20,
        lineHeight: 1.6,
        margin: 44,
      ),

      // 2. PROFESSIONAL — The Executive
      create(
        id: 'professional',
        name: 'Professional',
        description: 'Refined corporate styling for reports and documentation.',
        font: 'Arial',
        body: 11,
        h1: 29,
        h2: 22,
        h3: 18,
        h4: 15,
        h5: 13,
        h6: 11,
        weight: 6,
        background: 0xFFFFFFFF,
        text: 0xFF292D32,
        heading: 0xFF172A3A,
        primary: 0xFF1D405C,
        secondary: 0xFF64717D,
        accent: 0xFF008C91,
        quote: 0xFF42666A,
        codeBackground: 0xFFF1F4F5,
        codeText: 0xFF23444B,
        divider: 0xFFD9E0E3,
        paragraph: 8,
        headingSpacing: 23,
        lineHeight: 1.5,
        margin: 48,
      ),

      // 3. CLASSIC — The Manuscript
      create(
        id: 'classic',
        name: 'Classic',
        description: 'Timeless book-inspired serif typography and warm tones.',
        font: 'Georgia',
        body: 11,
        h1: 29,
        h2: 22,
        h3: 18,
        h4: 15,
        h5: 13,
        h6: 11,
        weight: 5,
        background: 0xFFFFFCF5,
        text: 0xFF39332D,
        heading: 0xFF563B2C,
        primary: 0xFF754C36,
        secondary: 0xFF87776A,
        accent: 0xFFB17A48,
        quote: 0xFF705B4C,
        codeBackground: 0xFFF3EEE7,
        codeText: 0xFF513D30,
        divider: 0xFFE0D5C8,
        paragraph: 12,
        headingSpacing: 22,
        lineHeight: 1.75,
        margin: 52,
      ),

      // 4. CREATIVE — The Canvas
      create(
        id: 'creative',
        name: 'Creative',
        description: 'Expressive typography with vibrant editorial accents.',
        font: 'Roboto',
        body: 11,
        h1: 32,
        h2: 24,
        h3: 19,
        h4: 16,
        h5: 13,
        h6: 11,
        weight: 7,
        background: 0xFFFFFFFF,
        text: 0xFF34313D,
        heading: 0xFF492C70,
        primary: 0xFF6842A5,
        secondary: 0xFF80758E,
        accent: 0xFFE06A8D,
        quote: 0xFF765B8F,
        codeBackground: 0xFFF5F0FA,
        codeText: 0xFF4E326C,
        divider: 0xFFE4D8F0,
        paragraph: 13,
        headingSpacing: 25,
        lineHeight: 1.65,
        margin: 44,
      ),

      // 5. MINIMAL — The Essential
      create(
        id: 'minimal',
        name: 'Minimal',
        description: 'Quiet monochromatic styling with effortless readability.',
        font: 'Roboto',
        body: 10.5,
        h1: 24,
        h2: 19,
        h3: 16,
        h4: 14,
        h5: 12,
        h6: 11,
        weight: 5,
        background: 0xFFFFFFFF,
        text: 0xFF404040,
        heading: 0xFF242424,
        primary: 0xFF333333,
        secondary: 0xFF858585,
        accent: 0xFF777777,
        quote: 0xFF777777,
        codeBackground: 0xFFF5F5F5,
        codeText: 0xFF333333,
        divider: 0xFFE8E8E8,
        paragraph: 8,
        headingSpacing: 16,
        lineHeight: 1.5,
        margin: 40,
      ),
    ];
  }

  Future<List<FormattingTemplate>> getTemplates() async {
    await initialize();

    final custom = await getCustomTemplate();

    return [..._builtInTemplates, custom];
  }

  FormattingTemplate getBuiltInTemplate(String id) {
    return _builtInTemplates.firstWhere(
      (template) => template.id == id,
      orElse: () => _builtInTemplates.first,
    );
  }

  Future<FormattingTemplate> getCustomTemplate() async {
    await initialize();

    final jsonString = _preferences.getString(_customTemplateKey);

    if (jsonString != null) {
      try {
        return FormattingTemplate.fromJson(
          jsonDecode(jsonString) as Map<String, dynamic>,
        );
      } catch (_) {
        // Restore the default Custom configuration if stored data is invalid.
      }
    }

    return _createDefaultCustomTemplate();
  }

  FormattingTemplate _createDefaultCustomTemplate() {
    final academic = getBuiltInTemplate(defaultTemplateId);

    return FormattingTemplate(
      id: customTemplateId,
      name: 'Custom',
      description: 'Your personal formatting style.',
      isBuiltIn: false,
      fontFamily: academic.fontFamily,
      bodyFontSize: academic.bodyFontSize,
      h1FontSize: academic.h1FontSize,
      h2FontSize: academic.h2FontSize,
      h3FontSize: academic.h3FontSize,
      h4FontSize: academic.h4FontSize,
      h5FontSize: academic.h5FontSize,
      h6FontSize: academic.h6FontSize,
      bodyFontWeight: academic.bodyFontWeight,
      headingFontWeight: academic.headingFontWeight,
      backgroundColor: academic.backgroundColor,
      textColor: academic.textColor,
      headingColor: academic.headingColor,
      primaryColor: academic.primaryColor,
      secondaryColor: academic.secondaryColor,
      accentColor: academic.accentColor,
      quoteColor: academic.quoteColor,
      codeBackgroundColor: academic.codeBackgroundColor,
      codeTextColor: academic.codeTextColor,
      dividerColor: academic.dividerColor,
      paragraphSpacing: academic.paragraphSpacing,
      headingSpacing: academic.headingSpacing,
      lineHeight: academic.lineHeight,
      pageMargin: academic.pageMargin,
    );
  }

  Future<void> saveCustomTemplate(FormattingTemplate template) async {
    await initialize();

    final custom = FormattingTemplate(
      id: customTemplateId,
      name: 'Custom',
      description: 'Your personal formatting style.',
      isBuiltIn: false,
      fontFamily: template.fontFamily,
      bodyFontSize: template.bodyFontSize,
      h1FontSize: template.h1FontSize,
      h2FontSize: template.h2FontSize,
      h3FontSize: template.h3FontSize,
      h4FontSize: template.h4FontSize,
      h5FontSize: template.h5FontSize,
      h6FontSize: template.h6FontSize,
      bodyFontWeight: template.bodyFontWeight,
      headingFontWeight: template.headingFontWeight,
      backgroundColor: template.backgroundColor,
      textColor: template.textColor,
      headingColor: template.headingColor,
      primaryColor: template.primaryColor,
      secondaryColor: template.secondaryColor,
      accentColor: template.accentColor,
      quoteColor: template.quoteColor,
      codeBackgroundColor: template.codeBackgroundColor,
      codeTextColor: template.codeTextColor,
      dividerColor: template.dividerColor,
      paragraphSpacing: template.paragraphSpacing,
      headingSpacing: template.headingSpacing,
      lineHeight: template.lineHeight,
      pageMargin: template.pageMargin,
    );

    await _preferences.setString(
      _customTemplateKey,
      jsonEncode(custom.toJson()),
    );
  }

  Future<void> assignTemplateToNote({
    required String noteKey,
    required String templateId,
  }) async {
    await initialize();

    final assignments = _getNoteAssignments();
    assignments[noteKey] = templateId;

    await _preferences.setString(_noteTemplatesKey, jsonEncode(assignments));
  }

  Future<String> getTemplateIdForNote(String noteKey) async {
    await initialize();

    final assignments = _getNoteAssignments();

    return assignments[noteKey] ?? defaultTemplateId;
  }

  Future<FormattingTemplate> getTemplateForNote(String noteKey) async {
    final templateId = await getTemplateIdForNote(noteKey);
    return getTemplateById(templateId);
  }

  Future<FormattingTemplate> getTemplateById(String id) async {
    await initialize();

    if (id == customTemplateId) {
      return getCustomTemplate();
    }

    return getBuiltInTemplate(id);
  }

  Future<void> renameNoteAssignment({
    required String oldNoteKey,
    required String newNoteKey,
  }) async {
    await initialize();

    final assignments = _getNoteAssignments();

    final existingTemplate = assignments.remove(oldNoteKey);

    if (existingTemplate != null) {
      assignments[newNoteKey] = existingTemplate;
    }

    await _preferences.setString(_noteTemplatesKey, jsonEncode(assignments));
  }

  Future<void> removeNoteAssignment(String noteKey) async {
    await initialize();

    final assignments = _getNoteAssignments();
    assignments.remove(noteKey);

    await _preferences.setString(_noteTemplatesKey, jsonEncode(assignments));
  }

  Map<String, String> _getNoteAssignments() {
    final jsonString = _preferences.getString(_noteTemplatesKey);

    if (jsonString == null) return {};

    try {
      final decoded = jsonDecode(jsonString) as Map<String, dynamic>;

      return decoded.map((key, value) => MapEntry(key, value.toString()));
    } catch (_) {
      return {};
    }
  }
}
