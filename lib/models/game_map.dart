import 'ids.dart';
import 'map_instances.dart';

/// A single map: a [cols] x [rows] grid of [cellSize]px cells with three
/// layers — terrain (per-cell ids), assets, and characters.
class GameMap {
  GameMap({
    required this.id,
    required this.name,
    required this.cols,
    required this.rows,
    this.cellSize = 16,
    List<List<String?>>? terrain,
    List<AssetInstance>? assets,
    List<CharacterInstance>? characters,
  })  : terrain = terrain ?? _emptyTerrain(cols, rows),
        assets = assets ?? [],
        characters = characters ?? [];

  final String id;
  String name;
  int cols;
  int rows;
  int cellSize;

  /// [rows][cols] grid of terrain-type ids (null = empty cell).
  List<List<String?>> terrain;
  List<AssetInstance> assets;
  List<CharacterInstance> characters;

  double get pixelWidth => (cols * cellSize).toDouble();
  double get pixelHeight => (rows * cellSize).toDouble();

  static List<List<String?>> _emptyTerrain(int cols, int rows) =>
      List.generate(rows, (_) => List<String?>.filled(cols, null));

  bool inBounds(int cx, int cy) =>
      cx >= 0 && cy >= 0 && cx < cols && cy < rows;

  /// Resize preserving overlapping cells and dropping out-of-range instances.
  void resize(int newCols, int newRows) {
    final next = _emptyTerrain(newCols, newRows);
    for (var y = 0; y < newRows && y < rows; y++) {
      for (var x = 0; x < newCols && x < cols; x++) {
        next[y][x] = terrain[y][x];
      }
    }
    terrain = next;
    cols = newCols;
    rows = newRows;
    assets.removeWhere((a) => a.cx >= cols || a.cy >= rows);
    characters.removeWhere((c) => c.cx >= cols || c.cy >= rows);
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'cols': cols,
        'rows': rows,
        'cellSize': cellSize,
        // Flattened row-major; '' encodes an empty cell.
        'terrain': [
          for (final row in terrain) [for (final c in row) c ?? '']
        ],
        'assets': assets.map((a) => a.toJson()).toList(),
        'characters': characters.map((c) => c.toJson()).toList(),
      };

  factory GameMap.fromJson(Map<String, dynamic> j) {
    final cols = (j['cols'] as num).toInt();
    final rows = (j['rows'] as num).toInt();
    final rawTerrain = (j['terrain'] as List?) ?? const [];
    final terrain = _emptyTerrain(cols, rows);
    for (var y = 0; y < rows && y < rawTerrain.length; y++) {
      final row = rawTerrain[y] as List;
      for (var x = 0; x < cols && x < row.length; x++) {
        final v = row[x] as String;
        if (v.isNotEmpty) terrain[y][x] = v;
      }
    }
    return GameMap(
      id: j['id'] as String? ?? newId('map'),
      name: j['name'] as String? ?? 'Map',
      cols: cols,
      rows: rows,
      cellSize: (j['cellSize'] as num?)?.toInt() ?? 16,
      terrain: terrain,
      assets: ((j['assets'] as List?) ?? const [])
          .map((e) => AssetInstance.fromJson(e as Map<String, dynamic>))
          .toList(),
      characters: ((j['characters'] as List?) ?? const [])
          .map((e) => CharacterInstance.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
