import 'package:flutter/material.dart';
import 'data/api_client.dart';
import 'data/notes_repository.dart';
import 'pages/notes_page.dart';

void main() {
  runApp(const ApiNotesApp());
}

class ApiNotesApp extends StatelessWidget {
  const ApiNotesApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'API Notes Feed',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.blue,
          foregroundColor: Colors.white,
        ),
      ),
      home: const NotesPage(),
      debugShowCheckedModeBanner: false,
    );
  }
}
