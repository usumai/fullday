import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/asset_def.dart';
import '../../state/editor_state.dart';
import '../widgets/pickers.dart';
import '../widgets/sprite_thumb.dart';

class AssetManagerScreen extends StatelessWidget {
  const AssetManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final assets = state.project!.assets;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Assets', style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => state.addAsset('New Asset'),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
              'Layer 2 — trees, fences, rocks, houses. Multi-cell allowed.'),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: assets.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final a = assets[i];
                return Card(
                  child: ListTile(
                    leading: SpriteThumb(
                        spriteId: a.spriteId,
                        fallbackColor: a.color,
                        size: 40),
                    title: Text(a.name),
                    subtitle: Text(
                        '${a.footprintW}x${a.footprintH} cells • '
                        '${a.solid ? "solid" : "walk-through"}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) =>
                                _AssetDialog(state: state, asset: a),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => state.deleteAsset(a),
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
}

class _AssetDialog extends StatefulWidget {
  const _AssetDialog({required this.state, required this.asset});
  final EditorState state;
  final AssetDef asset;

  @override
  State<_AssetDialog> createState() => _AssetDialogState();
}

class _AssetDialogState extends State<_AssetDialog> {
  late final _name = TextEditingController(text: widget.asset.name);
  late final _w =
      TextEditingController(text: widget.asset.footprintW.toString());
  late final _h =
      TextEditingController(text: widget.asset.footprintH.toString());

  @override
  void dispose() {
    _name.dispose();
    _w.dispose();
    _h.dispose();
    super.dispose();
  }

  int _clamp(String s, int fallback) =>
      (int.tryParse(s.trim()) ?? fallback).clamp(1, 20);

  @override
  Widget build(BuildContext context) {
    final a = widget.asset;
    return AlertDialog(
      title: const Text('Edit asset'),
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
                  controller: _w,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Width (cells)'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextField(
                  controller: _h,
                  keyboardType: TextInputType.number,
                  decoration:
                      const InputDecoration(labelText: 'Height (cells)'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Sprite:'),
              const SizedBox(width: 12),
              SpriteThumb(
                  spriteId: a.spriteId,
                  fallbackColor: a.color,
                  size: 40),
              const Spacer(),
              OutlinedButton(
                onPressed: () async {
                  final r =
                      await pickSprite(context, widget.state.project!);
                  if (r == null) return;
                  setState(() => a.spriteId = r.isEmpty ? null : r);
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
                  final c = await pickColor(context, a.color);
                  if (c != null) setState(() => a.color = c);
                },
                child: Container(
                    width: 40, height: 40, color: Color(a.color)),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Solid (blocks player)'),
            value: a.solid,
            onChanged: (v) => setState(() => a.solid = v),
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () {
            a.name = _name.text.trim().isEmpty
                ? a.name
                : _name.text.trim();
            a.footprintW = _clamp(_w.text, a.footprintW);
            a.footprintH = _clamp(_h.text, a.footprintH);
            widget.state.markDirty();
            Navigator.pop(context);
          },
          child: const Text('Done'),
        ),
      ],
    );
  }
}
