/// Layer 2 content. Assets occupy a `footprintW` x `footprintH` block of
/// cells (trees/fences/rocks are usually 1x1, houses larger). `solid`
/// blocks the player in play mode.
class AssetDef {
  AssetDef({
    required this.id,
    required this.name,
    required this.color,
    this.footprintW = 1,
    this.footprintH = 1,
    this.spriteId,
    this.solid = true,
  });

  final String id;
  String name;
  int footprintW;
  int footprintH;

  /// Fallback ARGB color drawn when no sprite is assigned.
  int color;
  String? spriteId;
  bool solid;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'footprintW': footprintW,
        'footprintH': footprintH,
        'color': color,
        'spriteId': spriteId,
        'solid': solid,
      };

  factory AssetDef.fromJson(Map<String, dynamic> j) => AssetDef(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Asset',
        footprintW: (j['footprintW'] as num?)?.toInt() ?? 1,
        footprintH: (j['footprintH'] as num?)?.toInt() ?? 1,
        color: (j['color'] as num?)?.toInt() ?? 0xFF795548,
        spriteId: j['spriteId'] as String?,
        solid: j['solid'] as bool? ?? true,
      );
}
