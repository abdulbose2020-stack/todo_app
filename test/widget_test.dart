import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:todo_app/main.dart';
import 'package:todo_app/models/todo.dart';
import 'package:todo_app/services/api_service.dart';

class FakeApiService extends ApiService {
  FakeApiService({List<Todo> initialTodos = const []})
    : todos = List.of(initialTodos);

  final List<Todo> todos;
  int _nextId = 100;
  int? lastDeletedId;
  int? lastPatchedId;

  @override
  Future<List<Todo>> fetchTodos() async => List.of(todos);

  @override
  Future<Todo> createTodo({
    required String title,
    required bool completed,
  }) async {
    final todo = Todo(
      userId: 1,
      id: _nextId++,
      title: title,
      completed: completed,
    );
    todos.add(todo);
    return todo;
  }

  @override
  Future<Todo> updateTodo({
    required int id,
    required String title,
    required bool completed,
  }) async {
    return Todo(userId: 1, id: id, title: title, completed: completed);
  }

  @override
  Future<Todo> patchTodoStatus({
    required int id,
    required bool completed,
  }) async {
    lastPatchedId = id;
    return Todo(userId: 1, id: id, title: 'Task $id', completed: completed);
  }

  @override
  Future<void> deleteTodo({required int id}) async {
    lastDeletedId = id;
  }
}

Todo sampleTodo({int id = 1, String title = 'Existing task'}) {
  return Todo(userId: 1, id: id, title: title, completed: false);
}

void main() {
  group('ApiService', () {
    const baseUrl = 'https://jsonplaceholder.typicode.com';

    test('fetches and parses todos', () async {
      final client = MockClient((request) async {
        expect(request.method, 'GET');
        expect(request.url, Uri.parse('$baseUrl/todos'));
        return http.Response(
          jsonEncode([
            {'userId': 1, 'id': 1, 'title': 'First', 'completed': false},
          ]),
          200,
        );
      });
      final service = ApiService(client: client);
      addTearDown(client.close);

      final todos = await service.fetchTodos();

      expect(todos, hasLength(1));
      expect(todos.single.title, 'First');
    });

    test('sends the expected create request', () async {
      final client = MockClient((request) async {
        expect(request.method, 'POST');
        expect(jsonDecode(request.body), {
          'userId': 1,
          'title': 'New task',
          'completed': false,
        });
        return http.Response(
          jsonEncode({
            'userId': 1,
            'id': 20,
            'title': 'New task',
            'completed': false,
          }),
          201,
        );
      });
      final service = ApiService(client: client);
      addTearDown(client.close);

      final todo = await service.createTodo(
        title: 'New task',
        completed: false,
      );

      expect(todo.id, 20);
      expect(todo.title, 'New task');
    });

    test('sends PATCH status updates and parses the response', () async {
      final client = MockClient((request) async {
        expect(request.method, 'PATCH');
        expect(request.url, Uri.parse('$baseUrl/todos/5'));
        expect(jsonDecode(request.body), {'completed': true});
        return http.Response(
          jsonEncode({
            'userId': 1,
            'id': 5,
            'title': 'Existing task',
            'completed': true,
          }),
          200,
        );
      });
      final service = ApiService(client: client);
      addTearDown(client.close);

      final todo = await service.patchTodoStatus(id: 5, completed: true);

      expect(todo.completed, isTrue);
    });

    test('rejects unsuccessful responses', () async {
      final client = MockClient((request) async => http.Response('Failure', 500));
      final service = ApiService(client: client);
      addTearDown(client.close);

      await expectLater(service.fetchTodos(), throwsA(isA<Exception>()));
      await expectLater(
        service.deleteTodo(id: 1),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('Todo screen', () {
    Future<void> pumpApp(
      WidgetTester tester, {
      required FakeApiService apiService,
    }) async {
      await tester.view.setPhysicalSize(const Size(900, 1200));
      await tester.view.setDevicePixelRatio(1);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MyApp(apiService: apiService));
      await tester.pumpAndSettle();
    }

    testWidgets('shows an empty state when there are no todos', (tester) async {
      await pumpApp(tester, apiService: FakeApiService());

      expect(find.text('My Todos'), findsOneWidget);
      expect(find.text('No todos found.'), findsOneWidget);
    });

    testWidgets('adds and displays a todo when the initial list is empty', (
      tester,
    ) async {
      await pumpApp(tester, apiService: FakeApiService());

      await tester.enterText(find.byType(TextField), 'Newly created task');
      await tester.tap(find.text('Add Todo'));
      await tester.pumpAndSettle();

      expect(find.text('Newly created task'), findsOneWidget);
      expect(find.text('No todos found.'), findsNothing);
    });

    testWidgets('edits an existing todo', (tester) async {
      await pumpApp(
        tester,
        apiService: FakeApiService(initialTodos: [sampleTodo()]),
      );

      await tester.tap(find.byIcon(Icons.edit));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), 'Updated task');
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('Updated task'), findsOneWidget);
    });

    testWidgets('deletes an existing todo', (tester) async {
      final apiService = FakeApiService(initialTodos: [sampleTodo()]);
      await pumpApp(tester, apiService: apiService);

      await tester.tap(find.byIcon(Icons.delete));
      await tester.pumpAndSettle();

      expect(apiService.lastDeletedId, 1);
      expect(find.text('Existing task'), findsNothing);
      expect(find.text('No todos found.'), findsOneWidget);
    });

    testWidgets('toggles completion status', (tester) async {
      final apiService = FakeApiService(initialTodos: [sampleTodo()]);
      await pumpApp(tester, apiService: apiService);

      await tester.tap(find.byIcon(Icons.check_box_outline_blank));
      await tester.pumpAndSettle();

      expect(apiService.lastPatchedId, 1);
      expect(find.byIcon(Icons.check_box), findsOneWidget);
    });
  });
}
