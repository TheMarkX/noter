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
    return [
      // 1. Academic
      FormattingTemplate(
        id: 'academic',
        name: 'Academic',
        description: 'Structured typography for studying and research.',
        isBuiltIn: true,
        fontFamily: 'Roboto',
        bodyFontSize: 11,
        h1FontSize: 25,
        h2FontSize: 20,
        h3FontSize: 16,
        h4FontSize: 14,
        h5FontSize: 12,
        h6FontSize: 11,
        bodyFontWeight: 3,
        headingFontWeight: 5,
        backgroundColor: 0xFFFFFFFF,
        textColor: 0xFF30343B,
        headingColor: 0xFF183B66,
        primaryColor: 0xFF245B91,
        secondaryColor: 0xFF62758A,
        accentColor: 0xFF2878C8,
        quoteColor: 0xFF52677E,
        codeBackgroundColor: 0xFFF0F3F7,
        codeTextColor: 0xFF263B53,
        dividerColor: 0xFFD8E0E8,
        paragraphSpacing: 10,
        headingSpacing: 18,
        lineHeight: 1.55,
        pageMargin: 42,
      ),

      // 2. Professional
      FormattingTemplate(
        id: 'professional',
        name: 'Professional',
        description: 'Polished and confident for reports and documents.',
        isBuiltIn: true,
        fontFamily: 'Arial',
        bodyFontSize: 11,
        h1FontSize: 27,
        h2FontSize: 21,
        h3FontSize: 17,
        h4FontSize: 14,
        h5FontSize: 12,
        h6FontSize: 11,
        bodyFontWeight: 3,
        headingFontWeight: 6,
        backgroundColor: 0xFFFFFFFF,
        textColor: 0xFF292D32,
        headingColor: 0xFF172A3A,
        primaryColor: 0xFF1D405C,
        secondaryColor: 0xFF64717D,
        accentColor: 0xFF007F86,
        quoteColor: 0xFF506B77,
        codeBackgroundColor: 0xFFF1F4F5,
        codeTextColor: 0xFF23444B,
        dividerColor: 0xFFD9E0E3,
        paragraphSpacing: 9,
        headingSpacing: 20,
        lineHeight: 1.5,
        pageMargin: 45,
      ),

      // 3. Classic
      FormattingTemplate(
        id: 'classic',
        name: 'Classic',
        description: 'Traditional, book-inspired typography.',
        isBuiltIn: true,
        fontFamily: 'Georgia',
        bodyFontSize: 11,
        h1FontSize: 26,
        h2FontSize: 21,
        h3FontSize: 17,
        h4FontSize: 15,
        h5FontSize: 13,
        h6FontSize: 11,
        bodyFontWeight: 3,
        headingFontWeight: 5,
        backgroundColor: 0xFFFFFEFA,
        textColor: 0xFF39332D,
        headingColor: 0xFF563B2C,
        primaryColor: 0xFF754C36,
        secondaryColor: 0xFF87776A,
        accentColor: 0xFF9B673E,
        quoteColor: 0xFF705B4C,
        codeBackgroundColor: 0xFFF3EEE7,
        codeTextColor: 0xFF513D30,
        dividerColor: 0xFFE0D5C8,
        paragraphSpacing: 11,
        headingSpacing: 19,
        lineHeight: 1.65,
        pageMargin: 48,
      ),

      // 4. Creative
      FormattingTemplate(
        id: 'creative',
        name: 'Creative',
        description: 'Expressive headings with vibrant accents.',
        isBuiltIn: true,
        fontFamily: 'Roboto',
        bodyFontSize: 11,
        h1FontSize: 30,
        h2FontSize: 23,
        h3FontSize: 18,
        h4FontSize: 15,
        h5FontSize: 13,
        h6FontSize: 11,
        bodyFontWeight: 3,
        headingFontWeight: 7,
        backgroundColor: 0xFFFFFFFF,
        textColor: 0xFF34313D,
        headingColor: 0xFF492C70,
        primaryColor: 0xFF6842A5,
        secondaryColor: 0xFF80758E,
        accentColor: 0xFFE06A8D,
        quoteColor: 0xFF765B8F,
        codeBackgroundColor: 0xFFF5F0FA,
        codeTextColor: 0xFF4E326C,
        dividerColor: 0xFFE4D8F0,
        paragraphSpacing: 12,
        headingSpacing: 22,
        lineHeight: 1.6,
        pageMargin: 42,
      ),

      // 5. Minimal
      FormattingTemplate(
        id: 'minimal',
        name: 'Minimal',
        description: 'Quiet, clean, and distraction-free.',
        isBuiltIn: true,
        fontFamily: 'Roboto',
        bodyFontSize: 10.5,
        h1FontSize: 23,
        h2FontSize: 19,
        h3FontSize: 16,
        h4FontSize: 14,
        h5FontSize: 12,
        h6FontSize: 11,
        bodyFontWeight: 3,
        headingFontWeight: 5,
        backgroundColor: 0xFFFFFFFF,
        textColor: 0xFF404040,
        headingColor: 0xFF242424,
        primaryColor: 0xFF333333,
        secondaryColor: 0xFF858585,
        accentColor: 0xFF777777,
        quoteColor: 0xFF777777,
        codeBackgroundColor: 0xFFF5F5F5,
        codeTextColor: 0xFF333333,
        dividerColor: 0xFFE8E8E8,
        paragraphSpacing: 8,
        headingSpacing: 16,
        lineHeight: 1.45,
        pageMargin: 44,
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
