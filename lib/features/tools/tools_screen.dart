import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_document/pdf_document.dart';

import '../../app/theme/app_colors.dart';
import '../documents/data/local_document_store.dart';
import 'data/pdf_tools_service.dart';

class ToolsScreen extends StatefulWidget {
  const ToolsScreen({super.key});

  @override
  State<ToolsScreen> createState() => _ToolsScreenState();
}

class _ToolsScreenState extends State<ToolsScreen> {
  final LocalDocumentStore _store = LocalDocumentStore();
  final PdfToolsService _pdfTools = PdfToolsService();
  String? _working;

  bool get _busy => _working != null;

  Future<List<PlatformFile>> _pickPdfs({bool multiple = false}) async {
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
            pageFormat: PdfPageFormat.a4,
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
      final files = await _pickPdfs(multiple: true);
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
      final document = PdfDocument.open(source);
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
                _ToolData('Images to PDF', Icons.picture_as_pdf_outlined, 'Create a PDF from images', _createPdfFromImages),
                const _ToolData('PDF to images', Icons.image_outlined, 'Export pages as images'),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Organize', tools: [
                _ToolData('Merge PDF', Icons.call_merge_rounded, 'Combine PDFs without rasterizing pages', _mergePdfs),
                _ToolData('Split PDF', Icons.call_split_rounded, 'Extract page ranges into separate PDFs', _splitPdf),
                const _ToolData('Rotate pages', Icons.rotate_right_rounded, 'Change page orientation'),
                const _ToolData('Reorder pages', Icons.reorder_rounded, 'Arrange pages in the right order'),
              ]),
              const SizedBox(height: 22),
              _ToolSection(title: 'Optimize', tools: [
                _ToolData('Compress PDF', Icons.compress_rounded, 'Lossless PDF optimization', _compressPdf),
              ]),
              const SizedBox(height: 22),
              const _ToolSection(title: 'Read & secure', tools: [
                _ToolData('Extract text (OCR)', Icons.text_snippet_outlined, 'Recognize text in documents'),
                _ToolData('Protect PDF', Icons.lock_outline_rounded, 'Add a password to a PDF'),
                _ToolData('Sign PDF', Icons.draw_outlined, 'Add a signature to a document'),
              ]),
              const SizedBox(height: 18),
              Text('PDF merge, split and lossless optimization run on-device. Other tools will be enabled as their processing engines are completed.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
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
