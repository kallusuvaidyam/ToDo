import 'package:flutter_test/flutter_test.dart';
import 'package:premium_todo_app/core/services/attachment_service.dart';

void main() {
  late AttachmentService service;

  setUp(() {
    service = AttachmentService.instance;
  });

  // ─────────────────────────────────────────────────────────────────────────
  // getMimeType — pure synchronous method, no file-system or plugin access
  // ─────────────────────────────────────────────────────────────────────────
  group('AttachmentService.getMimeType', () {
    // ── Image types ──────────────────────────────────────────────────────
    group('image types', () {
      test('returns image/jpeg for .jpg extension', () {
        expect(
          service.getMimeType('/some/path/photo.jpg'),
          equals('image/jpeg'),
        );
      });

      test('returns image/jpeg for .jpeg extension', () {
        expect(
          service.getMimeType('/some/path/photo.jpeg'),
          equals('image/jpeg'),
        );
      });

      test('returns image/png for .png extension', () {
        expect(
          service.getMimeType('/some/path/screenshot.png'),
          equals('image/png'),
        );
      });

      test('returns image/gif for .gif extension', () {
        expect(
          service.getMimeType('/some/path/animation.gif'),
          equals('image/gif'),
        );
      });

      test('returns image/webp for .webp extension', () {
        expect(
          service.getMimeType('/some/path/image.webp'),
          equals('image/webp'),
        );
      });

      test('returns image/bmp for .bmp extension', () {
        expect(
          service.getMimeType('/some/path/bitmap.bmp'),
          equals('image/bmp'),
        );
      });

      test('returns image/heic for .heic extension', () {
        expect(
          service.getMimeType('/some/path/iphone_photo.heic'),
          equals('image/heic'),
        );
      });

      test('returns image/svg+xml for .svg extension', () {
        expect(
          service.getMimeType('/some/path/icon.svg'),
          equals('image/svg+xml'),
        );
      });
    });

    // ── Audio types ──────────────────────────────────────────────────────
    group('audio types', () {
      test('returns audio/mpeg for .mp3 extension', () {
        expect(
          service.getMimeType('/music/track.mp3'),
          equals('audio/mpeg'),
        );
      });

      test('returns audio/aac for .aac extension', () {
        expect(
          service.getMimeType('/voice/note.aac'),
          equals('audio/aac'),
        );
      });

      test('returns audio/wav for .wav extension', () {
        expect(
          service.getMimeType('/audio/sound.wav'),
          equals('audio/wav'),
        );
      });

      test('returns audio/mp4 for .m4a extension', () {
        expect(
          service.getMimeType('/audio/podcast.m4a'),
          equals('audio/mp4'),
        );
      });

      test('returns audio/ogg for .ogg extension', () {
        expect(
          service.getMimeType('/audio/track.ogg'),
          equals('audio/ogg'),
        );
      });

      test('returns audio/flac for .flac extension', () {
        expect(
          service.getMimeType('/audio/lossless.flac'),
          equals('audio/flac'),
        );
      });
    });

    // ── Video types ──────────────────────────────────────────────────────
    group('video types', () {
      test('returns video/mp4 for .mp4 extension', () {
        expect(
          service.getMimeType('/videos/clip.mp4'),
          equals('video/mp4'),
        );
      });

      test('returns video/quicktime for .mov extension', () {
        expect(
          service.getMimeType('/videos/movie.mov'),
          equals('video/quicktime'),
        );
      });

      test('returns video/x-msvideo for .avi extension', () {
        expect(
          service.getMimeType('/videos/old.avi'),
          equals('video/x-msvideo'),
        );
      });

      test('returns video/x-matroska for .mkv extension', () {
        expect(
          service.getMimeType('/videos/hd.mkv'),
          equals('video/x-matroska'),
        );
      });
    });

    // ── Document types ───────────────────────────────────────────────────
    group('document types', () {
      test('returns application/pdf for .pdf extension', () {
        expect(
          service.getMimeType('/docs/report.pdf'),
          equals('application/pdf'),
        );
      });

      test('returns application/msword for .doc extension', () {
        expect(
          service.getMimeType('/docs/letter.doc'),
          equals('application/msword'),
        );
      });

      test('returns correct MIME for .docx extension', () {
        expect(
          service.getMimeType('/docs/resume.docx'),
          equals(
            'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
          ),
        );
      });

      test('returns text/plain for .txt extension', () {
        expect(
          service.getMimeType('/docs/notes.txt'),
          equals('text/plain'),
        );
      });

      test('returns text/csv for .csv extension', () {
        expect(
          service.getMimeType('/data/export.csv'),
          equals('text/csv'),
        );
      });

      test('returns text/html for .html extension', () {
        expect(
          service.getMimeType('/web/index.html'),
          equals('text/html'),
        );
      });

      test('returns text/html for .htm extension', () {
        expect(
          service.getMimeType('/web/page.htm'),
          equals('text/html'),
        );
      });

      test('returns application/json for .json extension', () {
        expect(
          service.getMimeType('/data/config.json'),
          equals('application/json'),
        );
      });

      test('returns application/zip for .zip extension', () {
        expect(
          service.getMimeType('/archive/bundle.zip'),
          equals('application/zip'),
        );
      });

      test('returns application/gzip for .gz extension', () {
        expect(
          service.getMimeType('/archive/backup.tar.gz'),
          equals('application/gzip'),
        );
      });
    });

    // ── Unknown / edge-case extensions ───────────────────────────────────
    group('unknown and edge-case extensions', () {
      test('returns application/octet-stream for an unknown extension', () {
        expect(
          service.getMimeType('/some/path/file.xyz'),
          equals('application/octet-stream'),
        );
      });

      test('returns application/octet-stream for .bin extension', () {
        expect(
          service.getMimeType('/data/firmware.bin'),
          equals('application/octet-stream'),
        );
      });

      test('returns application/octet-stream for path with no extension', () {
        expect(
          service.getMimeType('/some/path/fileWithNoExtension'),
          equals('application/octet-stream'),
        );
      });

      test('returns application/octet-stream for empty string', () {
        expect(
          service.getMimeType(''),
          equals('application/octet-stream'),
        );
      });

      test('is case-insensitive — .JPG returns image/jpeg', () {
        // The implementation uses .toLowerCase() on the extension,
        // so uppercase extensions should resolve correctly.
        expect(
          service.getMimeType('/photos/SCAN.JPG'),
          equals('image/jpeg'),
        );
      });

      test('is case-insensitive — .PNG returns image/png', () {
        expect(
          service.getMimeType('/photos/logo.PNG'),
          equals('image/png'),
        );
      });

      test('is case-insensitive — .PDF returns application/pdf', () {
        expect(
          service.getMimeType('/docs/REPORT.PDF'),
          equals('application/pdf'),
        );
      });

      test('handles path with multiple dots correctly', () {
        // Only the last extension segment should be used.
        expect(
          service.getMimeType('/backup/archive.tar.gz'),
          equals('application/gzip'),
        );
      });

      test('handles dot-only filename (no real extension)', () {
        // A path like "/path/." has extension "." which is not in the map.
        final result = service.getMimeType('/some/path/.');
        expect(result, equals('application/octet-stream'));
      });
    });
  });
}
