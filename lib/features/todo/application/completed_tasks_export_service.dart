import 'dart:convert';
import 'dart:io';

import 'package:intl/intl.dart';
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../domain/entities/todo_entity.dart';

enum CompletedTasksExportFormat { csv, json }

extension CompletedTasksExportFormatX on CompletedTasksExportFormat {
  String get label {
    switch (this) {
      case CompletedTasksExportFormat.csv:
        return 'CSV';
      case CompletedTasksExportFormat.json:
        return 'JSON';
    }
  }

  String get extension {
    switch (this) {
      case CompletedTasksExportFormat.csv:
        return 'csv';
      case CompletedTasksExportFormat.json:
        return 'json';
    }
  }

  String get mimeType {
    switch (this) {
      case CompletedTasksExportFormat.csv:
        return 'text/csv';
      case CompletedTasksExportFormat.json:
        return 'application/json';
    }
  }
}

class CompletedTasksExportService {
  CompletedTasksExportService._();

  static Future<File> export({
    required List<TodoEntity> tasks,
    required CompletedTasksExportFormat format,
  }) async {
    final exportsDir = await _resolveExportDirectory();
    if (!await exportsDir.exists()) {
      await exportsDir.create(recursive: true);
    }

    final timestamp = DateFormat('yyyyMMdd_HHmmss').format(DateTime.now());
    final file = File(
      path.join(
        exportsDir.path,
        'completed_tasks_$timestamp.${format.extension}',
      ),
    );

    final content = switch (format) {
      CompletedTasksExportFormat.csv => _toCsv(tasks),
      CompletedTasksExportFormat.json => _toJson(tasks),
    };

    await file.writeAsString(content);
    return file;
  }

  static Future<Directory> _resolveExportDirectory() async {
    if (Platform.isAndroid) {
      final publicDownloads = Directory('/storage/emulated/0/Download');
      if (await publicDownloads.exists()) {
        return publicDownloads;
      }
    }

    final docsDir = await getApplicationDocumentsDirectory();
    return Directory(path.join(docsDir.path, 'exports'));
  }

  static String _toCsv(List<TodoEntity> tasks) {
    final buffer = StringBuffer();
    buffer.writeln(
      'id,title,description,isCompleted,completedAt,dueDate,createdAt,updatedAt,priority,tags,isArchived,focusMinutes,estimatedMinutes',
    );

    for (final task in tasks) {
      buffer.writeln([
        _escape(task.id),
        _escape(task.title),
        _escape(task.notes ?? ''),
        _escape(task.isCompleted.toString()),
        _escape(task.completedAt?.toIso8601String() ?? ''),
        _escape(task.dueDate?.toIso8601String() ?? ''),
        _escape(task.createdAt.toIso8601String()),
        _escape(task.updatedAt.toIso8601String()),
        _escape(task.priority.label),
        _escape(task.tags.join('|')),
        _escape(task.isArchived.toString()),
        _escape(task.focusMinutes.toString()),
        _escape(task.estimatedMinutes?.toString() ?? ''),
      ].join(','));
    }

    return buffer.toString();
  }

  static String _toJson(List<TodoEntity> tasks) {
    return const JsonEncoder.withIndent('  ').convert(
      tasks
          .map(
            (task) => {
              'id': task.id,
              'title': task.title,
              'description': task.notes,
              'isCompleted': task.isCompleted,
              'completedAt': task.completedAt?.toIso8601String(),
              'dueDate': task.dueDate?.toIso8601String(),
              'createdAt': task.createdAt.toIso8601String(),
              'updatedAt': task.updatedAt.toIso8601String(),
              'priority': task.priority.label,
              'tags': task.tags,
              'isArchived': task.isArchived,
              'focusMinutes': task.focusMinutes,
              'estimatedMinutes': task.estimatedMinutes,
            },
          )
          .toList(),
    );
  }

  static String _escape(String value) {
    final escaped = value.replaceAll('"', '""');
    return '"$escaped"';
  }
}
