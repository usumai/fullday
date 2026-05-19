import 'package:flutter_test/flutter_test.dart';
import 'package:fullday/models/game_map.dart';
import 'package:fullday/models/project.dart';
import 'package:fullday/models/terrain_type.dart';

void main() {
  test('GameMap resize preserves overlapping terrain', () {
    final m = GameMap(id: 'm', name: 'M', cols: 3, rows: 3);
    m.terrain[0][0] = 'grass';
    m.terrain[2][2] = 'sand';
    m.resize(2, 2);
    expect(m.cols, 2);
    expect(m.rows, 2);
    expect(m.terrain[0][0], 'grass');
    expect(m.terrain.length, 2);
  });

  test('Project JSON round-trips', () {
    final p = Project(name: 'World')
      ..terrains.add(TerrainType(id: 't1', name: 'Grass', color: 0xFF00FF00))
      ..maps.add(GameMap(id: 'm1', name: 'Isle', cols: 4, rows: 4));
    p.maps.first.terrain[1][1] = 't1';

    final restored = Project.fromJson(p.toJson());
    expect(restored.name, 'World');
    expect(restored.terrains.single.name, 'Grass');
    expect(restored.maps.single.terrain[1][1], 't1');
    expect(restored.maps.single.terrain[0][0], isNull);
  });
}
