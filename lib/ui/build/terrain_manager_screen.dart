import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/terrain_type.dart';
import '../../state/editor_state.dart';
import '../widgets/pickers.dart';
import '../widgets/sprite_thumb.dart';

class TerrainManagerScreen extends StatelessWidget {
  const TerrainManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final terrains = state.project!.terrains;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Terrain types',
                  style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => state.addTerrain('New Terrain'),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
              'Layer 1 — grass, sand, rock, beach and transition tiles.'),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: terrains.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final t = terrains[i];
                return Card(
                  child: ListTile(
                    leading: SpriteThumb(
                        spriteId: t.spriteId,
                        fallbackColor: t.color,
                        size: 40),
                    title: Text(t.name),
                    subtitle: Text(t.isTransition
                        ? 'Transition tile'
                        : 'Base terrain'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => _edit(context, state, t),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => state.deleteTerrain(t),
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

  Future<void> _edit(
      BuildContext context, EditorState state, TerrainType t) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _TerrainDialog(state: state, terrain: t),
    );
  }
}

class _TerrainDialog extends StatefulWidget {
  const _TerrainDialog({required this.state, required this.terrain});
  final EditorState state;
  final TerrainType terrain;

  @override
  State<_TerrainDialog> createState() => _TerrainDialogState();
}

class _TerrainDialogState extends State<_TerrainDialog> {
  late final _name = TextEditingController(text: widget.terrain.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.terrain;
    return AlertDialog(
      title: const Text('Edit terrain'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _name,
            decoration: const InputDecoration(labelText: 'Name'),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Sprite:'),
              const SizedBox(width: 12),
              SpriteThumb(
                  spriteId: t.spriteId,
                  fallbackColor: t.color,
                  size: 40),
              const Spacer(),
              OutlinedButton(
                onPressed: () async {
                  final r =
                      await pickSprite(context, widget.state.project!);
                  if (r == null) return;
                  setState(() => t.spriteId = r.isEmpty ? null : r);
                },
                child: const Text('Choose'),
              ),
            ],
          ),
          Row(
            children: [
              const Text('Fallback color:'),
              const SizedBox(width: 12),
              GestureDetector(
                onTap: () async {
                  final c = await pickColor(context, t.color);
                  if (c != null) setState(() => t.color = c);
                },
                child: Container(
                    width: 40, height: 40, color: Color(t.color)),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Transition tile'),
            value: t.isTransition,
            onChanged: (v) => setState(() => t.isTransition = v),
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () {
            t.name = _name.text.trim().isEmpty
                ? t.name
                : _name.text.trim();
            widget.state.markDirty();
            Navigator.pop(context);
          },
          child: const Text('Done'),
        ),
      ],
    );
  }
}
