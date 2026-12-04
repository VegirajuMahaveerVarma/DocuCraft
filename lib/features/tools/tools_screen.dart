import 'dart:convert';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart' as pdfgen;
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_document/pdf_document.dart' as documentPdf;
import 'package:image/image.dart' as img;
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';

import '../../app/theme/app_colors.dart';
import '../documents/data/local_document_store.dart';
import 'data/pdf_tools_service.dart';
import 'data/ocr_service.dart';
import 'data/image_edit_service.dart';
import 'data/searchable_pdf_service.dart';

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  final LocalDocumentStore _store = LocalDocumentStore();
  final PdfToolsService _pdfTools = PdfToolsService();
  final OcrService _ocr = OcrService();
  final ImageEditService _imageEditor = ImageEditService();
  final SearchablePdfService _searchablePdf = SearchablePdfService();
  String? _working;

  bool get _busy => _working != null;

  @override
  void dispose() {
    _pdfTools.dispose();
    super.dispose();
  }

  Future<List<PlatformFile>> _pickPdfs() async {
    return FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
  }

  Future<void> _createPdfFromImages() async {
    await _run('Creating PDF', () async {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp'],
      );
      if (selection.isEmpty) return;
      final pdf = pw.Document();
      for (final selected in selection) {
        final Uint8List bytes = await selected.readAsBytes();
        if (bytes.isEmpty) throw StateError('Could not read ${selected.name}.');
        final image = pw.MemoryImage(bytes);
        pdf.addPage(
          pw.Page(
            pageFormat: pdfgen.PdfPageFormat.a4,
            margin: const pw.EdgeInsets.all(24),
            build: (_) => pw.Center(child: pw.Image(image, fit: pw.BoxFit.contain)),
          ),
        );
      }
      final name = 'Images_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(await pdf.save(), name);
      _success('Created $name in Documents.');
    });
  }

  Future<void> _mergePdfs() async {
    await _run('Merging PDFs', () async {
      final files = await _pickPdfs();
      if (files.length < 2) {
        if (files.isNotEmpty) _success('Select at least two PDF files to merge.');
        return;
      }
      final inputs = <Uint8List>[];
      for (final file in files) {
        inputs.add(await file.readAsBytes());
      }
      final merged = _pdfTools.merge(inputs);
      final name = 'Merged_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(merged, name);
      _success('Merged ${files.length} PDFs into $name.');
    });
  }

  Future<void> _splitPdf() async {
    await _run('Splitting PDF', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final document = documentPdf.PdfDocument.open(source);
      final pageCount = document.pageCount;
      final controller = TextEditingController(text: '1-$pageCount');
      final expression = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Split PDF'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('This PDF has $pageCount pages. Enter page ranges; each comma-separated range becomes a separate PDF.'),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                autofocus: true,
                decoration: const InputDecoration(
                  labelText: 'Page ranges',
                  hintText: '1-3, 4, 5-8',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Text('Example: 1-3, 5 creates two files.', style: Theme.of(dialogContext).textTheme.bodySmall),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Split')),
          ],
        ),
      );
      controller.dispose();
      if (expression == null || expression.isEmpty) return;
      final parts = _pdfTools.split(source, expression);
      for (var i = 0; i < parts.length; i++) {
        final name = 'Split_${DateTime.now().millisecondsSinceEpoch}_${i + 1}.pdf';
        await _store.saveGeneratedPdf(parts[i], name);
      }
      _success('Created ${parts.length} PDF files in Documents.');
    });
  }

  Future<void> _compressPdf() async {
    await _run('Optimizing PDF', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final compressed = _pdfTools.compress(source);
      final name = 'Optimized_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(compressed, name);
      final saved = source.length - compressed.length;
      final message = saved > 0
          ? 'Saved $name — reduced by ${(saved / source.length * 100).toStringAsFixed(1)}%.'
          : 'Saved $name. The PDF was already optimized; its size did not increase.';
      _success(message);
    });
  }

  Future<void> _rotatePdf() async {
    await _run('Rotating PDF', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final direction = await showModalBottomSheet<bool>(
        context: context,
        builder: (context) => SafeArea(
          child: Wrap(children: [
            ListTile(
              leading: const Icon(Icons.rotate_right_rounded),
              title: const Text('Rotate clockwise'),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.rotate_left_rounded),
              title: const Text('Rotate counter-clockwise'),
              onTap: () => Navigator.pop(context, false),
            ),
          ]),
        ),
      );
      if (direction == null) return;
      final bytes = await files.first.readAsBytes();
      final rotated = await _pdfTools.rotate(bytes, clockwise: direction);
      final name = 'Rotated_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(rotated, name);
      _success('Saved rotated copy as $name.');
    });
  }

  Future<void> _reorderPdf() async {
    await _run('Reordering pages', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final info = documentPdf.PdfDocument.open(source);
      final pageCount = info.pageCount;
      final controller = TextEditingController(
        text: List.generate(pageCount, (i) => '${i + 1}').join(', '),
      );
      final expression = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Reorder pages'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Enter all $pageCount page numbers in the order you want. Each page must appear exactly once.'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'New page order',
                  hintText: '3, 1, 2',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Apply order')),
          ],
        ),
      );
      controller.dispose();
      if (expression == null) return;
      final order = expression
          .split(',')
          .map((part) => int.parse(part.trim()) - 1)
          .toList();
      if (order.length != pageCount ||
          order.toSet().length != pageCount ||
          order.any((page) => page < 0 || page >= pageCount)) {
        throw FormatException('Enter every page number from 1 to $pageCount exactly once.');
      }
      final reordered = await _pdfTools.reorder(source, order);
      final name = 'Reordered_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(reordered, name);
      _success('Saved reordered copy as $name.');
    });
  }

  Future<void> _deletePdfPages() async {
    await _run('Removing PDF pages', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final pageCount = documentPdf.PdfDocument.open(source).pageCount;
      if (pageCount <= 1) {
        _success('This PDF has only one page. At least one page must remain.');
        return;
      }
      final controller = TextEditingController();
      final expression = await showDialog<String>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Delete pages'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('This PDF has $pageCount pages. Enter the page numbers to remove.'),
              const SizedBox(height: 12),
              TextField(
                controller: controller,
                autofocus: true,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Pages to delete',
                  hintText: '2, 4-6',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 8),
              Text('Use commas and ranges, for example 2, 4-6.', style: Theme.of(dialogContext).textTheme.bodySmall),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, controller.text.trim()), child: const Text('Delete pages')),
          ],
        ),
      );
      controller.dispose();
      if (expression == null || expression.isEmpty) return;

      final removed = <int>{};
      for (final token in expression.split(',')) {
        final part = token.trim();
        final range = RegExp(r'^(\\d+)(?:\\s*-\\s*(\\d+))?
    await _run('Adding watermark', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final controller = TextEditingController(text: 'DocuCraft');
      final text = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Add watermark'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 48,
            decoration: const InputDecoration(
              labelText: 'Watermark text',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Add watermark')),
          ],
        ),
      );
      controller.dispose();
      if (text == null || text.isEmpty) return;
      final source = await files.first.readAsBytes();
      final marked = await _pdfTools.watermark(source, text);
      final name = 'Watermarked_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(marked, name);
      _success('Saved watermarked copy as $name.');
    });
  }

  Future<void> _addPageNote() async {
    await _run('Adding page note', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final info = documentPdf.PdfDocument.open(source);
      final pageCount = info.pageCount;
      final pageController = TextEditingController(text: '1');
      final noteController = TextEditingController();
      final input = await showDialog<({int page, String note})>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Add page note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Add a note to one page of this $pageCount-page PDF. The note is stamped at the bottom-right.'),
              const SizedBox(height: 12),
              TextField(
                controller: pageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Page number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                autofocus: true,
                maxLength: 120,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note text',
                  hintText: 'Reviewed, approved, follow up…',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final page = int.tryParse(pageController.text.trim());
                final note = noteController.text.trim();
                if (page == null || page < 1 || page > pageCount || note.isEmpty) return;
                Navigator.pop(dialogContext, (page: page, note: note));
              },
              child: const Text('Add note'),
            ),
          ],
        ),
      );
      pageController.dispose();
      noteController.dispose();
      if (input == null) return;
      final annotated = await _pdfTools.addPageNote(
        source,
        pageNumber: input.page,
        pageCount: pageCount,
        note: input.note,
      );
      final name = 'Annotated_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(annotated, name);
      _success('Saved annotated copy as $name. Original kept unchanged.');
    });
  }

  Future<void> _numberPdfPages() async {
    await _run('Adding page numbers', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final numbered = await _pdfTools.addPageNumbers(source);
      final name = 'Numbered_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(numbered, name);
      _success('Added page numbers and saved $name.');
    });
  }

  Future<void> _exportPdfImages() async {
    await _run('Exporting PDF pages', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final pages = await _pdfTools.renderPages(source);
      for (var i = 0; i < pages.length; i++) {
        final name = 'PDF_Page_${DateTime.now().millisecondsSinceEpoch}_${i + 1}';
        await _store.saveGeneratedFile(pages[i], name, extension: 'png');
      }
      _success('Exported ${pages.length} pages as PNG images to Documents.');
    });
  }

  Future<void> _createSearchablePdf() async {
    await _run('Creating searchable PDF', () async {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (selection.isEmpty) return;
      final file = selection.first;
      final extension = file.extension?.toLowerCase() ?? '';
      final List<Uint8List> pages;
      if (extension == 'pdf') {
        final source = await file.readAsBytes();
        final pageCount = documentPdf.PdfDocument.open(source).pageCount;
        if (pageCount > 50) {
          _success('Searchable PDF creation is limited to 50 pages per operation to protect device memory.');
          return;
        }
        pages = await _pdfTools.renderPages(source);
      } else {
        pages = [await file.readAsBytes()];
      }
      if (pages.isEmpty) throw StateError('No pages could be rendered.');
      final results = <RecognizedText>[];
      for (var index = 0; index < pages.length; index++) {
        results.add(await _ocr.recognizeImageDetailedBytes(pages[index]));
      }
      if (results.every((result) => result.text.trim().isEmpty)) {
        _success('No readable text was detected. Try a clearer scan.');
        return;
      }
      final output = await _searchablePdf.create(
        pageImages: pages,
        recognition: results,
      );
      final name = 'Searchable_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(output, name);
      _success('Created searchable PDF $name. Original kept unchanged.');
    });
  }

  Future<void> _extractText() async {
    await _run('Extracting text', () async {
      final script = await showDialog<TextRecognitionScript>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Choose OCR script'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in <(String, TextRecognitionScript)>[
                ('English and Latin scripts', TextRecognitionScript.latin),
                ('Hindi and Devanagari', TextRecognitionScript.devanagiri),
                ('Chinese', TextRecognitionScript.chinese),
                ('Japanese', TextRecognitionScript.japanese),
                ('Korean', TextRecognitionScript.korean),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option.$1),
                  onTap: () => Navigator.pop(dialogContext, option.$2),
                ),
            ],
          ),
        ),
      );
      if (script == null) return;
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (selection.isEmpty) return;
      final file = selection.first;
      final extension = file.extension?.toLowerCase() ?? '';
      final String extracted;
      if (extension == 'pdf') {
        final pages = await _pdfTools.renderPages(await file.readAsBytes());
        if (pages.isEmpty) throw StateError('No pages could be read from this PDF.');
        extracted = await _ocr.recognizeImages(pages, script: script);
      } else {
        final path = file.path;
        extracted = path != null
            ? await _ocr.recognizeImagePath(path, script: script)
            : await _ocr.recognizeImageBytes(await file.readAsBytes(), script: script);
      }
      if (extracted.trim().isEmpty) {
        _success('No readable text was detected. Try a clearer image or scan.');
        return;
      }
      final saved = await _store.saveGeneratedFile(
        utf8.encode(extracted),
        'OCR_${DateTime.now().millisecondsSinceEpoch}',
        extension: 'txt',
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Extracted text'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(extracted),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: extracted));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                _success('Text copied to clipboard.');
              },
              child: const Text('Copy text'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      _success('Extracted text saved as ${saved.name}.');
    });
  }

  Future<void> _editImage() async {
    await _run('Editing image', () async {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'bmp'],
      );
      if (selection.isEmpty) return;
      final original = await selection.first.readAsBytes();
      if (original.isEmpty) throw StateError('The selected image is empty.');

      var turns = 0;
      var straighten = 0.0;
      var gray = false;
      var blackWhite = false;
      var crop = false;
      var brightness = 1.0;
      var contrast = 1.0;
      final decoded = img.decodeImage(original);
      if (decoded == null) throw FormatException('Unsupported image format.');
      var resizeWidth = decoded.width;
      var preview = _imageEditor.edit(original);
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setEditorState) {
            void refresh() {
              preview = _imageEditor.edit(
                original,
                quarterTurns: turns,
                straightenDegrees: straighten,
                grayscale: gray,
                blackAndWhite: blackWhite,
                brightness: brightness,
                contrast: contrast,
                cropCenter: crop,
                resizeWidth: resizeWidth == decoded.width ? null : resizeWidth,
              );
            }

            return AlertDialog(
              title: const Text('Image editor'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 220,
                        width: double.infinity,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Image.memory(preview, fit: BoxFit.contain),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => setEditorState(() {
                              turns = (turns + 1) % 4;
                              refresh();
                            }),
                            icon: const Icon(Icons.rotate_right),
                            label: const Text('Rotate 90°'),
                          ),
                          FilterChip(
                            label: const Text('Grayscale'),
                            selected: gray,
                            onSelected: (value) => setEditorState(() {
                              gray = value;
                              if (value) blackWhite = false;
                              refresh();
                            }),
                          ),
                          FilterChip(
                            label: const Text('B&W scan'),
                            selected: blackWhite,
                            onSelected: (value) => setEditorState(() {
                              blackWhite = value;
                              if (value) gray = false;
                              refresh();
                            }),
                          ),
                          FilterChip(
                            label: const Text('Center crop'),
                            selected: crop,
                            onSelected: (value) => setEditorState(() {
                              crop = value;
                              refresh();
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('Straighten · ${straighten.toStringAsFixed(1)}°'),
                      Slider(
                        value: straighten,
                        min: -5,
                        max: 5,
                        divisions: 20,
                        onChanged: (value) => setEditorState(() {
                          straighten = value;
                          refresh();
                        }),
                      ),
                      Text('Brightness · ${brightness.toStringAsFixed(2)}×'),
                      Slider(
                        value: brightness,
                        min: 0.5,
                        max: 1.5,
                        onChanged: (value) => setEditorState(() {
                          brightness = value;
                          refresh();
                        }),
                      ),
                      Text('Contrast · ${contrast.toStringAsFixed(2)}×'),
                      Slider(
                        value: contrast,
                        min: 0.5,
                        max: 1.5,
                        onChanged: (value) => setEditorState(() {
                          contrast = value;
                          refresh();
                        }),
                      ),
                      Text('Output width · $resizeWidth px'),
                      Slider(
                        value: resizeWidth.toDouble().clamp(256, 3000),
                        min: 256,
                        max: 3000,
                        onChanged: (value) => setEditorState(() {
                          resizeWidth = value.round();
                          refresh();
                        }),
                      ),
                      TextButton(
                        onPressed: () => setEditorState(() {
                          turns = 0;
                          straighten = 0;
                          gray = false;
                          blackWhite = false;
                          crop = false;
                          brightness = 1;
                          contrast = 1;
                          resizeWidth = decoded.width;
                          refresh();
                        }),
                        child: const Text('Reset edits'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save copy'),
                ),
              ],
            );
          },
        ),
      );
      if (saved != true) return;
      final output = _imageEditor.edit(
        original,
        quarterTurns: turns,
        straightenDegrees: straighten,
        grayscale: gray,
        blackAndWhite: blackWhite,
        brightness: brightness,
        contrast: contrast,
        cropCenter: crop,
        resizeWidth: resizeWidth == decoded.width ? null : resizeWidth,
      );
      final name = 'Edited_${DateTime.now().millisecondsSinceEpoch}';
      final document = await _store.saveGeneratedFile(
        output,
        name,
        extension: 'png',
      );
      _success('Saved edited copy as ${document.name}. Original kept unchanged.');
    });
  }

  Future<void> _run(String label, Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _working = label);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  void _success(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            sliver: SliverList.list(children: [
              Text('Tools', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8)),
              const SizedBox(height: 6),
              Text('Useful document tools in one place.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.mutedInk)),
              if (_busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                const SizedBox(height: 6),
                Text('$_working…', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
              ],
              const SizedBox(height: 26),
              _ToolSection(title: 'Convert', tools: [
                _ToolData('Image editor', Icons.tune_rounded, 'Rotate, crop, adjust and export a copy', _editImage),
                _ToolData('Images to PDF', Icons.picture_as_pdf_outlined, 'Create a PDF from images', _createPdfFromImages),
                _ToolData('PDF to images', Icons.image_outlined, 'Export every page as PNG', _exportPdfImages),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Organize', tools: [
                _ToolData('Merge PDF', Icons.call_merge_rounded, 'Combine PDFs without rasterizing pages', _mergePdfs),
                _ToolData('Split PDF', Icons.call_split_rounded, 'Extract page ranges into separate PDFs', _splitPdf),
                _ToolData('Rotate pages', Icons.rotate_right_rounded, 'Rotate every page clockwise or counter-clockwise', _rotatePdf),
                _ToolData('Reorder pages', Icons.reorder_rounded, 'Set a custom page sequence', _reorderPdf),
                _ToolData('Delete pages', Icons.delete_sweep_outlined, 'Remove selected pages and keep the rest', _deletePdfPages),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Optimize', tools: [
                _ToolData('Compress PDF', Icons.compress_rounded, 'Lossless PDF optimization', _compressPdf),
                _ToolData('Add watermark', Icons.branding_watermark_outlined, 'Stamp text across every page', _watermarkPdf),
                _ToolData('Add page note', Icons.sticky_note_2_outlined, 'Stamp a note on a selected page', _addPageNote),
                _ToolData('Add page numbers', Icons.format_list_numbered_rounded, 'Number every page automatically', _numberPdfPages),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Read & secure', tools: [
                _ToolData('Extract text (OCR)', Icons.text_snippet_outlined, 'Recognize text in images and PDF pages', _extractText),
                _ToolData('Searchable PDF', Icons.manage_search_rounded, 'Keep scanned pages and add a selectable OCR text layer', _createSearchablePdf),
                _ToolData('Protect PDF', Icons.lock_outline_rounded, 'Add a password to a PDF'),
                _ToolData('Sign PDF', Icons.draw_outlined, 'Add a signature to a document'),
              ]),
              const SizedBox(height: 18),
              Text('PDF merge, split, rotate, reorder, watermark, page numbering, export and lossless optimization run on-device. Originals are kept unchanged.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _ToolData {
  const _ToolData(this.title, this.icon, this.description, [this.onTap]);
  final String title;
  final IconData icon;
  final String description;
  final VoidCallback? onTap;
}

class _ToolSection extends StatelessWidget {
  const _ToolSection({required this.title, required this.tools});
  final String title;
  final List<_ToolData> tools;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ...tools.map((tool) => Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: tool.onTap,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(color: AppColors.scanTint, borderRadius: BorderRadius.circular(13)),
                    child: Icon(tool.icon, color: AppColors.primary),
                  ),
                  const SizedBox(width: 13),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tool.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(tool.description, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
                  ])),
                  Icon(tool.onTap == null ? Icons.lock_outline_rounded : Icons.chevron_right_rounded, color: AppColors.mutedInk),
                ]),
              ),
            ),
          ),
        )),
      ],
    );
  }
}
).firstMatch(part);
        if (range == null) throw FormatException('Invalid page range: $part');
        final start = int.parse(range.group(1)!);
        final end = int.parse(range.group(2) ?? range.group(1)!);
        if (start < 1 || end > pageCount || start > end) {
          throw FormatException('Page range $part must be between 1 and $pageCount.');
        }
        for (var page = start; page <= end; page++) {
          removed.add(page - 1);
        }
      }
      if (removed.isEmpty) return;
      if (removed.length >= pageCount) {
        throw StateError('You cannot delete every page. At least one page must remain.');
      }
      final order = List.generate(pageCount, (index) => index)
          .where((index) => !removed.contains(index))
          .toList();
      final output = await _pdfTools.reorder(source, order);
      final name = 'Pages_Removed_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(output, name);
      _success('Removed ${removed.length} page(s). Saved $name; original kept unchanged.');
    });
  }

  Future<void> _watermarkPdf() async {
    await _run('Adding watermark', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final controller = TextEditingController(text: 'DocuCraft');
      final text = await showDialog<String>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Add watermark'),
          content: TextField(
            controller: controller,
            autofocus: true,
            maxLength: 48,
            decoration: const InputDecoration(
              labelText: 'Watermark text',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
            FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Add watermark')),
          ],
        ),
      );
      controller.dispose();
      if (text == null || text.isEmpty) return;
      final source = await files.first.readAsBytes();
      final marked = await _pdfTools.watermark(source, text);
      final name = 'Watermarked_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(marked, name);
      _success('Saved watermarked copy as $name.');
    });
  }

  Future<void> _addPageNote() async {
    await _run('Adding page note', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final info = documentPdf.PdfDocument.open(source);
      final pageCount = info.pageCount;
      final pageController = TextEditingController(text: '1');
      final noteController = TextEditingController();
      final input = await showDialog<({int page, String note})>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Add page note'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Add a note to one page of this $pageCount-page PDF. The note is stamped at the bottom-right.'),
              const SizedBox(height: 12),
              TextField(
                controller: pageController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Page number',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: noteController,
                autofocus: true,
                maxLength: 120,
                maxLines: 2,
                decoration: const InputDecoration(
                  labelText: 'Note text',
                  hintText: 'Reviewed, approved, follow up…',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                final page = int.tryParse(pageController.text.trim());
                final note = noteController.text.trim();
                if (page == null || page < 1 || page > pageCount || note.isEmpty) return;
                Navigator.pop(dialogContext, (page: page, note: note));
              },
              child: const Text('Add note'),
            ),
          ],
        ),
      );
      pageController.dispose();
      noteController.dispose();
      if (input == null) return;
      final annotated = await _pdfTools.addPageNote(
        source,
        pageNumber: input.page,
        pageCount: pageCount,
        note: input.note,
      );
      final name = 'Annotated_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(annotated, name);
      _success('Saved annotated copy as $name. Original kept unchanged.');
    });
  }

  Future<void> _numberPdfPages() async {
    await _run('Adding page numbers', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final numbered = await _pdfTools.addPageNumbers(source);
      final name = 'Numbered_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(numbered, name);
      _success('Added page numbers and saved $name.');
    });
  }

  Future<void> _exportPdfImages() async {
    await _run('Exporting PDF pages', () async {
      final files = await _pickPdfs();
      if (files.isEmpty) return;
      final source = await files.first.readAsBytes();
      final pages = await _pdfTools.renderPages(source);
      for (var i = 0; i < pages.length; i++) {
        final name = 'PDF_Page_${DateTime.now().millisecondsSinceEpoch}_${i + 1}';
        await _store.saveGeneratedFile(pages[i], name, extension: 'png');
      }
      _success('Exported ${pages.length} pages as PNG images to Documents.');
    });
  }

  Future<void> _createSearchablePdf() async {
    await _run('Creating searchable PDF', () async {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (selection.isEmpty) return;
      final file = selection.first;
      final extension = file.extension?.toLowerCase() ?? '';
      final List<Uint8List> pages;
      if (extension == 'pdf') {
        final source = await file.readAsBytes();
        final pageCount = documentPdf.PdfDocument.open(source).pageCount;
        if (pageCount > 50) {
          _success('Searchable PDF creation is limited to 50 pages per operation to protect device memory.');
          return;
        }
        pages = await _pdfTools.renderPages(source);
      } else {
        pages = [await file.readAsBytes()];
      }
      if (pages.isEmpty) throw StateError('No pages could be rendered.');
      final results = <RecognizedText>[];
      for (var index = 0; index < pages.length; index++) {
        results.add(await _ocr.recognizeImageDetailedBytes(pages[index]));
      }
      if (results.every((result) => result.text.trim().isEmpty)) {
        _success('No readable text was detected. Try a clearer scan.');
        return;
      }
      final output = await _searchablePdf.create(
        pageImages: pages,
        recognition: results,
      );
      final name = 'Searchable_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(output, name);
      _success('Created searchable PDF $name. Original kept unchanged.');
    });
  }

  Future<void> _extractText() async {
    await _run('Extracting text', () async {
      final script = await showDialog<TextRecognitionScript>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Choose OCR script'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final option in <(String, TextRecognitionScript)>[
                ('English and Latin scripts', TextRecognitionScript.latin),
                ('Hindi and Devanagari', TextRecognitionScript.devanagiri),
                ('Chinese', TextRecognitionScript.chinese),
                ('Japanese', TextRecognitionScript.japanese),
                ('Korean', TextRecognitionScript.korean),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(option.$1),
                  onTap: () => Navigator.pop(dialogContext, option.$2),
                ),
            ],
          ),
        ),
      );
      if (script == null) return;
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg', 'webp'],
      );
      if (selection.isEmpty) return;
      final file = selection.first;
      final extension = file.extension?.toLowerCase() ?? '';
      final String extracted;
      if (extension == 'pdf') {
        final pages = await _pdfTools.renderPages(await file.readAsBytes());
        if (pages.isEmpty) throw StateError('No pages could be read from this PDF.');
        extracted = await _ocr.recognizeImages(pages, script: script);
      } else {
        final path = file.path;
        extracted = path != null
            ? await _ocr.recognizeImagePath(path, script: script)
            : await _ocr.recognizeImageBytes(await file.readAsBytes(), script: script);
      }
      if (extracted.trim().isEmpty) {
        _success('No readable text was detected. Try a clearer image or scan.');
        return;
      }
      final saved = await _store.saveGeneratedFile(
        utf8.encode(extracted),
        'OCR_${DateTime.now().millisecondsSinceEpoch}',
        extension: 'txt',
      );
      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Extracted text'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(extracted),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: extracted));
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                _success('Text copied to clipboard.');
              },
              child: const Text('Copy text'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Done'),
            ),
          ],
        ),
      );
      _success('Extracted text saved as ${saved.name}.');
    });
  }

  Future<void> _editImage() async {
    await _run('Editing image', () async {
      final selection = await FilePicker.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['jpg', 'jpeg', 'png', 'webp', 'bmp'],
      );
      if (selection.isEmpty) return;
      final original = await selection.first.readAsBytes();
      if (original.isEmpty) throw StateError('The selected image is empty.');

      var turns = 0;
      var straighten = 0.0;
      var gray = false;
      var blackWhite = false;
      var crop = false;
      var brightness = 1.0;
      var contrast = 1.0;
      final decoded = img.decodeImage(original);
      if (decoded == null) throw FormatException('Unsupported image format.');
      var resizeWidth = decoded.width;
      var preview = _imageEditor.edit(original);
      final saved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (context, setEditorState) {
            void refresh() {
              preview = _imageEditor.edit(
                original,
                quarterTurns: turns,
                straightenDegrees: straighten,
                grayscale: gray,
                blackAndWhite: blackWhite,
                brightness: brightness,
                contrast: contrast,
                cropCenter: crop,
                resizeWidth: resizeWidth == decoded.width ? null : resizeWidth,
              );
            }

            return AlertDialog(
              title: const Text('Image editor'),
              content: SizedBox(
                width: 420,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        height: 220,
                        width: double.infinity,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Image.memory(preview, fit: BoxFit.contain),
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => setEditorState(() {
                              turns = (turns + 1) % 4;
                              refresh();
                            }),
                            icon: const Icon(Icons.rotate_right),
                            label: const Text('Rotate 90°'),
                          ),
                          FilterChip(
                            label: const Text('Grayscale'),
                            selected: gray,
                            onSelected: (value) => setEditorState(() {
                              gray = value;
                              if (value) blackWhite = false;
                              refresh();
                            }),
                          ),
                          FilterChip(
                            label: const Text('B&W scan'),
                            selected: blackWhite,
                            onSelected: (value) => setEditorState(() {
                              blackWhite = value;
                              if (value) gray = false;
                              refresh();
                            }),
                          ),
                          FilterChip(
                            label: const Text('Center crop'),
                            selected: crop,
                            onSelected: (value) => setEditorState(() {
                              crop = value;
                              refresh();
                            }),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text('Straighten · ${straighten.toStringAsFixed(1)}°'),
                      Slider(
                        value: straighten,
                        min: -5,
                        max: 5,
                        divisions: 20,
                        onChanged: (value) => setEditorState(() {
                          straighten = value;
                          refresh();
                        }),
                      ),
                      Text('Brightness · ${brightness.toStringAsFixed(2)}×'),
                      Slider(
                        value: brightness,
                        min: 0.5,
                        max: 1.5,
                        onChanged: (value) => setEditorState(() {
                          brightness = value;
                          refresh();
                        }),
                      ),
                      Text('Contrast · ${contrast.toStringAsFixed(2)}×'),
                      Slider(
                        value: contrast,
                        min: 0.5,
                        max: 1.5,
                        onChanged: (value) => setEditorState(() {
                          contrast = value;
                          refresh();
                        }),
                      ),
                      Text('Output width · $resizeWidth px'),
                      Slider(
                        value: resizeWidth.toDouble().clamp(256, 3000),
                        min: 256,
                        max: 3000,
                        onChanged: (value) => setEditorState(() {
                          resizeWidth = value.round();
                          refresh();
                        }),
                      ),
                      TextButton(
                        onPressed: () => setEditorState(() {
                          turns = 0;
                          straighten = 0;
                          gray = false;
                          blackWhite = false;
                          crop = false;
                          brightness = 1;
                          contrast = 1;
                          resizeWidth = decoded.width;
                          refresh();
                        }),
                        child: const Text('Reset edits'),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  icon: const Icon(Icons.save_outlined),
                  label: const Text('Save copy'),
                ),
              ],
            );
          },
        ),
      );
      if (saved != true) return;
      final output = _imageEditor.edit(
        original,
        quarterTurns: turns,
        straightenDegrees: straighten,
        grayscale: gray,
        blackAndWhite: blackWhite,
        brightness: brightness,
        contrast: contrast,
        cropCenter: crop,
        resizeWidth: resizeWidth == decoded.width ? null : resizeWidth,
      );
      final name = 'Edited_${DateTime.now().millisecondsSinceEpoch}';
      final document = await _store.saveGeneratedFile(
        output,
        name,
        extension: 'png',
      );
      _success('Saved edited copy as ${document.name}. Original kept unchanged.');
    });
  }

  Future<void> _run(String label, Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _working = label);
    try {
      await action();
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('$label failed: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _working = null);
    }
  }

  void _success(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: CustomScrollView(
        slivers: [
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            sliver: SliverList.list(children: [
              Text('Tools', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8)),
              const SizedBox(height: 6),
              Text('Useful document tools in one place.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.mutedInk)),
              if (_busy) ...[
                const SizedBox(height: 16),
                const LinearProgressIndicator(),
                const SizedBox(height: 6),
                Text('$_working…', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
              ],
              const SizedBox(height: 26),
              _ToolSection(title: 'Convert', tools: [
                _ToolData('Image editor', Icons.tune_rounded, 'Rotate, crop, adjust and export a copy', _editImage),
                _ToolData('Images to PDF', Icons.picture_as_pdf_outlined, 'Create a PDF from images', _createPdfFromImages),
                _ToolData('PDF to images', Icons.image_outlined, 'Export every page as PNG', _exportPdfImages),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Organize', tools: [
                _ToolData('Merge PDF', Icons.call_merge_rounded, 'Combine PDFs without rasterizing pages', _mergePdfs),
                _ToolData('Split PDF', Icons.call_split_rounded, 'Extract page ranges into separate PDFs', _splitPdf),
                _ToolData('Rotate pages', Icons.rotate_right_rounded, 'Rotate every page clockwise or counter-clockwise', _rotatePdf),
                _ToolData('Reorder pages', Icons.reorder_rounded, 'Set a custom page sequence', _reorderPdf),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Optimize', tools: [
                _ToolData('Compress PDF', Icons.compress_rounded, 'Lossless PDF optimization', _compressPdf),
                _ToolData('Add watermark', Icons.branding_watermark_outlined, 'Stamp text across every page', _watermarkPdf),
                _ToolData('Add page note', Icons.sticky_note_2_outlined, 'Stamp a note on a selected page', _addPageNote),
                _ToolData('Add page numbers', Icons.format_list_numbered_rounded, 'Number every page automatically', _numberPdfPages),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Read & secure', tools: [
                _ToolData('Extract text (OCR)', Icons.text_snippet_outlined, 'Recognize text in images and PDF pages', _extractText),
                _ToolData('Searchable PDF', Icons.manage_search_rounded, 'Keep scanned pages and add a selectable OCR text layer', _createSearchablePdf),
                _ToolData('Protect PDF', Icons.lock_outline_rounded, 'Add a password to a PDF'),
                _ToolData('Sign PDF', Icons.draw_outlined, 'Add a signature to a document'),
              ]),
              const SizedBox(height: 18),
              Text('PDF merge, split, rotate, reorder, watermark, page numbering, export and lossless optimization run on-device. Originals are kept unchanged.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _ToolData {
  const _ToolData(this.title, this.icon, this.description, [this.onTap]);
  final String title;
  final IconData icon;
  final String description;
  final VoidCallback? onTap;
}

class _ToolSection extends StatelessWidget {
  const _ToolSection({required this.title, required this.tools});
  final String title;
  final List<_ToolData> tools;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 12),
        ...tools.map((tool) => Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Material(
            color: Theme.of(context).colorScheme.surface,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: tool.onTap,
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.border),
                ),
                child: Row(children: [
                  Container(
                    width: 42, height: 42,
                    decoration: BoxDecoration(color: AppColors.scanTint, borderRadius: BorderRadius.circular(13)),
                    child: Icon(tool.icon, color: AppColors.primary),
                  ),
                  const SizedBox(width: 13),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(tool.title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)),
                    const SizedBox(height: 3),
                    Text(tool.description, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
                  ])),
                  Icon(tool.onTap == null ? Icons.lock_outline_rounded : Icons.chevron_right_rounded, color: AppColors.mutedInk),
                ]),
              ),
            ),
          ),
        )),
      ],
    );
  }
}
