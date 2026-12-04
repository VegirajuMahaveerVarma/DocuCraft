import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../documents/data/local_document_store.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final LocalDocumentStore _store = LocalDocumentStore();
  bool _loadingStorage = false;

  Future<void> _showStorage() async {
    if (_loadingStorage) return;
    setState(() => _loadingStorage = true);
    try {
      final documents = await _store.loadDocuments();
      if (!mounted) return;
      final totalBytes = documents.fold<int>(0, (sum, item) => sum + item.sizeBytes);
      final pdfCount = documents.where((item) => item.extension == 'pdf').length;
      final imageCount = documents.where((item) => ['jpg', 'jpeg', 'png', 'webp'].contains(item.extension)).length;
      final otherCount = documents.length - pdfCount - imageCount;
      final size = totalBytes < 1024 * 1024
          ? '${(totalBytes / 1024).toStringAsFixed(1)} KB'
          : '${(totalBytes / (1024 * 1024)).toStringAsFixed(2)} MB';
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('Document storage'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _StorageStat(label: 'Files in library', value: '${documents.length}'),
              _StorageStat(label: 'Total file size', value: size),
              const Divider(height: 24),
              _StorageStat(label: 'PDF documents', value: '$pdfCount'),
              _StorageStat(label: 'Images', value: '$imageCount'),
              _StorageStat(label: 'Other files', value: '$otherCount'),
              const SizedBox(height: 12),
              Text('Files are stored in DocuCraft private app storage. This total excludes app data and temporary cache.', style: Theme.of(dialogContext).textTheme.bodySmall),
            ],
          ),
          actions: [
            FilledButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Done')),
          ],
        ),
      );
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not read storage details: $error')));
      }
    } finally {
      if (mounted) setState(() => _loadingStorage = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: [
          Text('Settings', style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8)),
          const SizedBox(height: 6),
          Text('Make DocuCraft work the way you like.', style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.mutedInk)),
          const SizedBox(height: 26),
          _SettingsGroup(title: 'Appearance', children: [
            _SettingsTile(icon: Icons.palette_outlined, title: 'Theme', subtitle: 'Currently follows your device setting'),
            _SettingsTile(icon: Icons.text_fields_rounded, title: 'Text and display', subtitle: 'Accessibility and reading preferences'),
          ]),
          const SizedBox(height: 20),
          _SettingsGroup(title: 'Privacy & storage', children: [
            _SettingsTile(icon: Icons.shield_outlined, title: 'Privacy', subtitle: 'Data and permission information'),
            _SettingsTile(icon: Icons.folder_outlined, title: 'Storage', subtitle: _loadingStorage ? 'Calculating…' : 'View local document usage', onTap: _showStorage),
          ]),
          const SizedBox(height: 20),
          _SettingsGroup(title: 'About', children: [
            _SettingsTile(icon: Icons.info_outline_rounded, title: 'About DocuCraft', subtitle: 'Version 0.1.0 · Early development'),
            _SettingsTile(icon: Icons.code_rounded, title: 'Open-source project', subtitle: 'Project source and contribution details'),
          ]),
        ],
      ),
    );
  }
}

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.children});
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
      const SizedBox(height: 10),
      Container(
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.border),
        ),
        child: Column(children: children),
      ),
    ],
  );
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({required this.icon, required this.title, required this.subtitle, this.onTap});
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    leading: Icon(icon, color: AppColors.primary),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: onTap,
  );
}

class _StorageStat extends StatelessWidget {
  const _StorageStat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(child: Text(label)),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ],
        ),
      );
}
