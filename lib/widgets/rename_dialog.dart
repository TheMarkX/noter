import 'package:flutter/material.dart';

Future<String?> showRenameDialog(
  BuildContext context,
  String currentName,
) async {
  final controller = TextEditingController.fromValue(
    TextEditingValue(
      text: currentName,
      selection: TextSelection(baseOffset: 0, extentOffset: currentName.length),
    ),
  );

  return showDialog<String>(
    context: context,
    builder: (_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        controller.selection = TextSelection(
          baseOffset: 0,
          extentOffset: controller.text.length,
        );
      });
      return AlertDialog(
        title: const Text("Rename"),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: "Name"),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context, controller.text.trim());
            },
            child: const Text("Rename"),
          ),
        ],
      );
    },
  );
}
