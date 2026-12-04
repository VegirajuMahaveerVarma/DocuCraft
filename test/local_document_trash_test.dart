import 'package:flutter_test/flutter_test.dart';

import 'package:docucraft/features/documents/data/local_document_store.dart';

void main() {
  group('LocalDocument trash metadata', () {
    final base = <String, dynamic>{
      'id': 'doc-1',
      'name': 'notes.pdf',
      'path': '/private/documents/doc-1_notes.pdf',
      'extension': 'pdf',
      'sizeBytes': 1200,
      'importedAt': '2026-12-04T10:00:00.000',
    };

    test('loads older index entries as not trashed', () {
      final document = LocalDocument.fromJson(base);
      expect(document.isTrashed, isFalse);
    });

    test('persists trash state through JSON', () {
      final document = LocalDocument.fromJson({
        ...base,
        'isFavorite': true,
        'folder': 'Study',
        'isTrashed': true,
      });

      final restored = LocalDocument.fromJson(document.toJson());
      expect(restored.isTrashed, isTrue);
      expect(restored.isFavorite, isTrue);
      expect(restored.folder, 'Study');
      expect(restored.name, 'notes.pdf');
    });
  });
}
