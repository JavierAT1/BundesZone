import 'package:flutter/material.dart';

import 'screens/bundeszone_shell.dart';

void main() {
  runApp(const BundesZoneApp());
}

class BundesZoneApp extends StatelessWidget {
  const BundesZoneApp({super.key});

  static const _red = Color(0xFFE30613);
  static const _background = Color(0xFF101820);
  static const _surface = Color(0xFF1B2732);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'BundesZone',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.dark,
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: _red,
          brightness: Brightness.dark,
          surface: _background,
        ),
        scaffoldBackgroundColor: _background,
        cardTheme: const CardThemeData(
          color: _surface,
          margin: EdgeInsets.zero,
          elevation: 0,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: _background,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _surface,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: Color(0xFF2A3946)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: _red),
          ),
        ),
      ),
      home: const BundesZoneShell(),
    );
  }
}
