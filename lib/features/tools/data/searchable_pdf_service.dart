import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class SearchablePdfService {
  Future<Uint8List> create({
    required List<Uint8List> pageImages,
    required List<RecognizedText> recognition,
  }) async {
    if (pageImages.isEmpty || pageImages.length != recognition.length) {
      throw ArgumentError('Each page image must have a matching OCR result.');
    }
    final document = pw.Document();
    for (var index = 0; index < pageImages.length; index++) {
      final bytes = pageImages[index];
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        throw FormatException('Could not decode rendered page ${index + 1}.');
      }
      if (decoded.width * decoded.height > 40000000) {
        throw FormatException('Page ${index + 1} is too large to process safely.');
      }
      final pageWidth = decoded.width.toDouble();
      final pageHeight = decoded.height.toDouble();
      final pageImage = pw.MemoryImage(bytes);
      final overlays = <pw.Widget>[];
      for (final block in recognition[index].blocks) {
        final rect = block.boundingBox;
        if (block.text.trim().isEmpty || rect.width <= 0 || rect.height <= 0) {
          continue;
        }
        overlays.add(
          pw.Positioned(
            left: rect.left.clamp(0, pageWidth).toDouble(),
            top: rect.top.clamp(0, pageHeight).toDouble(),
            child: pw.SizedBox(
              width: rect.width.clamp(1, pageWidth).toDouble(),
              height: rect.height.clamp(1, pageHeight).toDouble(),
              child: pw.Opacity(
                opacity: 0.01,
                child: pw.Text(
                  block.text,
                  style: pw.TextStyle(
                    fontSize: (rect.height * 0.72).clamp(4, 72).toDouble(),
                    color: PdfColor(1, 1, 1, 0.01),
                  ),
                ),
              ),
            ),
          ),
        );
      }
      document.addPage(
        pw.Page(
          pageFormat: PdfPageFormat(pageWidth, pageHeight),
          margin: pw.EdgeInsets.zero,
          build: (_) => pw.Stack(
            children: [
              pw.Positioned.fill(child: pw.Image(pageImage, fit: pw.BoxFit.fill)),
              ...overlays,
            ],
          ),
        ),
      );
    }
    return Uint8List.fromList(await document.save());
  }
}
