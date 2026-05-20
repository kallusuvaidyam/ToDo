import 'dart:io';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';
import '../utils/app_logger.dart';

/// Manages file, image, and voice-note attachments stored locally inside the
/// app's documents directory.
///
/// All public methods return null / false on error rather than throwing, so
/// callers never need to guard against exceptions from this service.
class AttachmentService {
  AttachmentService._();
  static final AttachmentService instance = AttachmentService._();

  static const _uuid = Uuid();

  // ─────────────────────────── Public API ────────────────────────────────

  /// Compresses [image] (max 1920×1920, quality 85) and saves it under
  /// `<documents>/task_attachments/<taskId>/`.
  ///
  /// Returns the absolute file path on success, null on failure.
  Future<String?> saveImageAttachment(XFile image, String taskId) async {
    try {
      final dir = await _taskDir(taskId);
      final ext = p.extension(image.path).toLowerCase();
      final outExt = (ext == '.png') ? '.png' : '.jpg';
      final outName = '${_uuid.v4()}$outExt';
      final outPath = p.join(dir.path, outName);

      final compressed = await FlutterImageCompress.compressAndGetFile(
        image.path,
        outPath,
        minWidth: 1920,
        minHeight: 1920,
        quality: 85,
        keepExif: false,
      );

      if (compressed == null) {
        AppLogger.w('AttachmentService: image compression returned null for ${image.path}');
        return null;
      }

      AppLogger.d('AttachmentService: saved image attachment → $outPath');
      return compressed.path;
    } catch (e, st) {
      AppLogger.e('AttachmentService.saveImageAttachment failed', e, st);
      return null;
    }
  }

  /// Copies [file] into `<documents>/task_attachments/<taskId>/` without
  /// modification.
  ///
  /// Returns the absolute file path on success, null on failure.
  Future<String?> saveFileAttachment(XFile file, String taskId) async {
    try {
      final dir = await _taskDir(taskId);
      final ext = p.extension(file.path);
      final outName = '${_uuid.v4()}$ext';
      final outPath = p.join(dir.path, outName);

      await File(file.path).copy(outPath);

      AppLogger.d('AttachmentService: saved file attachment → $outPath');
      return outPath;
    } catch (e, st) {
      AppLogger.e('AttachmentService.saveFileAttachment failed', e, st);
      return null;
    }
  }

  /// Deletes the file at [filePath].
  ///
  /// Returns true if the file was deleted (or did not exist), false on error.
  Future<bool> deleteAttachment(String filePath) async {
    try {
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
        AppLogger.d('AttachmentService: deleted $filePath');
      }
      return true;
    } catch (e, st) {
      AppLogger.e('AttachmentService.deleteAttachment failed', e, st);
      return false;
    }
  }

  /// Returns the size in bytes of the file at [filePath], or 0 on error.
  Future<int> getFileSizeBytes(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return 0;
      return await file.length();
    } catch (e, st) {
      AppLogger.e('AttachmentService.getFileSizeBytes failed', e, st);
      return 0;
    }
  }

  /// Derives a MIME type string from the file extension of [filePath].
  ///
  /// Returns `'application/octet-stream'` for unknown extensions.
  String getMimeType(String filePath) {
    final ext = p.extension(filePath).toLowerCase();
    const map = <String, String>{
      // Images
      '.jpg': 'image/jpeg',
      '.jpeg': 'image/jpeg',
      '.png': 'image/png',
      '.gif': 'image/gif',
      '.webp': 'image/webp',
      '.bmp': 'image/bmp',
      '.heic': 'image/heic',
      '.heif': 'image/heif',
      '.svg': 'image/svg+xml',
      // Audio
      '.mp3': 'audio/mpeg',
      '.aac': 'audio/aac',
      '.wav': 'audio/wav',
      '.m4a': 'audio/mp4',
      '.ogg': 'audio/ogg',
      '.flac': 'audio/flac',
      // Video
      '.mp4': 'video/mp4',
      '.mov': 'video/quicktime',
      '.avi': 'video/x-msvideo',
      '.mkv': 'video/x-matroska',
      // Documents
      '.pdf': 'application/pdf',
      '.doc': 'application/msword',
      '.docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      '.xls': 'application/vnd.ms-excel',
      '.xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      '.ppt': 'application/vnd.ms-powerpoint',
      '.pptx': 'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      '.txt': 'text/plain',
      '.csv': 'text/csv',
      '.html': 'text/html',
      '.htm': 'text/html',
      '.json': 'application/json',
      '.xml': 'application/xml',
      '.zip': 'application/zip',
      '.rar': 'application/x-rar-compressed',
      '.7z': 'application/x-7z-compressed',
      '.tar': 'application/x-tar',
      '.gz': 'application/gzip',
    };
    return map[ext] ?? 'application/octet-stream';
  }

  /// Removes every file inside the attachments directory that is NOT present
  /// in [activeFilePaths].  Leaves per-task sub-directories intact even when
  /// emptied so that subsequent saves don't need to recreate them.
  Future<void> cleanOrphanedFiles(List<String> activeFilePaths) async {
    try {
      final rootDir = await _attachmentsDir();
      if (!await rootDir.exists()) return;

      final activeSet = activeFilePaths.toSet();
      int deleted = 0;

      await for (final entity in rootDir.list(recursive: true)) {
        if (entity is File && !activeSet.contains(entity.path)) {
          try {
            await entity.delete();
            deleted++;
          } catch (e) {
            AppLogger.w('AttachmentService: could not delete orphan ${entity.path}', e);
          }
        }
      }

      AppLogger.i('AttachmentService: cleanOrphanedFiles removed $deleted file(s).');
    } catch (e, st) {
      AppLogger.e('AttachmentService.cleanOrphanedFiles failed', e, st);
    }
  }

  // ──────────────────────── Private Helpers ──────────────────────────────

  /// Returns the root attachments [Directory], creating it if necessary.
  Future<Directory> _attachmentsDir() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, AppConstants.attachmentsDir));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  /// Returns (or creates) the per-task sub-directory inside [_attachmentsDir].
  Future<Directory> _taskDir(String taskId) async {
    final root = await _attachmentsDir();
    final dir = Directory(p.join(root.path, taskId));
    if (!await dir.exists()) await dir.create(recursive: true);
    return dir;
  }
}
