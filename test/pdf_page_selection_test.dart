import 'package:flutter_test/flutter_test.dart';
import 'package:docucraft/features/tools/data/pdf_page_selection.dart';

void main() {
  group('parsePageRemovalExpression', () {
    test('parses individual pages and inclusive ranges', () {
      expect(parsePageRemovalExpression('2, 4-6', 8), {1, 3, 4, 5});
    });

    test('accepts whitespace around range separators', () {
      expect(parsePageRemovalExpression('1 - 2, 5', 6), {0, 1, 4});
    });

    test('deduplicates overlapping selections', () {
      expect(parsePageRemovalExpression('2-4, 3, 4-5', 6), {1, 2, 3, 4});
    });

    test('rejects malformed expressions', () {
      expect(() => parsePageRemovalExpression('1,,3', 5), throwsFormatException);
      expect(() => parsePageRemovalExpression('abc', 5), throwsFormatException);
    });

    test('rejects out-of-range and reversed ranges', () {
      expect(() => parsePageRemovalExpression('0', 5), throwsFormatException);
      expect(() => parsePageRemovalExpression('2-7', 5), throwsFormatException);
      expect(() => parsePageRemovalExpression('4-2', 5), throwsFormatException);
    });

    test('prevents removing every page', () {
      expect(() => parsePageRemovalExpression('1-3', 3), throwsStateError);
    });
  });
}
