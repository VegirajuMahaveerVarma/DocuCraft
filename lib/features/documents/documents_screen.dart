import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class DocumentsScreen extends StatelessWidget {
  const DocumentsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Documents', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8)),
            const SizedBox(height: 6),
            Text('Your files, organized your way.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.mutedInk)),
            const SizedBox(height: 22),
            TextField(
              decoration: InputDecoration(
                hintText: 'Search documents',
                prefixIcon: const Icon(Icons.search_rounded),
                filled: true,
                fillColor: Theme.of(context).colorScheme.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                _FilterChip(label: 'All files', selected: true),
                const SizedBox(width: 8),
                _FilterChip(label: 'PDFs'),
                const SizedBox(width: 8),
                _FilterChip(label: 'Images'),
              ],
            ),
            const Spacer(),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 280),
                child: Column(
                  children: [
                    Container(
                      width: 84, height: 84,
                      decoration: BoxDecoration(color: AppColors.scanTint, borderRadius: BorderRadius.circular(28)),
                      child: const Icon(Icons.folder_open_rounded, size: 40, color: AppColors.primary),
                    ),
                    const SizedBox(height: 18),
                    Text('Your library is empty', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Text('Imported files and saved scans will be organized here. File importing is coming in the next implementation step.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.mutedInk, height: 1.45)),
                  ],
                ),
              ),
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({required this.label, this.selected = false});
  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    decoration: BoxDecoration(
      color: selected ? AppColors.primary : Theme.of(context).colorScheme.surface,
      borderRadius: BorderRadius.circular(30),
      border: selected ? null : Border.all(color: AppColors.border),
    ),
    child: Text(label, style: Theme.of(context).textTheme.labelLarge?.copyWith(color: selected ? Colors.white : null, fontWeight: FontWeight.w600)),
  );
}
