import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/editor_state.dart';
import 'build/build_shell.dart';
import 'play/play_screen.dart';

class ProjectScreen extends StatelessWidget {
  const ProjectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final project = state.project;
    return Scaffold(
      appBar: AppBar(title: Text(project?.name ?? 'Project')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _ModeCard(
                icon: Icons.construction,
                title: 'Build Mode',
                subtitle:
                    'Design maps, terrain, assets, characters and sprites',
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const BuildShell()),
                ),
              ),
              const SizedBox(height: 16),
              _ModeCard(
                icon: Icons.sports_esports,
                title: 'Play Mode',
                subtitle: 'Walk around your world',
                enabled: (project?.maps.isNotEmpty ?? false),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) =>
                        PlayScreen(map: state.currentMap!),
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

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              Icon(icon, size: 40),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 4),
                    Text(
                      enabled
                          ? subtitle
                          : '$subtitle (create a map first)',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
