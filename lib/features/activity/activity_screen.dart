import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../documents/data/local_document_store.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  final LocalDocumentStore _store = LocalDocumentStore();
  late Future<List<Map<String, dynamic>>> _activity;

  @override
  void initState() {
    super.initState();
    _activity = _store.loadActivity();
  }

  Future<void> _refresh() async {
    setState(() => _activity = _store.loadActivity());
    await _activity;
  }

  IconData _iconFor(String action) {
    if (action.contains('Created') || action.contains('Imported')) {
      return Icons.add_to_drive_rounded;
    }
    if (action.contains('Deleted')) return Icons.delete_outline_rounded;
    if (action.contains('Renamed')) return Icons.drive_file_rename_outline_rounded;
    if (action.contains('favorite')) return Icons.star_outline_rounded;
    if (action.contains('Moved')) return Icons.folder_open_rounded;
    return Icons.history_rounded;
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Activity',
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                  ),
            ),
            const SizedBox(height: 6),
            Text(
              'A private history of your document work.',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: AppColors.mutedInk,
                  ),
            ),
            const SizedBox(height: 20),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: _activity,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return const Center(child: Text('Could not load activity history.'));
                  }
                  final entries = snapshot.data ?? [];
                  if (entries.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.history_rounded,
                            size: 58,
                            color: AppColors.mutedInk.withValues(alpha: 0.55),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Nothing here yet',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Scans, imports and file changes will appear here.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.mutedInk,
                                ),
                          ),
                        ],
                      ),
                    );
                  }
                  return RefreshIndicator(
                    onRefresh: _refresh,
                    child: ListView.separated(
                      physics: const AlwaysScrollableScrollPhysics(),
                      itemCount: entries.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (context, index) {
                        final entry = entries[index];
                        final action = entry['action'] as String? ?? 'Document activity';
                        final detail = entry['detail'] as String? ?? '';
                        final time = DateTime.tryParse(entry['timestamp'] as String? ?? '');
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: const BorderSide(color: AppColors.border),
                          ),
                          tileColor: Theme.of(context).colorScheme.surface,
                          leading: CircleAvatar(
                            backgroundColor: AppColors.scanTint,
                            child: Icon(_iconFor(action), color: AppColors.primary),
                          ),
                          title: Text(action, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            [
                              detail,
                              if (time != null) time.toLocal().toString().substring(0, 16),
                            ].join(' • '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
