import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/todo.dart';

class ApiService {
  ApiService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl = 'https://jsonplaceholder.typicode.com';

  Future<List<Todo>> fetchTodos() async {
    final response = await _client.get(Uri.parse('$baseUrl/todos'));

    if (response.statusCode == 200) {
      final List<dynamic> data = jsonDecode(response.body);
      return data.map((json) => Todo.fromJson(json)).toList();
    }

    throw Exception('Failed to load todos: ${response.statusCode}');
  }

  Future<Todo> createTodo({
    required String title,
    required bool completed,
  }) async {
    final response = await _client.post(
      Uri.parse('$baseUrl/todos'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'userId': 1, 'title': title, 'completed': completed}),
    );

    if (response.statusCode == 201) {
      return Todo.fromJson(jsonDecode(response.body));
    }

    throw Exception('Failed to create todo: ${response.statusCode}');
  }

  Future<Todo> updateTodo({
    required int id,
    required String title,
    required bool completed,
  }) async {
    final response = await _client.put(
      Uri.parse('$baseUrl/todos/$id'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({
        'id': id,
        'userId': 1,
        'title': title,
        'completed': completed,
      }),
    );

    if (response.statusCode == 200) {
      return Todo.fromJson(jsonDecode(response.body));
    }

    throw Exception(
      'Failed to update todo. Status code: ${response.statusCode}. '
      'Response body: ${response.body}',
    );
  }

  Future<Todo> patchTodoStatus({
    required int id,
    required bool completed,
  }) async {
    final response = await _client.patch(
      Uri.parse('$baseUrl/todos/$id'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
      body: jsonEncode({'completed': completed}),
    );

    if (response.statusCode == 200) {
      return Todo.fromJson(jsonDecode(response.body));
    }

    throw Exception('Failed to update todo status: ${response.statusCode}');
  }

  Future<void> deleteTodo({required int id}) async {
    final response = await _client.delete(
      Uri.parse('$baseUrl/todos/$id'),
      headers: {'Content-Type': 'application/json; charset=UTF-8'},
    );

    if (response.statusCode == 200 || response.statusCode == 204) {
      return;
    }

    throw Exception('Failed to delete todo: ${response.statusCode}');
  }
}
