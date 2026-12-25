import 'package:flutter/material.dart';

import 'models/todo.dart';
import 'services/api_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key, this.apiService});

  final ApiService? apiService;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: HomeScreen(apiService: apiService),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.apiService});

  final ApiService? apiService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final ApiService _apiService;
  late final Future<List<Todo>> _todosFuture;

  final TextEditingController _titleController = TextEditingController();
  final List<Todo> _createdTodos = [];
  final Map<int, Todo> _updatedTodos = {};
  final Set<int> _deletedTodoIds = {};

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? ApiService();
    _todosFuture = _apiService.fetchTodos();
  }

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  Future<void> _addTodo() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    try {
      final todo = await _apiService.createTodo(
        title: title,
        completed: false,
      );

      if (!mounted) return;

      setState(() {
        _createdTodos.add(todo);
        _titleController.clear();
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to create todo: $error')),
      );
    }
  }

  Future<void> _editTodo(Todo todo) async {
    String newTitle = todo.title;

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Todo'),
        content: TextFormField(
          initialValue: todo.title,
          autofocus: true,
          onChanged: (value) => newTitle = value,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, newTitle.trim()),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result == null || result.isEmpty) return;

    try {
      final updatedTodo = await _apiService.updateTodo(
        id: todo.id,
        title: result,
        completed: todo.completed,
      );

      if (!mounted) return;

      setState(() {
        _updatedTodos[todo.id] = updatedTodo;
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update todo: $error')),
      );
    }
  }

  Future<void> _deleteTodo(Todo todo) async {
    try {
      await _apiService.deleteTodo(id: todo.id);

      if (!mounted) return;

      setState(() {
        _deletedTodoIds.add(todo.id);
        _createdTodos.removeWhere((item) => item.id == todo.id);
        _updatedTodos.remove(todo.id);
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to delete todo: $error')),
      );
    }
  }

  Future<void> _toggleTodo(Todo todo) async {
    try {
      final updatedTodo = await _apiService.patchTodoStatus(
        id: todo.id,
        completed: !todo.completed,
      );

      if (!mounted) return;

      setState(() {
        _updatedTodos[todo.id] = todo.copyWith(
          completed: updatedTodo.completed,
        );
      });
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to update todo status: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Todos')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _titleController,
              decoration: const InputDecoration(hintText: 'Enter new todo'),
            ),
          ),
          ElevatedButton(
            onPressed: _addTodo,
            child: const Text('Add Todo'),
          ),
          Expanded(
            child: FutureBuilder<List<Todo>>(
              future: _todosFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                final allTodos = [
                  ..._createdTodos,
                  ...?snapshot.data,
                ].where((todo) => !_deletedTodoIds.contains(todo.id)).toList();

                final todos = allTodos
                    .map((todo) => _updatedTodos[todo.id] ?? todo)
                    .toList();

                if (todos.isEmpty) {
                  return const Center(child: Text('No todos found.'));
                }

                return ListView.builder(
                  itemCount: todos.length,
                  itemBuilder: (context, index) {
                    final todo = todos[index];

                    return ListTile(
                      title: Text(todo.title),
                      leading: Text('${todo.id}'),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => _editTodo(todo),
                            icon: const Icon(Icons.edit),
                          ),
                          IconButton(
                            onPressed: () => _deleteTodo(todo),
                            icon: const Icon(Icons.delete, color: Colors.red),
                          ),
                          IconButton(
                            onPressed: () => _toggleTodo(todo),
                            icon: Icon(
                              todo.completed
                                  ? Icons.check_box
                                  : Icons.check_box_outline_blank,
                              color: todo.completed ? Colors.green : Colors.grey,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
