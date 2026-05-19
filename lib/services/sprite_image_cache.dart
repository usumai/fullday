import 'dart:ui' as ui;

import '../models/sprite_def.dart';
import 'image_codec.dart';
import 'project_repository.dart';

/// Decodes sprite PNGs to [ui.Image]s once and keeps them resident so both
/// the editor painters and the Flame play-mode game can render synchronously.
class SpriteImageCache {
  SpriteImageCache(this.repo);

  final ProjectRepository repo;
  String projectName = '';

  final Map<String, ui.Image> _cache = {};

  ui.Image? peek(String? spriteId) =>
      spriteId == null ? null : _cache[spriteId];

  Future<void> load(String spriteId) async {
    if (_cache.containsKey(spriteId)) return;
    final bytes = await repo.readSpritePng(projectName, spriteId);
    if (bytes == null) return;
    _cache[spriteId] = await decodeUiImage(bytes);
  }

  Future<void> loadAll(Iterable<SpriteDef> sprites) async {
    for (final s in sprites) {
      await load(s.id);
    }
  }

  void invalidate(String spriteId) => _cache.remove(spriteId);

  void clear() => _cache.clear();
}
