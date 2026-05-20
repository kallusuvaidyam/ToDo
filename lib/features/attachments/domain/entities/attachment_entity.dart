import 'package:equatable/equatable.dart';

enum AttachmentType {
  file(0),
  image(1),
  voiceNote(2);

  final int value;
  const AttachmentType(this.value);

  static AttachmentType fromValue(int value) =>
      AttachmentType.values.firstWhere(
        (t) => t.value == value,
        orElse: () => AttachmentType.file,
      );
}

class AttachmentEntity extends Equatable {
  final String id;
  final String todoId;
  final String fileName;
  final String filePath;
  final String mimeType;
  final int fileSizeBytes;
  final DateTime createdAt;
  final AttachmentType type;

  const AttachmentEntity({
    required this.id,
    required this.todoId,
    required this.fileName,
    required this.filePath,
    required this.mimeType,
    required this.fileSizeBytes,
    required this.createdAt,
    required this.type,
  });

  bool get isImage => type == AttachmentType.image;

  /// Formats [fileSizeBytes] into a human-readable string (e.g. "1.2 MB").
  String get displaySize {
    if (fileSizeBytes < 1024) {
      return '$fileSizeBytes B';
    } else if (fileSizeBytes < 1024 * 1024) {
      final kb = fileSizeBytes / 1024;
      return '${kb.toStringAsFixed(1)} KB';
    } else if (fileSizeBytes < 1024 * 1024 * 1024) {
      final mb = fileSizeBytes / (1024 * 1024);
      return '${mb.toStringAsFixed(1)} MB';
    } else {
      final gb = fileSizeBytes / (1024 * 1024 * 1024);
      return '${gb.toStringAsFixed(1)} GB';
    }
  }

  AttachmentEntity copyWith({
    String? id,
    String? todoId,
    String? fileName,
    String? filePath,
    String? mimeType,
    int? fileSizeBytes,
    DateTime? createdAt,
    AttachmentType? type,
  }) {
    return AttachmentEntity(
      id: id ?? this.id,
      todoId: todoId ?? this.todoId,
      fileName: fileName ?? this.fileName,
      filePath: filePath ?? this.filePath,
      mimeType: mimeType ?? this.mimeType,
      fileSizeBytes: fileSizeBytes ?? this.fileSizeBytes,
      createdAt: createdAt ?? this.createdAt,
      type: type ?? this.type,
    );
  }

  @override
  List<Object?> get props => [
        id,
        todoId,
        fileName,
        filePath,
        mimeType,
        fileSizeBytes,
        createdAt,
        type,
      ];
}
