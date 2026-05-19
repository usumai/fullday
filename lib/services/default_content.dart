import 'dart:math';

import '../models/asset_def.dart';
import '../models/character_def.dart';
import '../models/game_map.dart';
import '../models/ids.dart';
import '../models/map_instances.dart';
import '../models/project.dart';
import '../models/sprite_def.dart';
import '../models/terrain_type.dart';
import 'image_codec.dart';
import 'project_repository.dart';

// --- tiny procedural pixel-art helpers (16px tiles) ---

void _fill(PixelBuffer b, int color) {
  for (var i = 0; i < b.pixels.length; i++) {
    b.pixels[i] = color;
  }
}

void _rect(PixelBuffer b, int x0, int y0, int x1, int y1, int color) {
  for (var y = y0; y <= y1; y++) {
    for (var x = x0; x <= x1; x++) {
      if (x >= 0 && y >= 0 && x < b.width && y < b.height) b.set(x, y, color);
    }
  }
}

void _speckle(PixelBuffer b, int color, double density, Random rng) {
  for (var y = 0; y < b.height; y++) {
    for (var x = 0; x < b.width; x++) {
      if (rng.nextDouble() < density) b.set(x, y, color);
    }
  }
}

PixelBuffer _grass(Random r) {
  final b = PixelBuffer(16, 16, null);
  _fill(b, 0xFF4CAF50);
  _speckle(b, 0xFF43A047, 0.18, r);
  _speckle(b, 0xFF66BB6A, 0.10, r);
  return b;
}

PixelBuffer _sand(Random r) {
  final b = PixelBuffer(16, 16, null);
  _fill(b, 0xFFE8D8A0);
  _speckle(b, 0xFFDCC987, 0.16, r);
  return b;
}

PixelBuffer _rockTile(Random r) {
  final b = PixelBuffer(16, 16, null);
  _fill(b, 0xFF8D8D8D);
  _speckle(b, 0xFF6F6F6F, 0.20, r);
  _speckle(b, 0xFFA5A5A5, 0.12, r);
  return b;
}

PixelBuffer _beach(Random r) {
  final b = PixelBuffer(16, 16, null);
  _fill(b, 0xFFF2E6BD);
  _speckle(b, 0xFF9CCFE0, 0.10, r);
  return b;
}

/// Diagonal grass<->sand transition tile.
PixelBuffer _grassSand() {
  final b = PixelBuffer(16, 16, null);
  for (var y = 0; y < 16; y++) {
    for (var x = 0; x < 16; x++) {
      b.set(x, y, (x + y) < 16 ? 0xFF4CAF50 : 0xFFE8D8A0);
    }
  }
  return b;
}

PixelBuffer _tree() {
  final b = PixelBuffer(16, 16, null);
  _rect(b, 7, 11, 8, 15, 0xFF6D4C41); // trunk
  _rect(b, 3, 1, 12, 11, 0xFF2E7D32); // canopy
  _rect(b, 4, 0, 11, 1, 0xFF388E3C);
  _rect(b, 5, 4, 7, 6, 0xFF43A047); // highlight
  return b;
}

PixelBuffer _fence() {
  final b = PixelBuffer(16, 16, null);
  _rect(b, 2, 4, 3, 15, 0xFF8D6E63); // posts
  _rect(b, 12, 4, 13, 15, 0xFF8D6E63);
  _rect(b, 0, 6, 15, 7, 0xFFA1887F); // rails
  _rect(b, 0, 11, 15, 12, 0xFFA1887F);
  return b;
}

PixelBuffer _boulder() {
  final b = PixelBuffer(16, 16, null);
  _rect(b, 3, 6, 12, 14, 0xFF9E9E9E);
  _rect(b, 4, 4, 11, 6, 0xFF9E9E9E);
  _rect(b, 5, 7, 7, 9, 0xFFBDBDBD); // highlight
  return b;
}

/// 2x2 house = 32x32 sprite.
PixelBuffer _house() {
  final b = PixelBuffer(32, 32, null);
  _rect(b, 2, 14, 29, 31, 0xFFD7A86E); // walls
  _rect(b, 0, 4, 31, 15, 0xFFB23A2F); // roof
  _rect(b, 13, 21, 18, 31, 0xFF5D4037); // door
  _rect(b, 6, 18, 10, 23, 0xFF8ECae6); // window
  _rect(b, 21, 18, 25, 23, 0xFF8ECae6);
  return b;
}

PixelBuffer _player() {
  final b = PixelBuffer(16, 16, null);
  _rect(b, 5, 1, 10, 6, 0xFFFFCC9C); // head
  _rect(b, 6, 0, 9, 1, 0xFF6D4C41); // hair
  _rect(b, 4, 7, 11, 13, 0xFF1E88E5); // body
  _rect(b, 4, 13, 6, 15, 0xFF3E2723); // legs
  _rect(b, 9, 13, 11, 15, 0xFF3E2723);
  return b;
}

/// Creates a ready-to-play starter project with generated PNG sprites,
/// terrain/asset/character defs and one sample map, then persists it.
Future<Project> createDefaultProject(
    ProjectRepository repo, String name) async {
  final r = Random(42);
  final project = Project(name: name);

  Future<SpriteDef> addSprite(
      String spriteName, PixelBuffer buf) async {
    final def = SpriteDef(
      id: newId('spr'),
      name: spriteName,
      frameWidth: buf.width,
      frameHeight: buf.height,
    );
    project.sprites.add(def);
    await repo.writeSpritePng(name, def.id, encodePng(buf));
    return def;
  }

  final sGrass = await addSprite('Grass', _grass(r));
  final sSand = await addSprite('Sand', _sand(r));
  final sRock = await addSprite('Rock', _rockTile(r));
  final sBeach = await addSprite('Beach', _beach(r));
  final sGrassSand = await addSprite('Grass/Sand edge', _grassSand());
  final sTree = await addSprite('Tree', _tree());
  final sFence = await addSprite('Fence', _fence());
  final sBoulder = await addSprite('Boulder', _boulder());
  final sHouse = await addSprite('House', _house());
  final sPlayer = await addSprite('Hero', _player());

  final tGrass = TerrainType(
      id: newId('ter'), name: 'Grass', color: 0xFF4CAF50, spriteId: sGrass.id);
  final tSand = TerrainType(
      id: newId('ter'), name: 'Sand', color: 0xFFE8D8A0, spriteId: sSand.id);
  final tRock = TerrainType(
      id: newId('ter'), name: 'Rock', color: 0xFF8D8D8D, spriteId: sRock.id);
  final tBeach = TerrainType(
      id: newId('ter'), name: 'Beach', color: 0xFFF2E6BD, spriteId: sBeach.id);
  final tEdge = TerrainType(
      id: newId('ter'),
      name: 'Grass/Sand edge',
      color: 0xFF9CB36A,
      spriteId: sGrassSand.id,
      isTransition: true);
  project.terrains.addAll([tGrass, tSand, tRock, tBeach, tEdge]);

  final aTree = AssetDef(
      id: newId('ast'), name: 'Tree', color: 0xFF2E7D32, spriteId: sTree.id);
  final aFence = AssetDef(
      id: newId('ast'), name: 'Fence', color: 0xFFA1887F, spriteId: sFence.id);
  final aRock = AssetDef(
      id: newId('ast'),
      name: 'Boulder',
      color: 0xFF9E9E9E,
      spriteId: sBoulder.id);
  final aHouse = AssetDef(
      id: newId('ast'),
      name: 'House',
      color: 0xFFB23A2F,
      spriteId: sHouse.id,
      footprintW: 2,
      footprintH: 2);
  project.assets.addAll([aTree, aFence, aRock, aHouse]);

  final cHero = CharacterDef(
      id: newId('chr'),
      name: 'Hero',
      color: 0xFF1E88E5,
      spriteId: sPlayer.id,
      isPlayer: true,
      speed: 90);
  project.characters.add(cHero);

  // Sample map.
  final map = GameMap(
      id: newId('map'), name: 'Starter Isle', cols: 30, rows: 20, cellSize: 16);
  for (var y = 0; y < map.rows; y++) {
    for (var x = 0; x < map.cols; x++) {
      map.terrain[y][x] = tGrass.id;
    }
  }
  // sand beach strip along the bottom
  for (var x = 0; x < map.cols; x++) {
    map.terrain[map.rows - 1][x] = tBeach.id;
    map.terrain[map.rows - 2][x] = tSand.id;
    map.terrain[map.rows - 3][x] = tEdge.id;
  }
  // a rocky patch
  for (var y = 3; y < 7; y++) {
    for (var x = 22; x < 27; x++) {
      map.terrain[y][x] = tRock.id;
    }
  }
  // scattered trees
  for (final p in const [
    [3, 3],
    [5, 8],
    [8, 5],
    [12, 11],
    [18, 4],
    [25, 12]
  ]) {
    map.assets.add(AssetInstance(defId: aTree.id, cx: p[0], cy: p[1]));
  }
  // a fence row
  for (var x = 6; x < 12; x++) {
    map.assets.add(AssetInstance(defId: aFence.id, cx: x, cy: 14));
  }
  // boulders + a house (2x2)
  map.assets.add(AssetInstance(defId: aRock.id, cx: 20, cy: 9));
  map.assets.add(AssetInstance(defId: aRock.id, cx: 21, cy: 10));
  map.assets.add(AssetInstance(defId: aHouse.id, cx: 14, cy: 5));
  // player spawn
  map.characters.add(CharacterInstance(defId: cHero.id, cx: 10, cy: 9));

  project.maps.add(map);

  await repo.saveProject(project);
  return project;
}
