import 'dart:io';
import 'dart:typed_data';

import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

class OcrService {
  Future<RecognizedText> recognizeImageDetailedBytes(Uint8List bytes, {TextRecognitionScript script = TextRecognitionScript.latin}) async {
    if (bytes.isEmpty) throw ArgumentError('Image data cannot be empty.');
    final file = File('${Directory.systemTemp.path}/docucraft_ocr_detail_${DateTime.now().microsecondsSinceEpoch}.png');
    final recognizer = TextRecognizer(script: script);
    try {
      await file.writeAsBytes(bytes, flush: true);
      return await recognizer.processImage(InputImage.fromFilePath(file.path));
    } finally {
      await recognizer.close();
      if (await file.exists()) await file.delete();
    }
  }

  Future<String> recognizeImagePath(
    String path, {
    TextRecognitionScript script = TextRecognitionScript.latin,
  }) async {
    final recognizer = TextRecognizer(script: script);
    try {
      final result = await recognizer.processImage(InputImage.fromFilePath(path));
      return result.text.trim();
    } finally {
      await recognizer.close();
    }
  }

  Future<String> recognizeImageBytes(
    Uint8List bytes, {
    TextRecognitionScript script = TextRecognitionScript.latin,
  }) async {
    if (bytes.isEmpty) throw ArgumentError('Image data cannot be empty.');
    final file = File(
      '${Directory.systemTemp.path}/docucraft_ocr_${DateTime.now().microsecondsSinceEpoch}.png',
    );
    try {
      await file.writeAsBytes(bytes, flush: true);
      return await recognizeImagePath(file.path, script: script);
    } finally {
      if (await file.exists()) await file.delete();
    }
  }

  Future<String> recognizeImages(
    Iterable<Uint8List> images, {
    TextRecognitionScript script = TextRecognitionScript.latin,
  }) async {
    final results = <String>[];
    var page = 0;
    for (final image in images) {
      page++;
      final text = await recognizeImageBytes(image, script: script);
      results.add('--- Page $page ---\n${text.isEmpty ? '[No text detected]' : text}');
    }
    return results.join('\n\n');
  }
}
