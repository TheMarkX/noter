import 'package:flutter/material.dart';
import '../services/favourites_service.dart';
import '../services/file_service.dart';
import '../widgets/delete_dialog.dart';
import '../widgets/note_tile.dart';
import '../widgets/open_note_dialog.dart';
import '../widgets/rename_dialog.dart';
import 'notes_viewer.dart';
import 'rough_editor.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({super.key});

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final FileService _fileService = FileService();
  final FavoritesService _favorites = FavoritesService();

  late Future<List<String>> _notesFuture;

  List<String> _favoriteNotes = [];

  String _searchQuery = "";

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    _favoriteNotes = await _favorites.getFavorites();
    _notesFuture = _fileService.getNotes();

    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _refreshNotes() async {
    await _loadNotes();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: true,
        title: Text(
          "Noter",
          style: const TextStyle(
            fontFamily: "Satisfy",
            fontSize: 34,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),

      body: FutureBuilder<List<String>>(
        future: _notesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text("Something went wrong."));
          }

          final notes = snapshot.data ?? [];

          notes.sort((a, b) {
            final aFav = _favoriteNotes.contains(a);
            final bFav = _favoriteNotes.contains(b);

            if (aFav == bFav) {
              return a.compareTo(b);
            }

            return aFav ? -1 : 1;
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
                    "No notes yet",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Tap the + button to create your first note.",
                    style: TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          if (filteredNotes.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.search_off, size: 72, color: Colors.grey),
                  SizedBox(height: 20),
                  Text(
                    "No matching notes",
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Try another search.",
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
                    hintText: "Search notes...",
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
                          onTap: () async {
                            final action = await showOpenNoteDialog(
                              context,
                              noteName,
                            );

                            if (!mounted || action == null) return;

                            switch (action) {
                              case NoteAction.read:
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => NotesViewer(
                                      fileName: "$noteName.notes.md",
                                    ),
                                  ),
                                );
                                break;

                              case NoteAction.edit:
                                await Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => RoughEditor(
                                      fileName: "$noteName.rough.md",
                                    ),
                                  ),
                                );

                                await _refreshNotes();
                                break;
                            }
                          },

                          onLongPress: () {
                            showModalBottomSheet(
                              context: context,
                              builder: (_) => SafeArea(
                                child: Wrap(
                                  children: [
                                    ListTile(
                                      leading: Icon(
                                        isFavorite
                                            ? Icons.star
                                            : Icons.star_border,
                                      ),
                                      title: Text(
                                        isFavorite
                                            ? "Remove from Favorites"
                                            : "Add to Favorites",
                                      ),
                                      onTap: () async {
                                        Navigator.pop(context);

                                        await _favorites.toggle(noteName);

                                        await _refreshNotes();

                                        if (!mounted) return;

                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isFavorite
                                                  ? "Removed from favorites"
                                                  : "Added to favorites",
                                            ),
                                          ),
                                        );
                                      },
                                    ),

                                    ListTile(
                                      leading: const Icon(Icons.edit_outlined),
                                      title: const Text("Rename"),
                                      onTap: () async {
                                        Navigator.pop(context);

                                        final newName = await showRenameDialog(
                                          context,
                                          noteName,
                                        );

                                        if (newName == null ||
                                            newName.trim().isEmpty ||
                                            newName.trim() == noteName) {
                                          return;
                                        }

                                        await _fileService.rename(
                                          noteName,
                                          newName.trim(),
                                        );

                                        await _favorites.rename(
                                          noteName,
                                          newName.trim(),
                                        );

                                        await _refreshNotes();

                                        if (!mounted) return;

                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text("Renamed"),
                                          ),
                                        );
                                      },
                                    ),

                                    ListTile(
                                      leading: const Icon(Icons.delete_outline),
                                      title: const Text("Delete"),
                                      onTap: () async {
                                        Navigator.pop(context);

                                        final confirmed =
                                            await showDeleteDialog(
                                              context,
                                              noteName,
                                            );

                                        if (!confirmed) return;

                                        await _fileService.delete(noteName);

                                        await _favorites.delete(noteName);

                                        await _refreshNotes();

                                        if (!mounted) return;

                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          const SnackBar(
                                            content: Text("Deleted"),
                                          ),
                                        );
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },

                          onMenuSelected: (value) async {
                            switch (value) {
                              case "rename":
                                final newName = await showRenameDialog(
                                  context,
                                  noteName,
                                );

                                if (newName == null ||
                                    newName.trim().isEmpty ||
                                    newName.trim() == noteName) {
                                  return;
                                }

                                await _fileService.rename(
                                  noteName,
                                  newName.trim(),
                                );

                                await _favorites.rename(
                                  noteName,
                                  newName.trim(),
                                );

                                await _refreshNotes();

                                if (!mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Renamed")),
                                );

                                break;

                              case "delete":
                                final confirmed = await showDeleteDialog(
                                  context,
                                  noteName,
                                );

                                if (!confirmed) return;

                                await _fileService.delete(noteName);

                                await _favorites.delete(noteName);

                                await _refreshNotes();

                                if (!mounted) return;

                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(content: Text("Deleted")),
                                );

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
        onPressed: () async {
          final name = await _fileService.createNewNote();

          if (!mounted) return;

          await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => RoughEditor(fileName: "$name.rough.md"),
            ),
          );

          await _refreshNotes();

          if (!mounted) return;

          ScaffoldMessenger.of(
            context,
          ).showSnackBar(const SnackBar(content: Text("Created")));
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
