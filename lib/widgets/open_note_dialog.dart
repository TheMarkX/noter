import 'package:flutter/material.dart';

enum NoteAction {
  read,
  edit,
}

Future<NoteAction?> showOpenNoteDialog(
  BuildContext context,
  String noteName,
) {
  return showDialog<NoteAction>(
    context: context,
    builder: (_) {
      return AlertDialog(
        title: Text(noteName),
        content: const Text(
          "What would you like to do?",
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(
                context,
                NoteAction.read,
              );
            },
            child: const Text("Read"),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(
                context,
                NoteAction.edit,
              );
            },
            child: const Text("Edit"),
          ),
        ],
      );
    },
  );
}