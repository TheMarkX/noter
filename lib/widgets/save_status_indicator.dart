import 'package:flutter/material.dart';

import '../models/save_status.dart';

class SaveStatusIndicator extends StatelessWidget {
  final SaveStatus status;

  const SaveStatusIndicator({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    late final IconData icon;
    late final String label;
    late final Color color;

    switch (status) {
      case SaveStatus.saved:
        icon = Icons.cloud_done_outlined;
        label = 'Saved';
        color = Colors.green;

      case SaveStatus.unsaved:
        icon = Icons.edit_outlined;
        label = 'Unsaved changes';
        color = Colors.orange;

      case SaveStatus.saving:
        icon = Icons.sync;
        label = 'Saving...';
        color = Colors.blue;

      case SaveStatus.error:
        icon = Icons.error_outline;
        label = 'Save failed';
        color = Colors.red;
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 12, color: color)),
      ],
    );
  }
}
