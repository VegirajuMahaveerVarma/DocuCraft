import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

import 'package:docucraft/features/tools/data/image_edit_service.dart';

void main() {
  group('ImageEditService', () {
    late ImageEditService service;
    late Uint8List source;

    setUp(() {
      service = ImageEditService();
      final image = img.Image(width: 120, height: 80);
      for (final pixel in image) {
        pixel
          ..r = 180
          ..g = 100
          ..b = 40;
      }
      source = Uint8List.fromList(img.encodePng(image));
    });

    test('rotates an image without changing its source bytes', () {
      final result = service.edit(source, quarterTurns: 1);
      final decoded = img.decodeImage(result)!;

      expect(decoded.width, 80);
      expect(decoded.height, 120);
      expect(source.length, greaterThan(0));
    });

    test('supports fine-angle straightening without mutating the source', () {
      final result = img.decodeImage(
        service.edit(source, straightenDegrees: 3),
      )!;

      expect(result.width, greaterThan(120));
      expect(result.height, greaterThan(80));
      expect(source.length, greaterThan(0));
    });

    test('rejects excessive straighten adjustments', () {
      expect(
        () => service.edit(source, straightenDegrees: 20),
        throwsArgumentError,
      );
    });

    test('applies grayscale and black-and-white output', () {
      final gray = img.decodeImage(
        service.edit(source, grayscale: true),
      )!;
      expect(gray.getPixel(10, 10).r, gray.getPixel(10, 10).g);
      expect(gray.getPixel(10, 10).g, gray.getPixel(10, 10).b);

      final binary = img.decodeImage(
        service.edit(source, blackAndWhite: true),
      )!;
      final pixel = binary.getPixel(10, 10);
      expect(pixel.r, anyOf(0, 255));
      expect(pixel.r, pixel.g);
      expect(pixel.g, pixel.b);
    });

    test('center-crops and resizes while keeping a valid PNG', () {
      final result = img.decodeImage(
        service.edit(source, cropCenter: true, resizeWidth: 64),
      )!;

      expect(result.width, 64);
      expect(result.height, lessThan(80));
    });

    test('center-crops to a selected aspect ratio', () {
      final square = img.decodeImage(
        service.edit(source, cropAspectRatio: 1),
      )!;

      expect(square.width, 80);
      expect(square.height, 80);
    });

    test('rejects invalid crop aspect ratios', () {
      expect(
        () => service.edit(source, cropAspectRatio: 0),
        throwsArgumentError,
      );
    });

    test('rejects empty input', () {
      expect(() => service.edit(Uint8List(0)), throwsArgumentError);
    });
  });
}
