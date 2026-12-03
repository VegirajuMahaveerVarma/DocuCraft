import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Activity', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8)),
          const SizedBox(height: 6),
          Text('A history of your document work.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.mutedInk)),
          const Spacer(),
          Center(child: Column(children: [
            Icon(Icons.history_rounded, size: 58, color: AppColors.mutedInk.withValues(alpha: 0.55)),
            const SizedBox(height: 16),
            Text('Nothing here yet', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text('Completed scans and file operations will show up here.', textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.mutedInk)),
          ])),
          const Spacer(),
        ]),
      ),
    );
  }
}
