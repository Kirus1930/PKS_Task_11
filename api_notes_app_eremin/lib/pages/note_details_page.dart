import 'package:flutter/material.dart';
import '../data/api_client.dart';
import '../data/notes_repository.dart';
import '../models/note.dart';

class NoteDetailsPage extends StatelessWidget {
  final String id;  // Теперь String вместо int
  final NotesRepository repo;

  const NoteDetailsPage({super.key, required this.id, required this.repo});

class NoteDetailsPage extends StatefulWidget {
  final String id;

  const NoteDetailsPage({super.key, required this.id});

  @override
  State<NoteDetailsPage> createState() => _NoteDetailsPageState();
}

class _NoteDetailsPageState extends State<NoteDetailsPage> {
  final NotesRepository _repository = NotesRepository(ApiClient());
  late Future<Note> _futureNote;

  @override
  void initState() {
    super.initState();
    _futureNote = _repository.get(widget.id);
  }

  Future<void> _refreshNote() async {
    setState(() {
      _futureNote = _repository.get(widget.id);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Детали записи'),
        actions: [
          IconButton(onPressed: _refreshNote, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: FutureBuilder<Note>(
        future: _futureNote,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          } else if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Ошибка: ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _refreshNote,
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            );
          } else if (!snapshot.hasData) {
            return const Center(child: Text('Запись не найдена'));
          }

          final note = snapshot.data!;
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  note.title,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 16),
                Text(note.body, style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                if (note.createdAt != null) ...[
                  const Divider(),
                  Text(
                    'Создано: ${_formatDate(note.createdAt!)}',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: Colors.grey),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}.${date.month}.${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
  }
}
