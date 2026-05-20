import 'package:hive/hive.dart';

import '../../domain/entities/attachment_entity.dart';

part 'attachment_model.g.dart';

@HiveType(typeId: 4)
class AttachmentModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String todoId;

  @HiveField(2)
  final String fileName;

  @HiveField(3)
  final String filePath;

  @HiveField(4)
  final String mimeType;

  @HiveField(5)
  final int fileSizeBytes;

  @HiveField(6)
  final DateTime createdAt;

  /// 0 = file, 1 = image, 2 = voiceNote
  @HiveField(7)
  final int type;

  AttachmentModel({
    required this.id,
    required this.todoId,
    required this.fileName,
    required this.filePath,
    required this.mimeType,
    required this.fileSizeBytes,
    required this.createdAt,
    required this.type,
  });

  factory AttachmentModel.fromEntity(AttachmentEntity entity) {
    return AttachmentModel(
      id: entity.id,
      todoId: entity.todoId,
      fileName: entity.fileName,
      filePath: entity.filePath,
      mimeType: entity.mimeType,
      fileSizeBytes: entity.fileSizeBytes,
      createdAt: entity.createdAt,
      type: entity.type.value,
    );
  }

  AttachmentEntity toEntity() {
    return AttachmentEntity(
      id: id,
      todoId: todoId,
      fileName: fileName,
      filePath: filePath,
      mimeType: mimeType,
      fileSizeBytes: fileSizeBytes,
      createdAt: createdAt,
      type: AttachmentType.fromValue(type),
    );
  }
}
