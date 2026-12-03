import 'dart:typed_data';

import 'package:pdf_document/pdf_document.dart';

class PdfToolsService {
  Uint8List merge(List<Uint8List> documents) {
    if (documents.length < 2) {
      throw ArgumentError('Choose at least two PDF files to merge.');
    }
    return PdfMerger.merge(documents);
  }

  List<Uint8List> split(Uint8List source, String pageRanges) {
    final document = PdfDocument.open(source);
    final ranges = PdfSplitter.parseRanges(
      pageRanges,
      pageCount: document.pageCount,
    );
    return document.extractPageRanges(ranges);
  }

  Uint8List compress(Uint8List source) {
    final document = PdfDocument.open(source);
    return PdfCompressor.optimize(document).bytes;
  }
}
