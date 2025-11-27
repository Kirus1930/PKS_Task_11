import 'package:flutter/material.dart';
import '../data/api_client.dart';
import '../data/notes_repository.dart';
import '../models/note.dart';
import 'note_details_page.dart';
import 'note_edit_page.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  final NotesRepository _repository = NotesRepository(ApiClient());
  final List<Note> _notes = [];
  int _currentPage = 1;
  bool _isLoading = false;
  bool _canLoadMore = true;
  bool _isInitialLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadNotes(reset: true);
  }

  Future<void> _loadNotes({bool reset = false}) async {
    if (_isLoading) return;

    if (reset) {
      _currentPage = 1;
      _canLoadMore = true;
      _errorMessage = null;
    }

    if (!_canLoadMore) return;

    setState(() {
      _isLoading = true;
      if (reset) {
        _isInitialLoading = true;
        _notes.clear();
      }
    });

    try {
      final newNotes = await _repository.list(page: _currentPage, limit: 10);
      setState(() {
        if (reset) {
          _notes.clear();
        }
        _notes.addAll(newNotes);
        _canLoadMore =
            newNotes.length ==
            10; // Если пришло меньше 10, значит страницы кончились
        _currentPage++;
        _errorMessage = null;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
      _showErrorSnackBar(_errorMessage!);
    } finally {
      setState(() {
        _isLoading = false;
        _isInitialLoading = false;
      });
    }
  }

  void _showErrorSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red),
    );
  }

  void _showSuccessSnackBar(String message, {VoidCallback? onUndo}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        action: onUndo != null
            ? SnackBarAction(label: 'Отмена', onPressed: onUndo)
            : null,
      ),
    );
  }

  Future<void> _handleDeleteNote(int index) async {
    final noteToDelete = _notes[index];
    setState(() {
      _notes.removeAt(index);
    });

    // Snackbar с отменой
    _showSuccessSnackBar(
      'Запись удалена',
      onUndo: () {
        setState(() {
          _notes.insert(index, noteToDelete);
        });
      },
    );

    try {
      await _repository.delete(noteToDelete.id);
    } catch (e) {
      setState(() {
        _notes.insert(index, noteToDelete);
      });
      _showErrorSnackBar('Не удалось удалить запись: $e');
    }
  }

  Future<void> _handleCreateNote(Note newNote) async {
    try {
      final createdNote = await _repository.create(newNote);
      setState(() {
        _notes.insert(0, createdNote);
      });
      _showSuccessSnackBar('Запись создана');
    } catch (e) {
      _showErrorSnackBar('Не удалось создать запись: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('API Notes Feed'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push<Note>(
            context,
            MaterialPageRoute(builder: (context) => const NoteEditPage()),
          );
          if (result != null) {
            _handleCreateNote(result);
          }
        },
        child: const Icon(Icons.add),
      ),
      body: _isInitialLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null && _notes.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Ошибка: $_errorMessage'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () => _loadNotes(reset: true),
                    child: const Text('Повторить'),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: () => _loadNotes(reset: true),
              child: ListView.builder(
                itemCount: _notes.length + (_canLoadMore ? 1 : 0),
                itemBuilder: (context, index) {
                  if (index == _notes.length) {
                    // Достигли конца списка, показываем индикатор загрузки
                    if (_canLoadMore) {
                      _loadNotes(); // Загружаем следующую страницу
                      return const Padding(
                        padding: EdgeInsets.all(16.0),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    } else {
                      return const SizedBox.shrink();
                    }
                  }

                  final note = _notes[index];
                  return Dismissible(
                    key: ValueKey(note.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Colors.red,
                      alignment: Alignment.centerRight,
                      padding: const EdgeInsets.only(right: 20),
                      child: const Icon(Icons.delete, color: Colors.white),
                    ),
                    onDismissed: (direction) => _handleDeleteNote(index),
                    confirmDismiss: (direction) async {
                      return true;
                    },
                    child: Card(
                      margin: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      child: ListTile(
                        title: Text(
                          note.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Text(
                          note.body,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  NoteDetailsPage(id: note.id),
                            ),
                          );
                        },
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}
