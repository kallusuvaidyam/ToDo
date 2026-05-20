// GENERATED CODE - Run `dart run build_runner build` to regenerate.

// ignore_for_file: type=lint, duplicate_ignore

part of 'attachment_model.dart';

class AttachmentModelAdapter extends TypeAdapter<AttachmentModel> {
  @override
  final int typeId = 4;

  @override
  AttachmentModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AttachmentModel(
      id: fields[0] as String,
      todoId: fields[1] as String,
      fileName: fields[2] as String,
      filePath: fields[3] as String,
      mimeType: fields[4] as String,
      fileSizeBytes: fields[5] as int,
      createdAt: fields[6] as DateTime,
      type: fields[7] as int? ?? 0,
    );
  }

  @override
  void write(BinaryWriter writer, AttachmentModel obj) {
    writer
      ..writeByte(8)
      ..writeByte(0)..write(obj.id)
      ..writeByte(1)..write(obj.todoId)
      ..writeByte(2)..write(obj.fileName)
      ..writeByte(3)..write(obj.filePath)
      ..writeByte(4)..write(obj.mimeType)
      ..writeByte(5)..write(obj.fileSizeBytes)
      ..writeByte(6)..write(obj.createdAt)
      ..writeByte(7)..write(obj.type);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttachmentModelAdapter &&
          runtimeType == other.runtimeType &&
          typeId == other.typeId;
}
