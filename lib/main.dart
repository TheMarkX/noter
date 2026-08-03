import 'package:flutter/material.dart';
import 'screens/dashboard.dart';

void main() {
  runApp(const NoterApp());
}

class NoterApp extends StatelessWidget {
  const NoterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Noter",
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,

        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),

        scaffoldBackgroundColor: const Color(0xFF121212),

        appBarTheme: const AppBarTheme(centerTitle: true, elevation: 0),

        floatingActionButtonTheme: const FloatingActionButtonThemeData(
          shape: CircleBorder(),
        ),
      ),
      home: const Dashboard(),
    );
  }
}
