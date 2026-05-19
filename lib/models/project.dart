import 'asset_def.dart';
import 'character_def.dart';
import 'game_map.dart';
import 'sprite_def.dart';
import 'terrain_type.dart';

/// Top-level container persisted as `<project>/project.json`. Sprite pixel
/// data lives alongside it as PNG files under `<project>/sprites/`.
class Project {
  Project({
    required this.name,
    List<SpriteDef>? sprites,
    List<TerrainType>? terrains,
    List<AssetDef>? assets,
    List<CharacterDef>? characters,
    List<GameMap>? maps,
  })  : sprites = sprites ?? [],
        terrains = terrains ?? [],
        assets = assets ?? [],
        characters = characters ?? [],
        maps = maps ?? [];

  String name;
  List<SpriteDef> sprites;
  List<TerrainType> terrains;
  List<AssetDef> assets;
  List<CharacterDef> characters;
  List<GameMap> maps;

  SpriteDef? sprite(String? id) {
    if (id == null) return null;
    for (final s in sprites) {
      if (s.id == id) return s;
    }
    return null;
  }

  TerrainType? terrain(String? id) {
    if (id == null) return null;
    for (final t in terrains) {
      if (t.id == id) return t;
    }
    return null;
  }

  AssetDef? asset(String? id) {
    if (id == null) return null;
    for (final a in assets) {
      if (a.id == id) return a;
    }
    return null;
  }

  CharacterDef? character(String? id) {
    if (id == null) return null;
    for (final c in characters) {
      if (c.id == id) return c;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'sprites': sprites.map((s) => s.toJson()).toList(),
        'terrains': terrains.map((t) => t.toJson()).toList(),
        'assets': assets.map((a) => a.toJson()).toList(),
        'characters': characters.map((c) => c.toJson()).toList(),
        'maps': maps.map((m) => m.toJson()).toList(),
      };

  factory Project.fromJson(Map<String, dynamic> j) => Project(
        name: j['name'] as String? ?? 'Project',
        sprites: ((j['sprites'] as List?) ?? const [])
            .map((e) => SpriteDef.fromJson(e as Map<String, dynamic>))
            .toList(),
        terrains: ((j['terrains'] as List?) ?? const [])
            .map((e) => TerrainType.fromJson(e as Map<String, dynamic>))
            .toList(),
        assets: ((j['assets'] as List?) ?? const [])
            .map((e) => AssetDef.fromJson(e as Map<String, dynamic>))
            .toList(),
        characters: ((j['characters'] as List?) ?? const [])
            .map((e) => CharacterDef.fromJson(e as Map<String, dynamic>))
            .toList(),
        maps: ((j['maps'] as List?) ?? const [])
            .map((e) => GameMap.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
