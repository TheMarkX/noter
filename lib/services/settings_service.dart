import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SettingsService extends ChangeNotifier {
  SettingsService._() {
    _ready = _loadSettings();
  }

  static final SettingsService instance = SettingsService._();

  static const String _autosaveKey = 'autosave_enabled';

  bool _isAutosaveEnabled = true;

  late final Future<void> _ready;

  bool get isAutosaveEnabled => _isAutosaveEnabled;

  Future<void> get ready => _ready;

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();

    // Autosave is enabled by default.
    _isAutosaveEnabled = prefs.getBool(_autosaveKey) ?? true;

    notifyListeners();
  }

  Future<void> setAutosaveEnabled(bool enabled) async {
    await ready;

    if (_isAutosaveEnabled == enabled) return;

    final prefs = await SharedPreferences.getInstance();

    await prefs.setBool(_autosaveKey, enabled);

    _isAutosaveEnabled = enabled;

    notifyListeners();
  }
}
