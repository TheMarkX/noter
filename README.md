# Noter

**Noter** is a minimalist Markdown note-taking app built with Flutter, designed for fast lecture note-taking without interrupting your flow.

Instead of forcing users to think about headings, bullet points, or Markdown syntax while writing, Noter follows a simple philosophy:

> **Write now, format automatically.**

This signature approach, called **Fingertip Formatting**, lets you focus entirely on capturing information. Once you save your notes, Noter automatically generates a clean, structured, read-only Markdown version based on simple writing rules.

---

## ✨ Features

- 📝 Create Markdown notes
- ⚡ **Fingertip Formatting** – automatically structure notes as Markdown
- 📖 Read-only formatted note viewer
- ✏️ Rename notes
- 🗑️ Delete notes
- ⭐ Add notes to favourites
- 🔍 Search notes instantly
- 📄 Preview exported PDFs
- 📤 Share notes as PDF
- 🎓 Subject-specific icons
- 🌙 Clean dark interface
- 📚 Built-in formatting guide explaining Fingertip Formatting rules

---

## 🧠 Fingertip Formatting

Traditional editors follow:

> **Write now → Format later**

Noter follows:

> **Write now → Format automatically**

Simply type naturally using line breaks and spacing. Noter interprets your writing and converts it into a properly structured Markdown document for you.

No toolbars.

No Markdown syntax.

No distractions.

Just write.

---

## 🛠 Tech Stack

### Framework

- Flutter
- Dart

### Packages

- `path_provider`
- `path`
- `flutter_markdown`
- `share_plus`
- `pdf`
- `printing`
- `google_fonts`
- `shared_preferences`

### Development Tools

- `flutter_launcher_icons`
- `flutter_native_splash`

---

## 📂 Project Structure

```text
lib/
├── models/
├── screens/
├── services/
├── widgets/
└── main.dart
```

---

## 🚀 Getting Started

```bash
git clone https://github.com/TheMarkx/noter.git
cd noter
flutter pub get
flutter run
```
