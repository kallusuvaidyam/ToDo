import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/todo_entity.dart';

abstract interface class TodoRepository {
  Future<Either<Failure, List<TodoEntity>>> getAllTodos();

  Future<Either<Failure, List<TodoEntity>>> getTodosByCategory(
    String? categoryId,
  );

  Future<Either<Failure, TodoEntity>> getTodoById(String id);

  Stream<List<TodoEntity>> watchTodos();

  Future<Either<Failure, TodoEntity>> createTodo(TodoEntity todo);

  Future<Either<Failure, TodoEntity>> updateTodo(TodoEntity todo);

  Future<Either<Failure, void>> deleteTodo(String id);

  Future<Either<Failure, void>> permanentlyDeleteTodo(String id);

  Future<Either<Failure, void>> restoreTodo(String id);

  Future<Either<Failure, void>> emptyTrash();

  Future<Either<Failure, List<TodoEntity>>> searchTodos(String query);

  Future<Either<Failure, void>> reorderTodos(List<String> orderedIds);
}
