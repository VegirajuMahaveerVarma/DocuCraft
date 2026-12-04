import 'dart:typed_data';

import 'package:image/image.dart' as img;

/// Pure-Dart image edits. Each operation starts from the original bytes so
/// the editor can safely rebuild a preview without accumulating compression.
class ImageEditService {
  Uint8List edit(
    Uint8List source, {
    int quarterTurns = 0,
    bool grayscale = false,
    bool blackAndWhite = false,
    double brightness = 1,
    double contrast = 1,
    bool cropCenter = false,
    int? resizeWidth,
  }) {
    if (source.isEmpty) {
      throw ArgumentError('Image data cannot be empty.');
    }
    final decoded = img.decodeImage(source);
    if (decoded == null) {
      throw FormatException('The selected file is not a supported image.');
    }
    if (decoded.width * decoded.height > 40000000) {
      throw FormatException('This image is too large to edit safely.');
    }

    var result = img.bakeOrientation(decoded);
    final turns = quarterTurns % 4;
    if (turns != 0) {
      result = img.copyRotate(result, angle: turns * 90);
    }
    if (cropCenter) {
      final width = (result.width * 0.9).round().clamp(1, result.width);
      final height = (result.height * 0.9).round().clamp(1, result.height);
      result = img.copyCrop(
        result,
        x: (result.width - width) ~/ 2,
        y: (result.height - height) ~/ 2,
        width: width,
        height: height,
      );
    }
    if (grayscale || blackAndWhite) {
      result = img.grayscale(result);
    }
    if (brightness != 1 || contrast != 1) {
      for (final pixel in result) {
        for (final channel in [pixel.r, pixel.g, pixel.b]) {
          final adjusted = ((channel.toDouble() - 127.5) * contrast) +
              127.5 * brightness;
          final value = adjusted.round().clamp(0, 255);
          if (channel == pixel.r) {
            pixel.r = value;
          }
        }
        final red = ((pixel.r.toDouble() - 127.5) * contrast +
                127.5 * brightness)
            .round()
            .clamp(0, 255);
        final green = ((pixel.g.toDouble() - 127.5) * contrast +
                127.5 * brightness)
            .round()
            .clamp(0, 255);
        final blue = ((pixel.b.toDouble() - 127.5) * contrast +
                127.5 * brightness)
            .round()
            .clamp(0, 255);
        pixel
          ..r = red
          ..g = green
          ..b = blue;
      }
    }
    if (blackAndWhite) {
      for (final pixel in result) {
        final luminance = 0.299 * pixel.r + 0.587 * pixel.g + 0.114 * pixel.b;
        final value = luminance >= 160 ? 255 : 0;
        pixel
          ..r = value
          ..g = value
          ..b = value;
      }
    }
    if (resizeWidth != null) {
      if (resizeWidth < 64 || resizeWidth > 6000) {
        throw ArgumentError('Choose a width between 64 and 6000 pixels.');
      }
      result = img.copyResize(result, width: resizeWidth);
    }
    return Uint8List.fromList(img.encodePng(result));
  }
}
