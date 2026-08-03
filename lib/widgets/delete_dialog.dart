import 'package:flutter/material.dart';

Future<bool> showDeleteDialog(
  BuildContext context,
  String fileName,
) async {
  return await showDialog<bool>(
        context: context,
        builder: (_) {
          return AlertDialog(
            title: const Text("Delete Note"),
            content: Text(
              'Delete "$fileName"?\nThis action cannot be undone.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text("Cancel"),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text("Delete"),
              ),
            ],
          );
        },
      ) ??
      false;
}