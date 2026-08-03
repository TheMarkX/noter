class MarkdownFormatter {
  static String format(String input) {
    final originalLines = input.split('\n');
    // Normalize page break markers
    final normalizedLines = <String>[];

    for (final line in originalLines) {
      if (line.contains("/p")) {
        final parts = line.split("/p");

        if (parts[0].trim().isNotEmpty) {
          normalizedLines.add(parts[0].trim());
        }

        normalizedLines.add("/p");

        if (parts.length > 1 && parts[1].trim().isNotEmpty) {
          normalizedLines.add(parts[1].trim());
        }
      } else {
        normalizedLines.add(line);
      }
    }
    final lines = normalizedLines;
    final output = <String>[];

    int i = 0;

    while (i < lines.length) {
      String current = lines[i].trim();

      // Skip blank lines
      if (current.isEmpty) {
        output.add('');
        i++;
        continue;
      }

      current = _formatInline(current);

      // ---------- Standalone Special Blocks ----------

      final special = _formatSpecialBlock(current);

      if (special != null) {
        output.addAll(special);
        i++;
        continue;
      }
      if (_isTableRow(current)) {
        output.add(current);

        if (i + 1 < lines.length && _isTableRow(lines[i + 1].trim())) {
          final cols = current.split("|").length - 2;

          output.add("|${List.generate(cols, (_) => "------").join("|")}|");

          i++;

          while (i < lines.length && _isTableRow(lines[i].trim())) {
            output.add(lines[i].trim());
            i++;
          }

          continue;
        }
      }

      // ---------- Heading ----------

      final nextIsBlank = i < lines.length - 1 && lines[i + 1].trim().isEmpty;

      if (nextIsBlank) {
        output.add("# $current");
        i++;
        continue;
      }

      // ---------- Bullet Block ----------

      // ---------- Bullet Block ----------

      while (i < lines.length &&
          lines[i].trim().isNotEmpty &&
          lines[i].trim() != "/p" &&
          (i == lines.length - 1 || lines[i + 1].trim().isNotEmpty)) {
        String line = _formatInline(lines[i].trim());

        final special = _formatSpecialBlock(line);

        if (special != null) {
          output.addAll(special);
        } else if (_isManualListItem(line)) {
          output.add(line);
        } else {
          output.add("- $line");
        }

        i++;
      }

      // Handle page break after finishing the current block
      if (i < lines.length && lines[i].trim() == "/p") {
        // Add a blank line before the page break if needed
        if (output.isNotEmpty && output.last.isNotEmpty) {
          output.add("");
        }

        output.add("/p");
        i++;
      }
    }

    String markdown = output.join('\n');

    return markdown;
  }

  static List<String>? _formatSpecialBlock(String line) {
    if (line.trim() == "/p") {
      return ["/p"];
    }

    if (line.startsWith("[ ]")) {
      return ["- [ ] ${line.substring(3).trim()}"];
    }

    if (line.startsWith("[x]") || line.startsWith("[X]")) {
      return ["- [x] ${line.substring(3).trim()}"];
    }
    if (line.startsWith("//")) {
      return ["> *Comment:* ${line.substring(2).trim()}"];
    }

    if (line.startsWith("=>")) {
      return ["```", line.substring(2).trim(), "```"];
    }

    if (line.startsWith("=")) {
      return ["> **📖 Definition:** ${line.substring(1).trim()}"];
    }

    if (line.startsWith("!")) {
      return ["> **⚠ Important:** ${line.substring(1).trim()}"];
    }

    if (line.startsWith("?")) {
      return ["> **❓ Question:** ${line.substring(1).trim()}"];
    }

    return null;
  }

  static bool _isManualListItem(String line) {
    line = line.trim();

    if (line == "/p") {
      return true;
    }

    // 1. 2. 3.
    if (RegExp(r'^\d+\.\s+').hasMatch(line)) {
      return true;
    }

    // A. B. C.
    if (RegExp(r'^[A-Z]\.\s+').hasMatch(line)) {
      return true;
    }

    // a. b. c.
    if (RegExp(r'^[a-z]\.\s+').hasMatch(line)) {
      return true;
    }

    // I. II. III. IV...
    if (RegExp(r'^[IVXLCDM]+\.\s+').hasMatch(line)) {
      return true;
    }

    // i. ii. iii. iv...
    if (RegExp(r'^[ivxlcdm]+\.\s+').hasMatch(line)) {
      return true;
    }

    return false;
  }

  static bool _isTableRow(String line) {
    return line.startsWith("|") && line.endsWith("|");
  }

  static String _formatInline(String text) {
    text = text.replaceAllMapped(
      RegExp(r'\^\((.+?)\)'),
      (m) => '<sup>${m.group(1)}</sup>',
    );
    text = text.replaceAllMapped(
      RegExp(r'_\((.+?)\)'),
      (m) => '<sub>${m.group(1)}</sub>',
    );
    text = text.replaceAllMapped(
      RegExp(r'==(.+?)=='),
      (m) => '**${m.group(1)}**',
    );
    // Bold
    text = text.replaceAllMapped(
      RegExp(r'\*(.+?)\*'),
      (m) => '**${m.group(1)}**',
    );

    // Italic
    text = text.replaceAllMapped(RegExp(r'_(.+?)_'), (m) => '*${m.group(1)}*');

    // Strikethrough
    text = text.replaceAllMapped(
      RegExp(r'~(.+?)~'),
      (m) => '~~${m.group(1)}~~',
    );

    // Inline code
    text = text.replaceAllMapped(RegExp(r'`(.+?)`'), (m) => '`${m.group(1)}`');

    // Arrows (longest first)
    text = text.replaceAll("<=>", "⇔");
    text = text.replaceAll("<->", "↔");
    text = text.replaceAll("<=", "⇐");
    text = text.replaceAll("->", "→");
    text = text.replaceAll("<-", "←");

    // Don't include this if => already means Formula Block
    // text = text.replaceAll("=>", "⇒");

    const greek = {
      r'\alpha': 'α',
      r'\beta': 'β',
      r'\gamma': 'γ',
      r'\delta': 'δ',
      r'\epsilon': 'ε',
      r'\theta': 'θ',
      r'\lambda': 'λ',
      r'\mu': 'μ',
      r'\pi': 'π',
      r'\sigma': 'σ',
      r'\omega': 'ω',
    };

    greek.forEach((key, value) {
      text = text.replaceAll(key, value);
    });

    return text;
  }
}
