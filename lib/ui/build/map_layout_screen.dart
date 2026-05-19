import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/game_map.dart';
import '../../state/editor_state.dart';

class MapLayoutScreen extends StatelessWidget {
  const MapLayoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final project = state.project!;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Maps', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _editMap(context, null),
                icon: const Icon(Icons.add),
                label: const Text('New map'),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Expanded(
            child: project.maps.isEmpty
                ? const Center(child: Text('No maps. Create one to begin.'))
                : ListView.separated(
                    itemCount: project.maps.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, i) {
                      final m = project.maps[i];
                      final selected = state.currentMap?.id == m.id;
                      return Card(
                        color: selected
                            ? Theme.of(context).colorScheme.primaryContainer
                            : null,
                        child: ListTile(
                          leading: const Icon(Icons.map),
                          title: Text(m.name),
                          subtitle: Text(
                              '${m.cols} x ${m.rows} cells • ${m.cellSize}px tiles'),
                          onTap: () => state.currentMap = m,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit),
                                tooltip: 'Edit layout',
                                onPressed: () => _editMap(context, m),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () =>
                                    context.read<EditorState>().deleteMap(m),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _editMap(BuildContext context, GameMap? existing) async {
    final result = await showDialog<_MapForm>(
      context: context,
      builder: (_) => _MapDialog(existing: existing),
    );
    if (result == null) return;
    if (!context.mounted) return;
    final state = context.read<EditorState>();
    if (existing == null) {
      state.addMap(result.name, result.cols, result.rows, result.cell);
    } else {
      state.renameMap(existing, result.name);
      state.resizeMap(existing, result.cols, result.rows, result.cell);
    }
  }
}

class _MapForm {
  _MapForm(this.name, this.cols, this.rows, this.cell);
  final String name;
  final int cols;
  final int rows;
  final int cell;
}

class _MapDialog extends StatefulWidget {
  const _MapDialog({this.existing});
  final GameMap? existing;

  @override
  State<_MapDialog> createState() => _MapDialogState();
}

class _MapDialogState extends State<_MapDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.existing?.name ?? 'New Map');
  late final TextEditingController _cols = TextEditingController(
      text: (widget.existing?.cols ?? 30).toString());
  late final TextEditingController _rows = TextEditingController(
      text: (widget.existing?.rows ?? 20).toString());
  late final TextEditingController _cell = TextEditingController(
      text: (widget.existing?.cellSize ?? 16).toString());

  @override
  void dispose() {
    _name.dispose();
    _cols.dispose();
    _rows.dispose();
    _cell.dispose();
    super.dispose();
  }

  int _clamp(String s, int lo, int hi, int fallback) {
    final v = int.tryParse(s.trim()) ?? fallback;
    return v.clamp(lo, hi);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New Map' : 'Edit Map Layout'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _cols,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Columns'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _rows,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Rows'),
                ),
              ),
            ],
          ),
          TextField(
            controller: _cell,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Cell size (px)',
                helperText: 'Standard tile size for every cell'),
          ),
          if (widget.existing != null)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: Text(
                'Shrinking drops out-of-range tiles & objects.',
                style: TextStyle(fontSize: 12),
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
            Navigator.pop(
              context,
              _MapForm(
                _name.text.trim().isEmpty ? 'Map' : _name.text.trim(),
                _clamp(_cols.text, 1, 500, 30),
                _clamp(_rows.text, 1, 500, 20),
                _clamp(_cell.text, 4, 128, 16),
              ),
            );
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
