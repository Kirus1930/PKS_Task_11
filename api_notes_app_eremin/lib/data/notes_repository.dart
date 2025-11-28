import 'package:dio/dio.dart';
import '../models/note.dart';
import 'api_client.dart';

class NotesRepository {
  final ApiClient _client;

  NotesRepository(this._client);

  Future<List<Note>> list({int page = 1, int limit = 20}) async {
    try {
      final resp = await _client.dio.get(
        '/notes',
        queryParameters: {'page': page, 'limit': limit},
      );

      final data = resp.data as List<dynamic>;
      return data.map((e) => Note.fromJson(e as Map<String, dynamic>)).toList();
    } catch (e) {
      throw Exception('Failed to load notes: $e');
    }
  }

  Future<Note> get(String id) async {
    try {
      final resp = await _client.dio.get('/notes/$id');
      return Note.fromJson(resp.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to load note: $e');
    }
  }

  Future<Note> create(String title, String body) async {
    try {
      final resp = await _client.dio.post(
        '/notes',
        data: {'title': title, 'body': body},
      );
      return Note.fromJson(resp.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to create note: $e');
    }
  }

  Future<Note> update(String id, String title, String body) async {
    try {
      final resp = await _client.dio.put(
        '/notes/$id',
        data: {'title': title, 'body': body},
      );
      return Note.fromJson(resp.data as Map<String, dynamic>);
    } catch (e) {
      throw Exception('Failed to update note: $e');
    }
  }

  Future<void> delete(String id) async {
    try {
      await _client.dio.delete('/notes/$id');
    } catch (e) {
      throw Exception('Failed to delete note: $e');
    }
  }
}
