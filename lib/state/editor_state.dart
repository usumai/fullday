import 'package:flutter/foundation.dart';

import '../models/asset_def.dart';
import '../models/character_def.dart';
import '../models/game_map.dart';
import '../models/ids.dart';
import '../models/map_instances.dart';
import '../models/project.dart';
import '../models/sprite_def.dart';
import '../models/terrain_type.dart';
import '../services/default_content.dart';
import '../services/image_codec.dart';
import '../services/project_repository.dart';
import '../services/sprite_image_cache.dart';

enum EditorLayer { terrain, asset, character }

enum EditorTool { paint, erase }

/// Single source of truth for the loaded project and the editor's
/// selection/tool state. Mutations mark the project dirty; [save] persists.
class EditorState extends ChangeNotifier {
  EditorState(this.repo) : spriteCache = SpriteImageCache(repo);

  final ProjectRepository repo;
  final SpriteImageCache spriteCache;

  Project? project;
  String? _currentMapId;

  EditorLayer activeLayer = EditorLayer.terrain;
  EditorTool tool = EditorTool.paint;
  String? selectedTerrainId;
  String? selectedAssetId;
  String? selectedCharacterId;

  bool dirty = false;
  bool busy = false;

  bool get hasProject => project != null;

  GameMap? get currentMap {
    final p = project;
    if (p == null) return null;
    for (final m in p.maps) {
      if (m.id == _currentMapId) return m;
    }
    return p.maps.isEmpty ? null : p.maps.first;
  }

  set currentMap(GameMap? m) {
    _currentMapId = m?.id;
    notifyListeners();
  }

  // --- project lifecycle ---

  Future<List<String>> listProjects() => repo.listProjects();

  Future<void> createProject(String name) async {
    busy = true;
    notifyListeners();
    final p = await createDefaultProject(repo, name);
    await _adopt(p);
  }

  Future<void> createBlankProject(String name) async {
    busy = true;
    notifyListeners();
    final p = Project(name: name);
    await repo.saveProject(p);
    await _adopt(p);
  }

  Future<void> openProject(String name) async {
    busy = true;
    notifyListeners();
    final p = await repo.loadProject(name);
    await _adopt(p);
  }

  Future<void> _adopt(Project p) async {
    project = p;
    _currentMapId = p.maps.isNotEmpty ? p.maps.first.id : null;
    selectedTerrainId = p.terrains.isNotEmpty ? p.terrains.first.id : null;
    selectedAssetId = p.assets.isNotEmpty ? p.assets.first.id : null;
    selectedCharacterId =
        p.characters.isNotEmpty ? p.characters.first.id : null;
    spriteCache.clear();
    spriteCache.projectName = p.name;
    await spriteCache.loadAll(p.sprites);
    dirty = false;
    busy = false;
    notifyListeners();
  }

  void closeProject() {
    project = null;
    _currentMapId = null;
    spriteCache.clear();
    notifyListeners();
  }

  Future<void> save() async {
    final p = project;
    if (p == null) return;
    await repo.saveProject(p);
    dirty = false;
    notifyListeners();
  }

  void _touch() {
    dirty = true;
    notifyListeners();
  }

  /// Call after mutating a def's fields in-place (managers/editors).
  void markDirty() => _touch();

  // --- maps ---

  GameMap addMap(String name, int cols, int rows, int cellSize) {
    final m = GameMap(
        id: newId('map'),
        name: name,
        cols: cols,
        rows: rows,
        cellSize: cellSize);
    project!.maps.add(m);
    _currentMapId = m.id;
    _touch();
    return m;
  }

  void deleteMap(GameMap m) {
    project!.maps.remove(m);
    if (_currentMapId == m.id) {
      _currentMapId =
          project!.maps.isNotEmpty ? project!.maps.first.id : null;
    }
    _touch();
  }

  void renameMap(GameMap m, String name) {
    m.name = name;
    _touch();
  }

  void resizeMap(GameMap m, int cols, int rows, int cellSize) {
    m.resize(cols, rows);
    m.cellSize = cellSize;
    _touch();
  }

  // --- terrain defs ---

  TerrainType addTerrain(String name) {
    final t = TerrainType(
        id: newId('ter'), name: name, color: 0xFF8BC34A);
    project!.terrains.add(t);
    selectedTerrainId = t.id;
    _touch();
    return t;
  }

  void deleteTerrain(TerrainType t) {
    project!.terrains.remove(t);
    for (final m in project!.maps) {
      for (final row in m.terrain) {
        for (var x = 0; x < row.length; x++) {
          if (row[x] == t.id) row[x] = null;
        }
      }
    }
    if (selectedTerrainId == t.id) {
      selectedTerrainId = project!.terrains.isNotEmpty
          ? project!.terrains.first.id
          : null;
    }
    _touch();
  }

  // --- asset defs ---

  AssetDef addAsset(String name) {
    final a = AssetDef(id: newId('ast'), name: name, color: 0xFF795548);
    project!.assets.add(a);
    selectedAssetId = a.id;
    _touch();
    return a;
  }

  void deleteAsset(AssetDef a) {
    project!.assets.remove(a);
    for (final m in project!.maps) {
      m.assets.removeWhere((i) => i.defId == a.id);
    }
    if (selectedAssetId == a.id) {
      selectedAssetId =
          project!.assets.isNotEmpty ? project!.assets.first.id : null;
    }
    _touch();
  }

  // --- character defs ---

  CharacterDef addCharacter(String name) {
    final c =
        CharacterDef(id: newId('chr'), name: name, color: 0xFFE91E63);
    project!.characters.add(c);
    selectedCharacterId = c.id;
    _touch();
    return c;
  }

  void deleteCharacter(CharacterDef c) {
    project!.characters.remove(c);
    for (final m in project!.maps) {
      m.characters.removeWhere((i) => i.defId == c.id);
    }
    if (selectedCharacterId == c.id) {
      selectedCharacterId = project!.characters.isNotEmpty
          ? project!.characters.first.id
          : null;
    }
    _touch();
  }

  // --- sprites ---

  Future<SpriteDef> addSprite(
      String name, int w, int h, int frames) async {
    final def = SpriteDef(
      id: newId('spr'),
      name: name,
      frameWidth: w,
      frameHeight: h,
      frameCount: frames,
    );
    project!.sprites.add(def);
    final blank =
        PixelBuffer(def.sheetWidth, def.sheetHeight, null); // transparent
    await repo.writeSpritePng(project!.name, def.id, encodePng(blank));
    await spriteCache.load(def.id);
    _touch();
    return def;
  }

  Future<void> deleteSprite(SpriteDef s) async {
    project!.sprites.remove(s);
    for (final t in project!.terrains) {
      if (t.spriteId == s.id) t.spriteId = null;
    }
    for (final a in project!.assets) {
      if (a.spriteId == s.id) a.spriteId = null;
    }
    for (final c in project!.characters) {
      if (c.spriteId == s.id) c.spriteId = null;
    }
    await repo.deleteSpritePng(project!.name, s.id);
    spriteCache.invalidate(s.id);
    _touch();
  }

  Future<PixelBuffer> loadSpritePixels(SpriteDef s) async {
    final bytes = await repo.readSpritePng(project!.name, s.id);
    if (bytes == null) {
      return PixelBuffer(s.sheetWidth, s.sheetHeight, null);
    }
    return decodePngToBuffer(bytes);
  }

  Future<void> saveSpritePixels(SpriteDef s, PixelBuffer buf) async {
    await repo.writeSpritePng(project!.name, s.id, encodePng(buf));
    spriteCache.invalidate(s.id);
    await spriteCache.load(s.id);
    _touch();
  }

  /// Refresh metadata + decoded image after editing sprite dimensions.
  Future<void> refreshSprite(SpriteDef s) async {
    spriteCache.invalidate(s.id);
    await spriteCache.load(s.id);
    _touch();
  }

  // --- map painting ---

  void paintTerrainCell(int cx, int cy) {
    final m = currentMap;
    if (m == null || !m.inBounds(cx, cy)) return;
    m.terrain[cy][cx] =
        tool == EditorTool.erase ? null : selectedTerrainId;
    _touch();
  }

  void placeAsset(int cx, int cy) {
    final m = currentMap;
    final p = project;
    if (m == null || p == null || !m.inBounds(cx, cy)) return;
    if (tool == EditorTool.erase) {
      removeAssetAt(cx, cy);
      return;
    }
    final def = p.asset(selectedAssetId);
    if (def == null) return;
    if (cx + def.footprintW > m.cols || cy + def.footprintH > m.rows) {
      return; // doesn't fit
    }
    // clear anything overlapping the new footprint
    m.assets.removeWhere((i) {
      final d = p.asset(i.defId);
      if (d == null) return true;
      final ox = i.cx, oy = i.cy;
      final overlapX = ox < cx + def.footprintW && ox + d.footprintW > cx;
      final overlapY = oy < cy + def.footprintH && oy + d.footprintH > cy;
      return overlapX && overlapY;
    });
    m.assets.add(AssetInstance(defId: def.id, cx: cx, cy: cy));
    _touch();
  }

  void removeAssetAt(int cx, int cy) {
    final m = currentMap;
    final p = project;
    if (m == null || p == null) return;
    m.assets.removeWhere((i) {
      final d = p.asset(i.defId);
      final w = d?.footprintW ?? 1;
      final h = d?.footprintH ?? 1;
      return cx >= i.cx && cx < i.cx + w && cy >= i.cy && cy < i.cy + h;
    });
    _touch();
  }

  void placeCharacter(int cx, int cy) {
    final m = currentMap;
    if (m == null || !m.inBounds(cx, cy)) return;
    if (tool == EditorTool.erase) {
      removeCharacterAt(cx, cy);
      return;
    }
    if (selectedCharacterId == null) return;
    m.characters
        .removeWhere((c) => c.cx == cx && c.cy == cy);
    m.characters.add(
        CharacterInstance(defId: selectedCharacterId!, cx: cx, cy: cy));
    _touch();
  }

  void removeCharacterAt(int cx, int cy) {
    final m = currentMap;
    if (m == null) return;
    m.characters.removeWhere((c) => c.cx == cx && c.cy == cy);
    _touch();
  }

  void setLayer(EditorLayer l) {
    activeLayer = l;
    notifyListeners();
  }

  void setTool(EditorTool t) {
    tool = t;
    notifyListeners();
  }

  void selectTerrain(String id) {
    selectedTerrainId = id;
    notifyListeners();
  }

  void selectAsset(String id) {
    selectedAssetId = id;
    notifyListeners();
  }

  void selectCharacter(String id) {
    selectedCharacterId = id;
    notifyListeners();
  }
}
