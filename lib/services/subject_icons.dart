class SubjectEmoji {
  static const Map<String, String> _keywords = {
    // Business & Finance
    "business mathematics": "🧮",
    "business maths": "🧮",
    "business math": "🧮",
    "engineering mathematics": "🧮",
    "engineering maths": "🧮",
    "engineering math": "🧮",
    "mathematics": "🧮",
    "maths": "🧮",
    "math": "🧮",

    "accounting": "💰",
    "economics": "📈",
    "business": "💼",

    // Computing & Data
    "computer science": "💻",
    "computer": "💻",
    "computing": "💻",
    "data science": "📊",
    "analysis": "📈",
    "idea": "💡",
    "ideas": "💡",
    "statistics": "📊",
    "biostatistics": "📊",
    "bioinformatics": "🧬",

    // Medical & Pharmacy
    "pharmacy": "💊",
    "pharmacology": "💊",
    "pharmacognosy": "🌿",
    "pharmaceutics": "💉",
    "dosage form science": "💉",
    "dosage form": "💉",
    "physical pharmacy": "⚗️",

    "medicinal chemistry": "🧪",
    "pharmaceutical chemistry": "⚗️",
    "p. chemistry": "⚗️",

    "organic chemistry": "🧪",
    "inorganic chemistry": "🧪",
    "chemistry": "🧪",

    "medicine": "🩺",
    "pathology": "🩸",
    "microbiology": "🦠",
    "immunology": "🛡️",

    "anatomy": "🫀",
    "physiology": "❤️",

    "biology": "🧬",
    "biochemistry": "🧬",

    // Sciences
    "physics": "⚛️",
    "astronomy": "🔭",
    "cosmology": "🌌",

    // Humanities
    "history": "🏛️",
    "world history": "🏛️",
    "social studies": "👥",
    "social study": "👥",
    "social sciences": "👥",
    "social science": "👥",
    "politics": "🏛️",
    "geography": "🌍",
    "english": "📚",
    "art": "🎨",
  };

  static String get(String subject) {
    final s = subject.toLowerCase().trim();

    for (final entry in _keywords.entries) {
      if (s.contains(entry.key)) {
        return entry.value;
      }
    }

    return "📝";
  }
}
