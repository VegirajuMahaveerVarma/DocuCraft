import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
            _SettingsTile(icon: Icons.folder_outlined, title: 'Storage', subtitle: 'Local files and temporary data'),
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
  const _SettingsTile({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
    leading: Icon(icon, color: AppColors.primary),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(subtitle),
    trailing: const Icon(Icons.chevron_right_rounded),
    onTap: () {},
  );
}
