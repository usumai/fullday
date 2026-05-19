import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/character_def.dart';
import '../../state/editor_state.dart';
import '../widgets/pickers.dart';
import '../widgets/sprite_thumb.dart';

class CharacterManagerScreen extends StatelessWidget {
  const CharacterManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final chars = state.project!.characters;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Characters',
                  style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => state.addCharacter('New Character'),
                icon: const Icon(Icons.add),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text(
              'Layer 3 — the player + NPCs. Flag one as the player to '
              'control it in Play mode.'),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.separated(
              itemCount: chars.length,
              separatorBuilder: (_, _) => const SizedBox(height: 4),
              itemBuilder: (context, i) {
                final c = chars[i];
                return Card(
                  child: ListTile(
                    leading: SpriteThumb(
                        spriteId: c.spriteId,
                        fallbackColor: c.color,
                        size: 40),
                    title: Text(c.name),
                    subtitle: Text(c.isPlayer
                        ? 'Player • speed ${c.speed.toStringAsFixed(0)}'
                        : 'NPC'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.edit),
                          onPressed: () => showDialog<void>(
                            context: context,
                            builder: (_) => _CharDialog(
                                state: state, character: c),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () => state.deleteCharacter(c),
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

class _CharDialog extends StatefulWidget {
  const _CharDialog({required this.state, required this.character});
  final EditorState state;
  final CharacterDef character;

  @override
  State<_CharDialog> createState() => _CharDialogState();
}

class _CharDialogState extends State<_CharDialog> {
  late final _name = TextEditingController(text: widget.character.name);
  late double _speed = widget.character.speed;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.character;
    return AlertDialog(
      title: const Text('Edit character'),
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
                  spriteId: c.spriteId,
                  fallbackColor: c.color,
                  size: 40),
              const Spacer(),
              OutlinedButton(
                onPressed: () async {
                  final r =
                      await pickSprite(context, widget.state.project!);
                  if (r == null) return;
                  setState(() => c.spriteId = r.isEmpty ? null : r);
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
                  final col = await pickColor(context, c.color);
                  if (col != null) setState(() => c.color = col);
                },
                child: Container(
                    width: 40, height: 40, color: Color(c.color)),
              ),
            ],
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Is player'),
            subtitle: const Text('Controlled in Play mode'),
            value: c.isPlayer,
            onChanged: (v) => setState(() => c.isPlayer = v),
          ),
          Row(
            children: [
              const Text('Speed'),
              Expanded(
                child: Slider(
                  min: 20,
                  max: 240,
                  value: _speed.clamp(20, 240),
                  label: _speed.toStringAsFixed(0),
                  onChanged: (v) => setState(() => _speed = v),
                ),
              ),
              Text(_speed.toStringAsFixed(0)),
            ],
          ),
        ],
      ),
      actions: [
        FilledButton(
          onPressed: () {
            c.name = _name.text.trim().isEmpty
                ? c.name
                : _name.text.trim();
            c.speed = _speed;
            widget.state.markDirty();
            Navigator.pop(context);
          },
          child: const Text('Done'),
        ),
      ],
    );
  }
}
