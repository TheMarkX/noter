import 'package:flutter/material.dart';

import '../services/subject_icons.dart';

class NoteTile extends StatelessWidget {
  final String noteName;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final void Function(String)? onMenuSelected;
  final bool isFavorite;

  const NoteTile({
    super.key,
    required this.noteName,
    required this.isFavorite,
    this.onTap,
    this.onLongPress,
    this.onMenuSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),

          leading: Text(
            isFavorite ? "⭐" : SubjectEmoji.get(noteName),
            style: const TextStyle(fontSize: 30),
          ),

          title: Text(
            noteName,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600),
          ),

          trailing: PopupMenuButton<String>(
            tooltip: "More",
            onSelected: onMenuSelected,
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: "rename",
                child: Row(
                  children: [
                    Icon(Icons.edit_outlined),
                    SizedBox(width: 12),
                    Text("Rename"),
                  ],
                ),
              ),
              PopupMenuItem(
                value: "delete",
                child: Row(
                  children: [
                    Icon(Icons.delete_outline),
                    SizedBox(width: 12),
                    Text("Delete"),
                  ],
                ),
              ),
            ],
          ),

          onTap: onTap,
          onLongPress: onLongPress,
        ),
      ),
    );
  }
}
