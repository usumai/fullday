import 'package:flutter/material.dart';

import '../../models/project.dart';
import 'sprite_thumb.dart';

const kPaletteColors = <int>[
  0xFF4CAF50, 0xFF8BC34A, 0xFF2E7D32, 0xFFE8D8A0, 0xFFF2E6BD,
  0xFF8D8D8D, 0xFF9E9E9E, 0xFF795548, 0xFF6D4C41, 0xFFB23A2F,
  0xFF1E88E5, 0xFF03A9F4, 0xFFE91E63, 0xFFFFC107, 0xFF9C27B0,
  0xFFFFFFFF, 0xFF000000, 0x00000000,
];

/// Returns the picked ARGB color, or null if cancelled.
Future<int?> pickColor(BuildContext context, int current) {
  return showDialog<int>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Pick color'),
      content: SizedBox(
        width: 280,
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final c in kPaletteColors)
              InkWell(
                onTap: () => Navigator.pop(context, c),
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Color(c),
                    border: Border.all(
                      color: c == current
                          ? Colors.amber
                          : Colors.white24,
                      width: c == current ? 3 : 1,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
      ],
    ),
  );
}

/// Sprite picker. Returns:
///  - a sprite id string when one is chosen,
///  - the empty string '' to clear the assignment,
///  - null when cancelled.
Future<String?> pickSprite(BuildContext context, Project project) {
  return showDialog<String>(
    context: context,
    builder: (_) => AlertDialog(
      title: const Text('Assign sprite'),
      content: SizedBox(
        width: 360,
        height: 380,
        child: project.sprites.isEmpty
            ? const Center(
                child: Text('No sprites yet. Create some in the\n'
                    'Sprites tab first.'))
            : GridView.count(
                crossAxisCount: 4,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                children: [
                  for (final s in project.sprites)
                    InkWell(
                      onTap: () => Navigator.pop(context, s.id),
                      child: Column(
                        children: [
                          SpriteThumb(
                            spriteId: s.id,
                            fallbackColor: 0xFF333333,
                            size: 56,
                            frameWidth: s.frameWidth,
                          ),
                          Text(s.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11)),
                        ],
                      ),
                    ),
                ],
              ),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, ''),
            child: const Text('Clear')),
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel')),
      ],
    ),
  );
}
