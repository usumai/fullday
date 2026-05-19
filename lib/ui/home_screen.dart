import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../state/editor_state.dart';
import 'project_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<String>> _projects;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload() {
    _projects = context.read<EditorState>().listProjects();
  }

  Future<void> _openProject(String name) async {
    final state = context.read<EditorState>();
    await state.openProject(name);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProjectScreen()),
    );
  }

  Future<void> _newProject() async {
    final result = await showDialog<(_NewKind, String)>(
      context: context,
      builder: (_) => const _NewProjectDialog(),
    );
    if (result == null) return;
    if (!mounted) return;
    final state = context.read<EditorState>();
    if (result.$1 == _NewKind.sample) {
      await state.createProject(result.$2);
    } else {
      await state.createBlankProject(result.$2);
    }
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const ProjectScreen()),
    );
  }

  Future<void> _delete(String name) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('Delete "$name"?'),
        content: const Text('This permanently removes the project files.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    if (!mounted) return;
    await context.read<EditorState>().repo.deleteProject(name);
    if (!mounted) return;
    setState(_reload);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fullday — 2D Adventure Maker'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newProject,
        icon: const Icon(Icons.add),
        label: const Text('New Project'),
      ),
      body: FutureBuilder<List<String>>(
        future: _projects,
        builder: (context, snap) {
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final names = snap.data!;
          if (names.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Text(
                  'No projects yet.\nCreate one to start building your world.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(12),
            itemCount: names.length,
            separatorBuilder: (_, _) => const SizedBox(height: 4),
            itemBuilder: (context, i) {
              final name = names[i];
              return Card(
                child: ListTile(
                  leading: const Icon(Icons.map_outlined),
                  title: Text(name),
                  onTap: () => _openProject(name),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => _delete(name),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

enum _NewKind { sample, blank }

class _NewProjectDialog extends StatefulWidget {
  const _NewProjectDialog();

  @override
  State<_NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends State<_NewProjectDialog> {
  final _ctrl = TextEditingController(text: 'My World');
  _NewKind _kind = _NewKind.sample;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New Project'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _ctrl,
            autofocus: true,
            decoration: const InputDecoration(labelText: 'Project name'),
          ),
          const SizedBox(height: 12),
          RadioGroup<_NewKind>(
            groupValue: _kind,
            onChanged: (v) => setState(() => _kind = v!),
            child: const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                RadioListTile<_NewKind>(
                  value: _NewKind.sample,
                  title: Text('Starter content'),
                  subtitle:
                      Text('Generated sprites + a sample island map'),
                ),
                RadioListTile<_NewKind>(
                  value: _NewKind.blank,
                  title: Text('Empty project'),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () {
            final name = _ctrl.text.trim();
            if (name.isEmpty) return;
            Navigator.pop(context, (_kind, name));
          },
          child: const Text('Create'),
        ),
      ],
    );
  }
}
