import 'package:flutter_test/flutter_test.dart';
import 'package:self_impromptu/core/backup/backup_service.dart';

void main() {
  group('Backup archive path validation', () {
    test('accepts ordinary library paths', () {
      expect(BackupService.isSafeArchivePath('library/book.pdf'), isTrue);
      expect(BackupService.isSafeArchivePath('library/subject/subfolder/book.epub'), isTrue);
      expect(BackupService.isSafeArchivePath('database/self_impromptu.db'), isTrue);
    });

    test('rejects traversal and absolute paths', () {
      expect(BackupService.isSafeArchivePath('../database.db'), isFalse);
      expect(BackupService.isSafeArchivePath('library/../database.db'), isFalse);
      expect(BackupService.isSafeArchivePath('/data/database.db'), isFalse);
      expect(BackupService.isSafeArchivePath('C:/database.db'), isFalse);
      expect(BackupService.isSafeArchivePath(r'library\book.pdf'), isFalse);
      expect(BackupService.isSafeArchivePath('library//book.pdf'), isFalse);
    });
  });

  group('BackupInspection', () {
    test('formats uncompressed size in KB and MB', () {
      final small=BackupInspection(
        createdAt:DateTime.utc(2026,12,31),
        databaseVersion:5,
        libraryFileCount:2,
        uncompressedBytes:2048,
      );
      final large=BackupInspection(
        createdAt:DateTime.utc(2026,12,31),
        databaseVersion:5,
        libraryFileCount:2,
        uncompressedBytes:2*1024*1024,
      );
      expect(small.sizeLabel,'2 KB');
      expect(large.sizeLabel,'2.0 MB');
    });
  });
}
