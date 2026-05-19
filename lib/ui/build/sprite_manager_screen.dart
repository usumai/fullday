import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/editor_state.dart';
import '../widgets/sprite_thumb.dart';
import 'sprite_editor_screen.dart';

class SpriteManagerScreen extends StatelessWidget {
  const SpriteManagerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final sprites = state.project!.sprites;
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Sprites',
                  style: Theme.of(context).textTheme.titleLarge),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _create(context, state),
                icon: const Icon(Icons.add),
                label: const Text('New sprite'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          const Text('PNG spritesheets — the runtime art format. '
              'Open one to paint it.'),
          const SizedBox(height: 12),
          Expanded(
            child: sprites.isEmpty
                ? const Center(child: Text('No sprites yet.'))
                : GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 160,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      childAspectRatio: 0.85,
                    ),
                    itemCount: sprites.length,
                    itemBuilder: (context, i) {
                      final s = sprites[i];
                      return Card(
                        child: InkWell(
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) =>
                                  SpriteEditorScreen(sprite: s),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(8),
                            child: Column(
                              children: [
                                Expanded(
                                  child: SpriteThumb(
                                    spriteId: s.id,
                                    fallbackColor: 0xFF333333,
                                    size: 96,
                                    frameWidth: s.frameWidth,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(s.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis),
                                Text(
                                  '${s.frameWidth}x${s.frameHeight}'
                                  '${s.frameCount > 1 ? " ×${s.frameCount}" : ""}',
                                  style: const TextStyle(fontSize: 11),
                                ),
                                Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.center,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit,
                                          size: 18),
                                      onPressed: () =>
                                          Navigator.of(context).push(
                                        MaterialPageRoute(
                                          builder: (_) =>
                                              SpriteEditorScreen(
                                                  sprite: s),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      icon: const Icon(
                                          Icons.delete_outline,
                                          size: 18),
                                      onPressed: () =>
                                          state.deleteSprite(s),
                                    ),
                                  ],
                                ),
                              ],
                            ),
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

  Future<void> _create(BuildContext context, EditorState state) async {
    final res = await showDialog<List<int>>(
      context: context,
      builder: (_) => const _NewSpriteDialog(),
    );
    if (res == null) return;
    if (!context.mounted) return;
    final name = await showDialog<String>(
      context: context,
      builder: (_) {
        final c = TextEditingController(text: 'Sprite');
        return AlertDialog(
          title: const Text('Sprite name'),
          content: TextField(controller: c, autofocus: true),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel')),
            FilledButton(
                onPressed: () => Navigator.pop(context, c.text.trim()),
                child: const Text('Create')),
          ],
        );
      },
    );
    if (name == null || name.isEmpty) return;
    final s = await state.addSprite(name, res[0], res[1], res[2]);
    if (context.mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => SpriteEditorScreen(sprite: s)),
      );
    }
  }
}

class _NewSpriteDialog extends StatefulWidget {
  const _NewSpriteDialog();

  @override
  State<_NewSpriteDialog> createState() => _NewSpriteDialogState();
}

class _NewSpriteDialogState extends State<_NewSpriteDialog> {
  final _w = TextEditingController(text: '16');
  final _h = TextEditingController(text: '16');
  final _f = TextEditingController(text: '1');

  @override
  void dispose() {
    _w.dispose();
    _h.dispose();
    _f.dispose();
    super.dispose();
  }

  int _v(TextEditingController c, int lo, int hi, int d) =>
      (int.tryParse(c.text.trim()) ?? d).clamp(lo, hi);

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('New sprite'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _w,
            keyboardType: TextInputType.number,
            decoration:
                const InputDecoration(labelText: 'Frame width (px)'),
          ),
          TextField(
            controller: _h,
            keyboardType: TextInputType.number,
            decoration:
                const InputDecoration(labelText: 'Frame height (px)'),
          ),
          TextField(
            controller: _f,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
                labelText: 'Frame count (animation)'),
          ),
        ],
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
        FilledButton(
          onPressed: () => Navigator.pop(context, [
            _v(_w, 1, 256, 16),
            _v(_h, 1, 256, 16),
            _v(_f, 1, 32, 1),
          ]),
          child: const Text('Next'),
        ),
      ],
    );
  }
}
