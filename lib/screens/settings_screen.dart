import 'package:flutter/material.dart';

import '../services/settings_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = SettingsService.instance;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 24, 16, 8),
            child: Text(
              'EDITOR',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
                letterSpacing: 1.2,
              ),
            ),
          ),

          AnimatedBuilder(
            animation: settings,
            builder: (context, child) {
              return SwitchListTile(
                secondary: const Icon(Icons.save_outlined),
                title: const Text('Autosave'),
                subtitle: Text(
                  settings.isAutosaveEnabled
                      ? 'Automatically save your changes.'
                      : 'Changes will not be saved automatically.',
                ),
                value: settings.isAutosaveEnabled,
                onChanged: (value) {
                  settings.setAutosaveEnabled(value);
                },
              );
            },
          ),
        ],
      ),
    );
  }
}
