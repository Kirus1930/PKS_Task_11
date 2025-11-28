# Практическое задание № 11.
## Выполнил: Еремин Кирилл Денисович, ЭФБО-10-23

### **Цели:**

#### - Понять базовые понятия HTTP/REST: методы, URL/эндпоинты, коды ответов, заголовки, тела запросов/ответов (JSON).

#### - Освоить основы интеграции Flutter-приложения с внешним API: http/dio, сериализация JSON, обработка ошибок и таймаутов.

#### - Научиться выстраивать слой данных с репозиторием и отделять его от UI (продолжаем архитектурную линию прошлых ПЗ).

#### - Реализовать список сущностей из публичного API + экран деталей + форму создания/редактирования (с демонстрацией запросов).

#### - Разобраться с пагинацией, фильтрацией, аутентификацией (Bearer), ретраями и UX при сетевых сбоях.

### **Ход работы:**

1. При выполнении работы был выбран вариант B (полный CRUD).
2. Была создана и настроена коллекция на mockpi

![](create_mockapi_1.png)

![](create_mockapi_2.png)

3. Создаем файл, отвечающий за подключение к API

```dart
// /lib/data/api_client.dart

import 'package:dio/dio.dart';

class ApiClient {
  final Dio dio;

  ApiClient._(this.dio);

  factory ApiClient({
    required String baseUrl,
    Duration? connectTimeout,
    Duration? receiveTimeout,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout ?? const Duration(seconds: 15),
        receiveTimeout: receiveTimeout ?? const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
        validateStatus: (status) {
          return status! < 500;
        },
      ),
    );

    // Перехватчики для логирования и обработки ошибок
    dio.interceptors.add(
      LogInterceptor(
        request: true,
        requestHeader: true,
        requestBody: true,
        responseHeader: true,
        responseBody: true,
        error: true,
        logPrint: (object) {
          print(object);
        },
      ),
    );

    // Перехватчик для повторных попыток
    dio.interceptors.add(
      InterceptorsWrapper(
        onError: (error, handler) async {
          if (_shouldRetry(error)) {
            try {
              // Экспоненциальная задержка: 1s, 2s, 4s
              final delay = Duration(
                seconds: 1 << (error.requestOptions.extra['retry_count'] ?? 0),
              );
              await Future.delayed(delay);

              // Увеличиваем счетчик попыток
              error.requestOptions.extra['retry_count'] =
                  (error.requestOptions.extra['retry_count'] ?? 0) + 1;

              // Повторяем запрос
              final response = await dio.fetch(error.requestOptions);
              return handler.resolve(response);
            } catch (retryError) {
              return handler.next(error);
            }
          }
          return handler.next(error);
        },
      ),
    );

    return ApiClient._(dio);
  }

  static bool _shouldRetry(DioException error) {
    return error.type == DioExceptionType.connectionTimeout ||
        error.type == DioExceptionType.receiveTimeout ||
        error.type == DioExceptionType.sendTimeout ||
        error.type == DioExceptionType.connectionError ||
        (error.response?.statusCode ?? 0) >= 500;
  }
...
```

4. Создаем файл для взаимодействия с mockapi (сохранение/изменение/удаление заметок в базе данных)

```dart
// /lib/data/notes_repository.dart

import 'package:dio/dio.dart';
import '../models/note.dart';
import 'api_client.dart';

class NotesRepository {
  final ApiClient _client;
  final String _basePath;

  NotesRepository(this._client, {String basePath = 'notes'})
      : _basePath = basePath;

  Future<List<Note>> list(
      {int page = 1, int limit = 20, String? search}) async {
    try {
      final queryParameters = <String, dynamic>{
        'page': page,
        'limit': limit,
      };

      if (search != null && search.isNotEmpty) {
        queryParameters['search'] = search;
      }

      final response = await _client.get(
        '/$_basePath',
        queryParameters: queryParameters,
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to load notes: ${response.statusCode}');
      }

      final data = response.data as List<dynamic>;
      return data
          .map((item) => Note.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to load notes: $e');
    }
  }

  // Получение одной заметки по ID
  Future<Note> get(String id) async {
    try {
      final response = await _client.get('/$_basePath/$id');

      if (response.statusCode != 200) {
        throw Exception('Failed to load note: ${response.statusCode}');
      }

      return Note.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('Note not found');
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to load note: $e');
    }
  }

  // Создание новой заметки
  Future<Note> create(String title, String body) async {
    try {
      final response = await _client.post(
        '/$_basePath',
        data: {'title': title.trim(), 'body': body.trim()},
      );

      if (response.statusCode != 201) {
        throw Exception('Failed to create note: ${response.statusCode}');
      }

      return Note.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to create note: $e');
    }
  }

  // Обновление заметки
  Future<Note> update(String id, String title, String body) async {
    try {
      final response = await _client.put(
        '/$_basePath/$id',
        data: {'title': title.trim(), 'body': body.trim()},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to update note: ${response.statusCode}');
      }

      return Note.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to update note: $e');
    }
  }

  // Удаление заметки
  Future<void> delete(String id) async {
    try {
      final response = await _client.delete('/$_basePath/$id');

      if (response.statusCode != 200) {
        throw Exception('Failed to delete note: ${response.statusCode}');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        throw Exception('Note not found');
      }
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to delete note: $e');
    }
  }
...
```

5. Создаем файл для оформления заметок

```dart
// /lib/pages/notes_page.dart

import 'dart:async';
import 'package:flutter/material.dart';
import '../data/api_client.dart';
import '../data/notes_repository.dart';
import '../models/note.dart';
import 'note_details_page.dart';

class NotesPage extends StatefulWidget {
  const NotesPage({super.key});

  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  late final NotesRepository _repo;
  final List<Note> _items = [];
  final TextEditingController _searchController = TextEditingController();

  int _page = 1;
  bool _canLoadMore = true;
  bool _loading = false;
  bool _initialLoading = true;
  String _errorMessage = '';
  String _searchQuery = '';
  Timer? _searchDebounce;

  @override
  void initState() {
    super.initState();
    _initializeRepository();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _initializeRepository() {
    final client = ApiClient(
      baseUrl: 'https://692940ca9d311cddf348b9a8.mockapi.io',
    );
    _repo = NotesRepository(client);
  }

  Future<void> _loadInitialData() async {
    try {
      setState(() {
        _initialLoading = true;
        _errorMessage = '';
      });
      await _refresh();
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка загрузки: $e';
      });
    } finally {
      setState(() {
        _initialLoading = false;
      });
    }
  }

  Future<void> _refresh() async {
    if (_loading) return;

    setState(() {
      _page = 1;
      _canLoadMore = true;
      _items.clear();
      _errorMessage = '';
    });
    await _loadMore();
  }

  Future<void> _loadMore() async {
    if (!_canLoadMore || _loading) return;

    setState(() => _loading = true);

    try {
      final batch = await _repo.list(
        page: _page,
        limit: 10,
        search: _searchQuery.isNotEmpty ? _searchQuery : null,
      );

      setState(() {
        _items.addAll(batch);
        _canLoadMore = batch.length ==
            10; // Если пришло меньше 10, значит это последняя страница
        if (_canLoadMore) _page++;
        _errorMessage = '';
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Ошибка загрузки: $e';
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Ошибка загрузки: $e'),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _onSearchChanged(String query) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 300), () {
      if (_searchQuery != query) {
        setState(() {
          _searchQuery = query;
        });
        _refresh();
      }
    });
  }

  void _showCreateDialog() {
    final titleController = TextEditingController();
    final bodyController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Создать новую заметку'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Заголовок',
                  border: OutlineInputBorder(),
                  hintText: 'Введите заголовок заметки',
                ),
                maxLines: 1,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: bodyController,
                decoration: const InputDecoration(
                  labelText: 'Текст заметки',
                  border: OutlineInputBorder(),
                  hintText: 'Введите текст заметки',
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleController.text.trim();
              final body = bodyController.text.trim();

              if (title.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Введите заголовок')),
                );
                return;
              }

              if (body.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Введите текст заметки')),
                );
                return;
              }

              Navigator.pop(context);

              try {
                final newNote = await _repo.create(title, body);
                setState(() {
                  _items.insert(0, newNote);
                });

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Заметка успешно создана!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ошибка создания: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Создать'),
          ),
        ],
      ),
    );
  }

  void _showEditDialog(Note note) {
    final titleController = TextEditingController(text: note.title);
    final bodyController = TextEditingController(text: note.body);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать заметку'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Заголовок',
                  border: OutlineInputBorder(),
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: bodyController,
                decoration: const InputDecoration(
                  labelText: 'Текст заметки',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleController.text.trim();
              final body = bodyController.text.trim();

              if (title.isEmpty || body.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Заполните все поля')),
                );
                return;
              }

              Navigator.pop(context);

              try {
                final updatedNote = await _repo.update(note.id, title, body);
                setState(() {
                  final index = _items.indexWhere((item) => item.id == note.id);
                  if (index != -1) {
                    _items[index] = updatedNote;
                  }
                });

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Заметка успешно обновлена!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ошибка обновления: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  Future<void> _deleteNote(Note note, int index) async {
    final originalIndex = index;
    final originalNote = note;

    // Локальное удаление с возможностью отмены
    setState(() {
      _items.removeAt(index);
    });

    bool undoPressed = false;

    final snackBar = ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Заметка удалена'),
        duration: const Duration(seconds: 5),
        action: SnackBarAction(
          label: 'Отменить',
          onPressed: () {
            undoPressed = true;
            setState(() {
              _items.insert(originalIndex, originalNote);
            });
          },
        ),
      ),
    );

    try {
      await _repo.delete(note.id);
      await snackBar.closed;

      if (!undoPressed && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Заметка удалена'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Если удаление на сервере не удалось, показываем ошибку
      if (!undoPressed) {
        setState(() {
          _items.insert(originalIndex, originalNote);
        });

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Ошибка удаления: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildNoteCard(Note note, int index) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: CircleAvatar(
          backgroundColor: Colors.blue.shade100,
          child: Text(
            note.id.length > 2 ? note.id.substring(0, 2) : note.id,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
        ),
        title: Text(
          note.title,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 4),
            Text(
              note.body,
              style: const TextStyle(fontSize: 14),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => NoteDetailsPage(id: note.id, repo: _repo),
          ),
        ),
        trailing: PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (value) {
            if (value == 'edit') {
              _showEditDialog(note);
            } else if (value == 'delete') {
              _confirmDelete(note, index);
            }
          },
          itemBuilder: (context) => [
            const PopupMenuItem(
              value: 'edit',
              child: Row(
                children: [
                  Icon(Icons.edit, size: 20),
                  SizedBox(width: 8),
                  Text('Редактировать'),
                ],
              ),
            ),
            const PopupMenuItem(
              value: 'delete',
              child: Row(
                children: [
                  Icon(Icons.delete, size: 20, color: Colors.red),
                  SizedBox(width: 8),
                  Text('Удалить', style: TextStyle(color: Colors.red)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          const Text(
            'Ошибка загрузки',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _loadInitialData,
            child: const Text('Попробовать снова'),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Поиск заметок...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear),
                  onPressed: () {
                    _searchController.clear();
                    _onSearchChanged('');
                  },
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        onChanged: _onSearchChanged,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('API Notes Feed'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _refresh,
            tooltip: 'Обновить',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateDialog,
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          _buildSearchField(),
          Expanded(
            child: _initialLoading
                ? _buildLoadingIndicator()
                : _errorMessage.isNotEmpty && _items.isEmpty
                    ? _buildErrorWidget()
                    : RefreshIndicator(
                        onRefresh: _refresh,
                        child: _items.isEmpty
                            ? _buildEmptyState()
                            : ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                itemCount:
                                    _items.length + (_canLoadMore ? 1 : 0),
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 8),
                                itemBuilder: (context, index) {
                                  if (index == _items.length) {
                                    if (_canLoadMore) {
                                      _loadMore();
                                      return _buildLoadingIndicator();
                                    }
                                    return const SizedBox.shrink();
                                  }
                                  return _buildNoteCard(_items[index], index);
                                },
                              ),
                      ),
          ),
        ],
      ),
    );
  }
}
...
```

6. Создаем файл детализации заметок (отдельное окно работы с заметками, уведомления об ошибках)

```dart
// lib/pages/note_details_page.dart

import 'package:flutter/material.dart';
import '../data/notes_repository.dart';
import '../models/note.dart';

class NoteDetailsPage extends StatefulWidget {
  final String id;
  final NotesRepository repo;

  const NoteDetailsPage({super.key, required this.id, required this.repo});

  @override
  State<NoteDetailsPage> createState() => _NoteDetailsPageState();
}

class _NoteDetailsPageState extends State<NoteDetailsPage> {
  late Future<Note> _noteFuture;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _noteFuture = _loadNote();
  }

  Future<Note> _loadNote() async {
    try {
      return await widget.repo.get(widget.id);
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
      });
      rethrow;
    }
  }

  void _refreshNote() {
    setState(() {
      _noteFuture = _loadNote();
      _errorMessage = '';
    });
  }

  void _showEditDialog(Note note) {
    final titleController = TextEditingController(text: note.title);
    final bodyController = TextEditingController(text: note.body);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Редактировать заметку'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(
                  labelText: 'Заголовок',
                  border: OutlineInputBorder(),
                ),
                maxLines: 1,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: bodyController,
                decoration: const InputDecoration(
                  labelText: 'Текст заметки',
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                maxLines: 8,
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              final title = titleController.text.trim();
              final body = bodyController.text.trim();

              if (title.isEmpty || body.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Заполните все поля')),
                );
                return;
              }

              Navigator.pop(context);

              try {
                await widget.repo.update(note.id, title, body);
                _refreshNote();

                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Заметка успешно обновлена!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ошибка обновления: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            child: const Text('Сохранить'),
          ),
        ],
      ),
    );
  }

  void _confirmDelete(Note note) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Удалить заметку?'),
        content: Text(
          'Вы уверены, что хотите удалить заметку "${note.title}"?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);

              try {
                await widget.repo.delete(note.id);
                if (mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Заметка удалена'),
                      backgroundColor: Colors.green,
                    ),
                  );
                }
              } catch (e) {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Ошибка удаления: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Удалить', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  Widget _buildNoteContent(Note note) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Заголовок
          Text(
            note.title,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),

          // ID заметки
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'ID: ${note.id}',
              style: const TextStyle(
                fontSize: 12,
                color: Colors.grey,
                fontFamily: 'monospace',
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Текст заметки
          Text(note.body, style: const TextStyle(fontSize: 16, height: 1.5)),
          const SizedBox(height: 32),

          // Информация о создании
          const Divider(),
          const Text(
            'Примечание:',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey,
              fontStyle: FontStyle.italic,
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Эта заметка загружена из удаленного API и поддерживает полный CRUD функционал.',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorWidget() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.error_outline, size: 64, color: Colors.red),
          const SizedBox(height: 16),
          const Text(
            'Ошибка загрузки',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32),
            child: Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: _refreshNote,
            child: const Text('Попробовать снова'),
          ),
        ],
      ),
    );
  }
...
```

### **Скриншоты:**

**1) Начальный экран**

![](start.png)

**2) Создание заметки**

![](create_1.png)

![](create_2.png)

![](create_3.png)

![](create_4.png)

**2) Редактирование заметки**

![](update_1.png)

![](update_2.png)

![](update_3.png)

![](update_4.png)

**3) Удаление заметки**

![](delete_1.png)

![](delete_2.png)

![](delete_3.png)

![](delete_4.png)

### **Выводы:**

**-- Освоены базовые понятия HTTP/REST**

**-- Реализована интеграция Flutter-приложения с внешним API**

**-- Построен архитектурный слой данных**

**-- Освоены пагинация, обработка ошибок и улучшение UX**

### **Трудности и их решения:**

**Проблема с формированием URL** - неправильная конкатенация baseUrl и пути, решена корректной настройкой ApiClient

**Ошибки типизации** - различия в типах ID (int vs String), решено унификацией на String

**Отсутствие импортов** - отсутствующий import 'dart:async' для Timer, исправлено добавлением

**Обработка сетевых ошибок** - реализована система ретраев с экспоненциальной задержкой