import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';

import '../../app/theme/app_colors.dart';
import '../documents/data/local_document_store.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final LocalDocumentStore _store = LocalDocumentStore();
  bool _scanning = false;
  String? _status;

  Future<void> _startScan() async {
    if (_scanning) return;
    if (defaultTargetPlatform != TargetPlatform.android) {
      setState(() => _status = 'Document scanning is currently available on Android.');
      return;
    }

    setState(() {
      _scanning = true;
      _status = 'Opening the document scanner…';
    });

    final scanner = DocumentScanner(
      options: DocumentScannerOptions(
        documentFormats: const {DocumentFormat.pdf},
        mode: ScannerMode.full,
        pageLimit: 0,
        isGalleryImport: true,
      ),
    );

    try {
      final result = await scanner.scanDocument();
      final scannedPdf = result.pdf;
      if (scannedPdf == null || scannedPdf.uri.isEmpty) {
        if (mounted) setState(() => _status = 'No PDF was returned. You can try scanning again.');
        return;
      }

      final source = File(scannedPdf.uri);
      if (!await source.exists()) {
        throw const FileSystemException('The scanner did not return a readable PDF.');
      }
      final bytes = await source.readAsBytes();
      final name = 'Scan_${DateTime.now().millisecondsSinceEpoch}.pdf';
      await _store.saveGeneratedPdf(bytes, name);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved $name to your DocuCraft Documents.')),
      );
      Navigator.of(context).pop();
    } on PlatformException catch (error) {
      if (mounted) {
        setState(() => _status = error.message ?? 'The scanner could not start. Please try again.');
      }
    } catch (error) {
      if (mounted) setState(() => _status = 'Could not save this scan: $error');
    } finally {
      scanner.close();
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan document')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 18),
              Container(
                height: 190,
                decoration: BoxDecoration(
                  color: AppColors.scanTint,
                  borderRadius: BorderRadius.circular(28),
                ),
                child: const Icon(
                  Icons.document_scanner_rounded,
                  size: 86,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                'Turn paper into\nclear digital documents.',
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                      letterSpacing: -0.8,
                    ),
              ),
              const SizedBox(height: 12),
              Text(
                'Scan multiple pages, adjust the crop and appearance, then save everything as one PDF.',
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: AppColors.mutedInk,
                      height: 1.5,
                    ),
              ),
              const SizedBox(height: 22),
              const _ScannerBenefit(
                icon: Icons.auto_awesome_outlined,
                text: 'Automatic document edge detection',
              ),
              const _ScannerBenefit(
                icon: Icons.tune_rounded,
                text: 'Crop, rotate and enhance pages',
              ),
              const _ScannerBenefit(
                icon: Icons.picture_as_pdf_outlined,
                text: 'Save a multi-page PDF locally',
              ),
              const Spacer(),
              if (_scanning) ...[
                const LinearProgressIndicator(),
                const SizedBox(height: 12),
              ],
              if (_status != null) ...[
                Text(
                  _status!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.mutedInk,
                      ),
                ),
                const SizedBox(height: 12),
              ],
              FilledButton.icon(
                onPressed: _scanning ? null : _startScan,
                icon: const Icon(Icons.camera_alt_rounded),
                label: Text(_scanning ? 'Preparing scanner…' : 'Start scanning'),
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(56),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerBenefit extends StatelessWidget {
  const _ScannerBenefit({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        children: [
          Icon(icon, color: AppColors.primary, size: 21),
          const SizedBox(width: 12),
          Expanded(
            child: Text(text, style: Theme.of(context).textTheme.bodyMedium),
          ),
        ],
      ),
    );
  }
}
