import 'package:dio/dio.dart';
import '../models/note.dart';
import 'api_client.dart';

class NotesRepository {
  final ApiClient _client;
  final String _basePath;

  NotesRepository(this._client, {String basePath = 'notes'})
    : _basePath = basePath;

  // Получение списка заметок с пагинацией
  Future<List<Note>> list({
    int page = 1,
    int limit = 20,
    String? search,
  }) async {
    try {
      final queryParameters = <String, dynamic>{'page': page, 'limit': limit};

      // Добавляем поиск, если указан
      if (search != null && search.isNotEmpty) {
        queryParameters['title'] = search; // mockapi.io фильтрует по полю title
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

  // Поиск заметок (альтернативная реализация)
  Future<List<Note>> search(String query) async {
    try {
      final response = await _client.get(
        '/$_basePath',
        queryParameters: {'search': query},
      );

      if (response.statusCode != 200) {
        throw Exception('Failed to search notes: ${response.statusCode}');
      }

      final data = response.data as List<dynamic>;
      return data
          .map((item) => Note.fromJson(item as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw Exception('Network error: ${e.message}');
    } catch (e) {
      throw Exception('Failed to search notes: $e');
    }
  }
}
