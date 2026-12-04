import 'dart:typed_data';

import 'package:pdf_document/pdf_document.dart' as document;
import 'package:pdf_manipulator/pdf_manipulator.dart';

class PdfToolsService {
  final Pdf _engine = Pdf();

  Uint8List merge(List<Uint8List> inputs) {
    if (inputs.length < 2) {
      throw ArgumentError('Choose at least two PDF files to merge.');
    }
    return document.PdfMerger.merge(inputs);
  }

  List<Uint8List> split(Uint8List source, String pageRanges) {
    return document.PdfSplitter.splitExpression(source, pageRanges);
  }

  Uint8List compress(Uint8List source) {
    final result = document.PdfCompressor.optimize(
      document.PdfDocument.open(source),
    );
    return result.bytes;
  }

  Future<Uint8List> rotate(Uint8List source, {required bool clockwise}) {
    return _rewrite(
      source,
      (editor) => editor.rotatePages(
        by: clockwise ? PdfRotation.r90 : PdfRotation.r270,
      ),
    );
  }

  Future<Uint8List> reorder(Uint8List source, List<int> pageOrder) {
    return _rewrite(
      source,
      (editor) => editor.reorderPages(PdfPageOrder(pageOrder)),
    );
  }

  Future<Uint8List> addPageNumbers(Uint8List source) {
    return _rewrite(source, (editor) async {
      final count = await editor.pageCount();
      for (var page = 0; page < count; page++) {
        await editor.addWatermark(
          '${page + 1} / $count',
          pages: PdfPages.single(page),
          style: const PdfWatermarkStyle(
            fontSize: 10,
            opacity: 0.8,
          ),
          position: const PdfWatermarkPosition.corner(PdfCorner.bottomRight),
        );
      }
    });
  }

  Future<Uint8List> watermark(Uint8List source, String text) {
    return _rewrite(
      source,
      (editor) => editor.addWatermark(text),
    );
  }

  Future<Uint8List> addPageNote(
    Uint8List source, {
    required int pageNumber,
    required int pageCount,
    required String note,
  }) {
    if (pageNumber < 1 || pageNumber > pageCount) {
      throw RangeError.range(pageNumber, 1, pageCount, 'pageNumber');
    }
    final trimmedNote = note.trim();
    if (trimmedNote.isEmpty) {
      throw ArgumentError('Enter some note text.');
    }
    final selectedCorner = switch (corner) {
      'topLeft' => PdfCorner.topLeft,
      'topRight' => PdfCorner.topRight,
      'bottomLeft' => PdfCorner.bottomLeft,
      _ => PdfCorner.bottomRight,
    };
    return _rewrite(
      source,
      (editor) => editor.addWatermark(
        trimmedNote,
        pages: PdfPages.single(pageNumber - 1),
        style: const PdfWatermarkStyle(fontSize: 12, opacity: 1),
        position: PdfWatermarkPosition.corner(selectedCorner),
      ),
    );
  }

  Future<Uint8List> _rewrite(
    Uint8List source,
    Future<void> Function(PdfEditor editor) edit,
  ) async {
    final output = MemorySink();
    await _engine.rewrite(
      PdfInput(MemorySource(source)),
      output,
      edit,
    );
    return output.takeBytes();
  }

  Future<List<Uint8List>> renderPages(Uint8List source) async {
    final sinks = <int, MemorySink>{};
    await _engine.read(
      PdfInput(MemorySource(source)),
      (document) async {
        await document.render((page) {
          final sink = MemorySink();
          sinks[page.page] = sink;
          return sink;
        });
      },
    );
    final pages = sinks.keys.toList()..sort();
    return pages.map((page) => sinks[page]!.takeBytes()).toList();
  }

  Future<void> dispose() => _engine.dispose();
}
