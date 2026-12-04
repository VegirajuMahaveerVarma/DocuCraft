import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:docucraft/features/tools/data/searchable_pdf_service.dart';

void main() {
  group('SearchablePdfService', () {
    test('rejects empty page collections', () async {
      final service = SearchablePdfService();
      await expectLater(
        service.create(pageImages: [], recognition: []),
        throwsArgumentError,
      );
    });

    test('requires one OCR result per page image', () async {
      final service = SearchablePdfService();
      await expectLater(
        service.create(pageImages: [Uint8List.fromList([1, 2, 3])], recognition: []),
        throwsArgumentError,
      );
    });
  });
}
