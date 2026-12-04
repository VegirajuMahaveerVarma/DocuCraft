import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  Future<String> recognizeImagePath(String path) async {
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(path));
      return result.text.trim();
    } finally {
      await recognizer.close();
    }
  }

  Future<String> recognizeImageBytes(Uint8List bytes) async {
    if (bytes.isEmpty) throw ArgumentError('Image data cannot be empty.');
    final file = File(
      '${Directory.systemTemp.path}/docucraft_ocr_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    try {
      await file.writeAsBytes(bytes, flush: true);
      return await recognizeImagePath(file.path);
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  Future<String> recognizeImages(Iterable<Uint8List> images) async {
    final results = <String>[];
    var page = 0;
    for (final image in images) {
      page++;
      final text = await recognizeImageBytes(image);
      results.add('--- Page $page ---\n${text.isEmpty ? '[No text detected]' : text}');
    }
    return results.join('\n\n');
  }
}
