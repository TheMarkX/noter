import 'package:flutter/material.dart';

import '../models/formatting_template.dart';
import '../services/formatting_template_service.dart';

class FormattingTemplateDialog extends StatefulWidget {
  const FormattingTemplateDialog({super.key});

  static Future<FormattingTemplate?> show(BuildContext context) {
    return showDialog<FormattingTemplate>(
      context: context,
      builder: (_) => const FormattingTemplateDialog(),
    );
  }

  @override
  State<FormattingTemplateDialog> createState() =>
      _FormattingTemplateDialogState();
}

class _FormattingTemplateDialogState extends State<FormattingTemplateDialog> {
  final FormattingTemplateService _service = FormattingTemplateService();

  List<FormattingTemplate> _templates = [];

  String _selectedId = FormattingTemplateService.defaultTemplateId;

  bool _isLoading = true;

  FormattingTemplate? get _selectedTemplate {
    for (final template in _templates) {
      if (template.id == _selectedId) {
        return template;
      }
    }

    return _templates.isNotEmpty ? _templates.first : null;
  }

  List<FormattingTemplate> get _dropdownTemplates {
    final selected = _selectedTemplate;

    if (selected == null) return _templates;

    return [
      selected,
      ..._templates.where((template) => template.id != _selectedId),
    ];
  }

  @override
  void initState() {
    super.initState();
    _loadTemplates();
  }

  Future<void> _loadTemplates() async {
    final templates = await _service.getTemplates();

    if (!mounted) return;

    // Get the five actual built-in templates.
    final builtInTemplates = templates
        .where((template) => template.isBuiltIn)
        .toList();

    // Use Academic as the base for temporary placeholders.
    final academicTemplate = builtInTemplates.firstWhere(
      (template) => template.id == FormattingTemplateService.defaultTemplateId,
    );

    // Generate 10 temporary templates for dropdown testing.
    final placeholderTemplates = List.generate(10, (index) {
      final number = index + 1;

      return FormattingTemplate(
        id: 'placeholder_$number',
        name: 'Placeholder $number',
        description: 'Temporary template for dropdown testing.',
        isBuiltIn: true,

        fontFamily: academicTemplate.fontFamily,
        bodyFontSize: academicTemplate.bodyFontSize,
        h1FontSize: academicTemplate.h1FontSize,
        h2FontSize: academicTemplate.h2FontSize,
        h3FontSize: academicTemplate.h3FontSize,
        h4FontSize: academicTemplate.h4FontSize,
        h5FontSize: academicTemplate.h5FontSize,
        h6FontSize: academicTemplate.h6FontSize,

        bodyFontWeight: academicTemplate.bodyFontWeight,
        headingFontWeight: academicTemplate.headingFontWeight,

        backgroundColor: academicTemplate.backgroundColor,
        textColor: academicTemplate.textColor,
        headingColor: academicTemplate.headingColor,
        primaryColor: academicTemplate.primaryColor,
        secondaryColor: academicTemplate.secondaryColor,
        accentColor: academicTemplate.accentColor,
        quoteColor: academicTemplate.quoteColor,
        codeBackgroundColor: academicTemplate.codeBackgroundColor,
        codeTextColor: academicTemplate.codeTextColor,
        dividerColor: academicTemplate.dividerColor,

        paragraphSpacing: academicTemplate.paragraphSpacing,
        headingSpacing: academicTemplate.headingSpacing,
        lineHeight: academicTemplate.lineHeight,
        pageMargin: academicTemplate.pageMargin,
      );
    });

    setState(() {
      _templates = [...builtInTemplates, ...placeholderTemplates];

      // Academic remains selected by default.
      _selectedId = FormattingTemplateService.defaultTemplateId;

      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final selectedTemplate = _selectedTemplate;

    final screenHeight = MediaQuery.of(context).size.height;
    final dialogHeight = (screenHeight - 80).clamp(420.0, 680.0).toDouble();

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: SizedBox(
        width: 540,
        height: dialogHeight,
        child: Padding(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Choose Format',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              // Format dropdown
              if (_isLoading)
                const Center(child: CircularProgressIndicator())
              else if (_templates.isEmpty)
                const Text('No formatting templates available.')
              else
                DropdownButtonFormField<String>(
                  initialValue: _selectedId,
                  isExpanded: true,
                  menuMaxHeight: 300,
                  borderRadius: BorderRadius.circular(12),
                  decoration: InputDecoration(
                    labelText: 'Template',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                  items: _dropdownTemplates.map((template) {
                    final isSelected = template.id == _selectedId;

                    return DropdownMenuItem<String>(
                      value: template.id,
                      child: Row(
                        children: [
                          SizedBox(
                            width: 28,
                            child: isSelected
                                ? Icon(
                                    Icons.check,
                                    size: 18,
                                    color: Theme.of(
                                      context,
                                    ).colorScheme.primary,
                                  )
                                : null,
                          ),
                          Expanded(
                            child: Text(
                              template.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                  selectedItemBuilder: (context) {
                    return _dropdownTemplates.map((template) {
                      return Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          template.name,
                          overflow: TextOverflow.ellipsis,
                        ),
                      );
                    }).toList();
                  },
                  onChanged: (value) {
                    if (value == null) return;

                    setState(() {
                      _selectedId = value;
                    });
                  },
                ),

              const SizedBox(height: 22),

              // Example heading
              Text(
                'Example use',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                'See how your notes will look with this format.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),

              const SizedBox(height: 14),

              // Document preview
              Expanded(
                child: Center(
                  child: _isLoading || selectedTemplate == null
                      ? const CircularProgressIndicator()
                      : SingleChildScrollView(
                          child: _TemplatePreview(template: selectedTemplate),
                        ),
                ),
              ),

              const SizedBox(height: 18),

              // Actions
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: selectedTemplate == null
                          ? null
                          : () {
                              Navigator.pop(context, selectedTemplate);
                            },
                      child: const Text('Create note'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TemplatePreview extends StatelessWidget {
  final FormattingTemplate template;

  const _TemplatePreview({required this.template});

  @override
  Widget build(BuildContext context) {
    // Dark document background for Noter's dark theme.
    const documentBackground = Color(0xFF171717);
    const defaultTextColor = Color(0xFFE0E0E0);
    const subtleTextColor = Color(0xFF999999);

    // Brighten template colors for visibility on the dark document.
    Color lighten(Color color, [double amount = 0.35]) {
      return Color.lerp(color, Colors.white, amount)!;
    }

    final headingColor = lighten(Color(template.headingColor), 0.40);
    final accentColor = lighten(Color(template.accentColor), 0.45);
    final quoteColor = lighten(Color(template.quoteColor), 0.40);
    final dividerColor = lighten(Color(template.dividerColor), 0.25);

    return Container(
      width: 290,
      constraints: const BoxConstraints(minHeight: 360),
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 28),
      decoration: BoxDecoration(
        color: documentBackground,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.30),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: DefaultTextStyle(
        style: template.bodyStyle.copyWith(
          color: defaultTextColor,
          fontSize: 9,
          height: template.lineHeight,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'The Art of Learning',
              style: template.h1Style.copyWith(
                fontSize: 21,
                color: headingColor,
              ),
            ),

            const SizedBox(height: 7),

            Container(
              height: 3,
              width: 42,
              decoration: BoxDecoration(
                color: accentColor,
                borderRadius: BorderRadius.circular(4),
              ),
            ),

            const SizedBox(height: 17),

            Text(
              'Introduction',
              style: template.h2Style.copyWith(
                fontSize: 14,
                color: headingColor,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              'Lorem ipsum dolor sit amet, consectetur '
              'adipiscing elit. Sed do eiusmod tempor '
              'incididunt ut labore et dolore magna aliqua. '
              'Ut enim ad minim veniam, quis nostrud '
              'exercitation ullamco laboris.',
              style: template.bodyStyle.copyWith(
                fontSize: 9,
                color: defaultTextColor,
                height: template.lineHeight,
              ),
            ),

            const SizedBox(height: 15),

            Text(
              'Understanding the Basics',
              style: template.h3Style.copyWith(
                fontSize: 12,
                color: headingColor,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              'Duis aute irure dolor in reprehenderit in '
              'voluptate velit esse cillum dolore eu fugiat '
              'nulla pariatur. Excepteur sint occaecat '
              'cupidatat non proident.',
              style: template.bodyStyle.copyWith(
                fontSize: 9,
                color: defaultTextColor,
                height: template.lineHeight,
              ),
            ),

            const SizedBox(height: 14),

            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accentColor.withValues(alpha: 0.12),
                border: Border(left: BorderSide(color: accentColor, width: 3)),
              ),
              child: Text(
                '"Knowledge is the beginning of wisdom."',
                style: template.bodyStyle.copyWith(
                  fontSize: 9,
                  color: quoteColor,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),

            const SizedBox(height: 15),

            Text(
              'Key Takeaways',
              style: template.h3Style.copyWith(
                fontSize: 12,
                color: headingColor,
              ),
            ),

            const SizedBox(height: 6),

            _PreviewBullet(
              text: 'Consistency builds understanding.',
              color: defaultTextColor,
            ),

            _PreviewBullet(
              text: 'Practice reinforces knowledge.',
              color: defaultTextColor,
            ),

            _PreviewBullet(
              text: 'Curiosity encourages growth.',
              color: defaultTextColor,
            ),

            const SizedBox(height: 15),

            Container(
              height: 1,
              width: double.infinity,
              color: dividerColor.withValues(alpha: 0.65),
            ),

            const SizedBox(height: 7),

            Text(
              'NOTER  •  DOCUMENT PREVIEW',
              style: template.bodyStyle.copyWith(
                fontSize: 7,
                color: subtleTextColor,
                letterSpacing: 0.7,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreviewBullet extends StatelessWidget {
  final String text;
  final Color color;

  const _PreviewBullet({required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('•  ', style: TextStyle(color: color)),
          Expanded(
            child: Text(text, style: TextStyle(color: color, fontSize: 8)),
          ),
        ],
      ),
    );
  }
}
