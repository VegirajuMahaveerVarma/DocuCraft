import 'package:flutter_test/flutter_test.dart';

import 'package:docucraft/features/documents/data/local_document_store.dart';

void main() {
  group('LocalDocument metadata', () {
    final base = <String, dynamic>{
      'id': 'doc-1',
      'name': 'notes.pdf',
      'path': '/private/documents/doc-1_notes.pdf',
      'extension': 'pdf',
      'sizeBytes': 1200,
      'importedAt': '2026-12-04T10:00:00.000',
    };

    test('loads older index entries with safe metadata defaults', () {
      final document = LocalDocument.fromJson(base);

      expect(document.isTrashed, isFalse);
      expect(document.isFavorite, isFalse);
      expect(document.folder, 'Unfiled');
    });

    test('persists all library metadata through JSON', () {
      final document = LocalDocument.fromJson({
        ...base,
        'isFavorite': true,
        'folder': 'Study',
        'isTrashed': true,
      });

      final restored = LocalDocument.fromJson(document.toJson());
      expect(restored.id, document.id);
      expect(restored.name, 'notes.pdf');
      expect(restored.path, document.path);
      expect(restored.extension, 'pdf');
      expect(restored.sizeBytes, 1200);
      expect(restored.importedAt, document.importedAt);
      expect(restored.isTrashed, isTrue);
      expect(restored.isFavorite, isTrue);
      expect(restored.folder, 'Study');
    });

    test('keeps a restored document out of Trash after serialization', () {
      final document = LocalDocument.fromJson({
        ...base,
        'isFavorite': true,
        'folder': 'Personal',
        'isTrashed': false,
      });

      final restored = LocalDocument.fromJson(document.toJson());
      expect(restored.isTrashed, isFalse);
      expect(restored.isFavorite, isTrue);
      expect(restored.folder, 'Personal');
    });
  });
}
