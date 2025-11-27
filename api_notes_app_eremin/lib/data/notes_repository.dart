import 'package:dio/dio.dart';
import '../models/note.dart';
import 'api_client.dart';

class NotesRepository {
  final ApiClient _client;

  NotesRepository(this._client);

  Future<List<Note>> list({int page = 1, int limit = 20}) async {
    try {
      final response = await _client.dio.get(
        '/notes',
        queryParameters: {'page': page, 'limit': limit},
      );
      final data = response.data as List<dynamic>;
      return data
          .map((json) => Note.fromJson(json as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      // Преобразование ошибки Dio в исключение
      throw Exception('Ошибка загрузки списка: ${e.message}');
    }
  }

  Future<Note> get(String id) async {
    try {
      final response = await _client.dio.get('/notes/$id');
      return Note.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception('Ошибка загрузки записи: ${e.message}');
    }
  }

  Future<Note> create(Note note) async {
    try {
      final response = await _client.dio.post('/notes', data: note.toJson());
      return Note.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception('Ошибка создания записи: ${e.message}');
    }
  }

  Future<Note> update(Note note) async {
    try {
      final response = await _client.dio.put(
        '/notes/${note.id}',
        data: note.toJsonForUpdate(), // Только поля для обновления
      );
      return Note.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw Exception('Ошибка обновления записи: ${e.message}');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _client.dio.delete('/notes/$id');
    } on DioException catch (e) {
      throw Exception('Ошибка удаления записи: ${e.message}');
    }
  }
}
