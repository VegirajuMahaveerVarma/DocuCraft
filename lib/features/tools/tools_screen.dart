import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class ToolsScreen extends StatelessWidget {
  const ToolsScreen({super.key});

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
              const SizedBox(height: 26),
              const _ToolSection(title: 'Convert', tools: [
                _ToolData('Images to PDF', Icons.picture_as_pdf_outlined, 'Create a PDF from images'),
                _ToolData('PDF to images', Icons.image_outlined, 'Export pages as images'),
              ]),
              const SizedBox(height: 22),
              const _ToolSection(title: 'Organize', tools: [
                _ToolData('Merge PDF', Icons.call_merge_rounded, 'Combine multiple PDF files'),
                _ToolData('Split PDF', Icons.call_split_rounded, 'Separate pages into files'),
                _ToolData('Rotate pages', Icons.rotate_right_rounded, 'Change page orientation'),
                _ToolData('Reorder pages', Icons.reorder_rounded, 'Arrange pages in the right order'),
              ]),
              const SizedBox(height: 22),
              const _ToolSection(title: 'Optimize', tools: [
                _ToolData('Compress PDF', Icons.compress_rounded, 'Reduce file size'),
              ]),
              const SizedBox(height: 22),
              const _ToolSection(title: 'Read & secure', tools: [
                _ToolData('Extract text (OCR)', Icons.text_snippet_outlined, 'Recognize text in documents'),
                _ToolData('Protect PDF', Icons.lock_outline_rounded, 'Add a password to a PDF'),
                _ToolData('Sign PDF', Icons.draw_outlined, 'Add a signature to a document'),
              ]),
              const SizedBox(height: 18),
              Text('Tools will become available as their processing engines are implemented and tested.', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.mutedInk)),
            ]),
          ),
        ],
      ),
    );
  }
}

class _ToolData {
  const _ToolData(this.title, this.icon, this.description);
  final String title;
  final IconData icon;
  final String description;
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
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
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
              Icon(Icons.chevron_right_rounded, color: AppColors.mutedInk),
            ]),
          ),
        )),
      ],
    );
  }
}
