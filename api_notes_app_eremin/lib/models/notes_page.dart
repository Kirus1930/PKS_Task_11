import 'package:flutter/material.dart';
import '../data/notes_repository.dart';
import '../data/api_client.dart';
import '../models/note.dart';
import '../models/note_details_page.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  late final NotesRepository repo;
  final List<Note> _items = [];
  int _page = 1;
  bool _canLoadMore = true;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    final client = ApiClient(baseUrl: 'https://jsonplaceholder.typicode.com');
    repo = NotesRepository(client);
    _refresh();
  }

  Future<void> _refresh() async {
    setState(() {
      _page = 1;
      _canLoadMore = true;
      _items.clear();
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (!_canLoadMore || _loading) return;
    setState(() => _loading = true);
    try {
      final batch = await repo.list(page: _page, limit: 20);
      setState(() {
        _items.addAll(batch);
        _canLoadMore = batch.isNotEmpty; // для jsonplaceholder ~100 постов
        if (_canLoadMore) _page++;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Ошибка загрузки')));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('API Notes Feed')),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          // Для варианта B покажите диалог создания и вызовите repo.create(...)
          // Для варианта A можно показать "демо-создание" и локально добавить в список.
        },
        child: const Icon(Icons.add),
      ),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _items.isEmpty && _loading
            ? const Center(child: CircularProgressIndicator())
            : ListView.separated(
                padding: const EdgeInsets.all(12),
                itemCount: _items.length + 1,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (context, i) {
                  if (i == _items.length) {
                    // футер дозагрузки
                    if (_canLoadMore) {
                      _loadMore();
                      return const Center(
                        child: Padding(
                          padding: EdgeInsets.all(16),
                          child: CircularProgressIndicator(),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }
                  final n = _items[i];
                  return Card(
                    child: ListTile(
                      title: Text(
                        n.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      subtitle: Text(
                        n.body,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => NoteDetailsPage(id: n.id, repo: repo),
                        ),
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () async {
                          // Вариант B: await repo.delete(n.id);
                          // В учебных целях можно удалить локально:
                          setState(() => _items.removeAt(i));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Удалено (демо)')),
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
