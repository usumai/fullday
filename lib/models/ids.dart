import 'dart:math';

final _rng = Random();

/// Short, collision-unlikely id used for sprites/terrain/assets/maps.
String newId(String prefix) {
  final ts = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final r = _rng.nextInt(1 << 20).toRadixString(36);
  return '${prefix}_${ts}_$r';
}
