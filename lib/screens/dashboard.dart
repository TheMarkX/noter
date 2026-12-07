import 'package:flutter/material.dart';

import '../models/formatting_template.dart';
import '../services/favourites_service.dart';
import '../services/file_service.dart';
import '../services/formatting_template_service.dart';

import '../widgets/delete_dialog.dart';
import '../widgets/formatting_template_dialog.dart';
import '../widgets/note_tile.dart';
import '../widgets/rename_dialog.dart';

import 'note_editor.dart';
import 'settings_screen.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final FileService _fileService = FileService();
  final FavoritesService _favorites = FavoritesService();

  final FormattingTemplateService _templateService =
      FormattingTemplateService();

  late Future<List<String>> _notesFuture;

  List<String> _favoriteNotes = [];
  Map<String, DateTime> _lastEditedDates = {};

  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _notesFuture = _loadNotes();
  }

  // ------------------------------------------------------------
  // LOAD NOTES
  // ------------------------------------------------------------

  Future<List<String>> _loadNotes() async {
    final favorites = await _favorites.getFavorites();
    final notes = await _fileService.getNotes();

    final dates = await Future.wait(
      notes.map((noteName) => _fileService.getLastModified('$noteName.md')),
    );

    final editDates = Map<String, DateTime>.fromIterables(notes, dates);

    if (mounted) {
      setState(() {
        _favoriteNotes = favorites;
        _lastEditedDates = editDates;
      });
    }

    return notes;
  }

  Future<void> _refreshNotes() async {
    setState(() {
      _notesFuture = _loadNotes();
    });

    await _notesFuture;
  }

  // ------------------------------------------------------------
  // SETTINGS
  // ------------------------------------------------------------

  void _openSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const SettingsScreen()),
    );
  }

  // ------------------------------------------------------------
  // UPDATE RENAMED NOTE
  // ------------------------------------------------------------

  Future<void> _updateRenamedNote(String oldName, String newName) async {
    if (oldName == newName) return;

    // Move the template assignment to the renamed note.
    await _templateService.renameNoteAssignment(
      oldNoteKey: '$oldName.md',
      newNoteKey: '$newName.md',
    );

    // Keep favorites synchronized.
    await _favorites.rename(oldName, newName);

    final currentNotes = await _notesFuture;

    if (!mounted) return;

    final updatedNotes = currentNotes.map((note) {
      return note == oldName ? newName : note;
    }).toList();

    final existingDate = _lastEditedDates.remove(oldName);

    if (existingDate != null) {
      _lastEditedDates[newName] = existingDate;
    }

    if (_favoriteNotes.contains(oldName)) {
      _favoriteNotes.remove(oldName);

      if (!_favoriteNotes.contains(newName)) {
        _favoriteNotes.add(newName);
      }
    }

    setState(() {
      _notesFuture = Future.value(updatedNotes);
    });
  }

  // ------------------------------------------------------------
  // UPDATE EDITED DATE
  // ------------------------------------------------------------

  Future<void> _updateEditedDate(String fileName, DateTime modified) async {
    final noteName = _fileService.getBaseName(fileName);

    if (!mounted) return;

    setState(() {
      _lastEditedDates[noteName] = modified;
    });
  }

  // ------------------------------------------------------------
  // OPEN NOTE
  // ------------------------------------------------------------

  Future<void> _openNote(String noteName) async {
    // Old notes without an assignment automatically receive Academic.
    final templateId = await _templateService.getTemplateIdForNote(
      '$noteName.md',
    );

    if (!mounted) return;

    var currentDashboardName = noteName;

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NoteEditor(
          fileName: '$noteName.md',
          templateId: templateId,
          onRenamed: (newName) async {
            await _updateRenamedNote(currentDashboardName, newName);

            currentDashboardName = newName;
          },
          onSaved: (fileName, modified) {
            _updateEditedDate(fileName, modified);
          },
        ),
      ),
    );

    if (mounted) {
      await _refreshNotes();
    }
  }

  // ------------------------------------------------------------
  // RENAME NOTE
  // ------------------------------------------------------------

  Future<void> _renameNote(String noteName) async {
    final newName = await showRenameDialog(context, noteName);

    if (newName == null ||
        newName.trim().isEmpty ||
        newName.trim() == noteName) {
      return;
    }

    final trimmedName = newName.trim();

    try {
      // Rename the actual Markdown file first.
      await _fileService.rename(noteName, trimmedName);

      // Update favorites, template assignment, and Dashboard state.
      await _updateRenamedNote(noteName, trimmedName);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Renamed')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Rename failed: $e')));
    }
  }

  // ------------------------------------------------------------
  // DELETE NOTE
  // ------------------------------------------------------------

  Future<void> _deleteNote(String noteName) async {
    final confirmed = await showDeleteDialog(context, noteName);

    if (!confirmed) return;

    try {
      await _fileService.delete(noteName);
      await _favorites.delete(noteName);

      // Remove the note's template association.
      await _templateService.removeNoteAssignment('$noteName.md');

      await _refreshNotes();

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Deleted')));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Delete failed: $e')));
    }
  }

  // ------------------------------------------------------------
  // FAVORITES
  // ------------------------------------------------------------

  Future<void> _toggleFavorite(String noteName, bool isFavorite) async {
    await _favorites.toggle(noteName);

    await _refreshNotes();

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isFavorite ? 'Removed from favorites' : 'Added to favorites',
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // NOTE OPTIONS
  // ------------------------------------------------------------

  void _showNoteOptions(String noteName, bool isFavorite) {
    showModalBottomSheet(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(isFavorite ? Icons.star : Icons.star_border),
              title: Text(
                isFavorite ? 'Remove from Favorites' : 'Add to Favorites',
              ),
              onTap: () {
                Navigator.pop(context);
                _toggleFavorite(noteName, isFavorite);
              },
            ),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Rename'),
              onTap: () {
                Navigator.pop(context);
                _renameNote(noteName);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline),
              title: const Text('Delete'),
              onTap: () {
                Navigator.pop(context);
                _deleteNote(noteName);
              },
            ),
          ],
        ),
      ),
    );
  }

  // ------------------------------------------------------------
  // CREATE NOTE
  // ------------------------------------------------------------

  Future<void> _createNote() async {
    try {
      // Choose the template BEFORE creating the Markdown file.
      final FormattingTemplate? selectedTemplate =
          await FormattingTemplateDialog.show(context);

      if (!mounted || selectedTemplate == null) return;

      // Create the note only after the user confirms a template.
      final file = await _fileService.createNewNote();

      final name = file.uri.pathSegments.last.replaceFirst(
        RegExp(r'\.md$'),
        '',
      );

      // Save the template association using the Markdown filename.
      await _templateService.assignTemplateToNote(
        noteKey: '$name.md',
        templateId: selectedTemplate.id,
      );

      // Get its creation/modification date.
      final createdDate = await _fileService.getLastModified('$name.md');

      final currentNotes = await _notesFuture;

      if (!mounted) return;

      setState(() {
        _lastEditedDates[name] = createdDate;
        _notesFuture = Future.value([...currentNotes, name]);
      });

      var currentDashboardName = name;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NoteEditor(
            fileName: '$name.md',
            templateId: selectedTemplate.id,
            onRenamed: (newName) async {
              await _updateRenamedNote(currentDashboardName, newName);

              currentDashboardName = newName;
            },
            onSaved: (fileName, modified) {
              _updateEditedDate(fileName, modified);
            },
          ),
        ),
      );

      if (mounted) {
        await _refreshNotes();
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Failed to create note: $e')));
    }
  }

  // ------------------------------------------------------------
  // BUILD
  // ------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: const Text(
          'Noter',
          style: TextStyle(
            fontFamily: 'Satisfy',
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: 'Settings',
            onPressed: _openSettings,
          ),
        ],
      ),
      body: FutureBuilder<List<String>>(
        future: _notesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting &&
              !snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text('Something went wrong.'));
          }

          final notes = List<String>.from(snapshot.data ?? []);

          // Favorites first, then most recently edited.
          notes.sort((a, b) {
            final aFav = _favoriteNotes.contains(a);
            final bFav = _favoriteNotes.contains(b);

            if (aFav != bFav) {
              return aFav ? -1 : 1;
            }

            final aDate =
                _lastEditedDates[a] ?? DateTime.fromMillisecondsSinceEpoch(0);

            final bDate =
                _lastEditedDates[b] ?? DateTime.fromMillisecondsSinceEpoch(0);

            final dateComparison = bDate.compareTo(aDate);

            if (dateComparison != 0) {
              return dateComparison;
            }

            return a.compareTo(b);
          });

          final filteredNotes = notes.where((note) {
            return note.toLowerCase().contains(_searchQuery.toLowerCase());
          }).toList();

          if (notes.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.note_add_outlined, size: 72, color: Colors.grey),
                  SizedBox(height: 20),
                  Text(
                    'No notes yet',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Tap the + button to create your first note.',
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
                child: TextField(
                  decoration: InputDecoration(
                    hintText: 'Search notes...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchQuery = value;
                    });
                  },
                ),
              ),
              if (filteredNotes.isEmpty)
                const Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.search_off, size: 72, color: Colors.grey),
                        SizedBox(height: 20),
                        Text(
                          'No matching notes',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Try another search.',
                          style: TextStyle(color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(bottom: 90),
                    itemCount: filteredNotes.length,
                    itemBuilder: (context, index) {
                      final noteName = filteredNotes[index];

                      final isFavorite = _favoriteNotes.contains(noteName);

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        child: Card(
                          child: NoteTile(
                            noteName: noteName,
                            isFavorite: isFavorite,
                            onTap: () => _openNote(noteName),
                            onLongPress: () {
                              _showNoteOptions(noteName, isFavorite);
                            },
                            onMenuSelected: (value) {
                              switch (value) {
                                case 'rename':
                                  _renameNote(noteName);
                                  break;

                                case 'delete':
                                  _deleteNote(noteName);
                                  break;
                              }
                            },
                          ),
                        ),
                      );
                    },
                  ),
                ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNote,
        child: const Icon(Icons.add),
      ),
    );
  }
}
