import 'package:noter/services/file_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class FavoritesService {
  static const String _key = "favorites";

  Future<SharedPreferences> get _prefs async => SharedPreferences.getInstance();

  Future<List<String>> getFavorites() async {
    final prefs = await SharedPreferences.getInstance();

    final favorites = prefs.getStringList("favorites") ?? [];

    final files = await FileService().getNotes();

    final validFavorites = favorites
        .where((fav) => files.contains(fav))
        .toList();

    await prefs.setStringList("favorites", validFavorites);

    return validFavorites;
  }

  Future<bool> isFavorite(String noteName) async {
    final favorites = await getFavorites();
    return favorites.contains(noteName);
  }

  Future<void> add(String noteName) async {
    final prefs = await _prefs;
    final favorites = await getFavorites();

    if (!favorites.contains(noteName)) {
      favorites.add(noteName);
      await prefs.setStringList(_key, favorites);
    }
  }

  Future<void> remove(String noteName) async {
    final prefs = await _prefs;
    final favorites = await getFavorites();

    favorites.remove(noteName);
    await prefs.setStringList(_key, favorites);
  }

  Future<void> toggle(String noteName) async {
    if (await isFavorite(noteName)) {
      await remove(noteName);
    } else {
      await add(noteName);
    }
  }

  Future<void> rename(String oldName, String newName) async {
    final prefs = await _prefs;
    final favorites = await getFavorites();

    final index = favorites.indexOf(oldName);

    if (index != -1) {
      favorites[index] = newName;
      await prefs.setStringList(_key, favorites);
    }
  }

  Future<void> delete(String noteName) async {
    await remove(noteName);
  }

  Future<void> clear() async {
    final prefs = await _prefs;
    await prefs.remove(_key);
  }
}
