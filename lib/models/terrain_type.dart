/// Layer 1 content. A terrain type covers a single cell. `isTransition`
/// marks tiles that are meant to blend between two base terrains
/// (e.g. grass->sand edges) so the manager can group them.
class TerrainType {
  TerrainType({
    required this.id,
    required this.name,
    required this.color,
    this.spriteId,
    this.isTransition = false,
  });

  final String id;
  String name;

  /// Fallback ARGB color drawn when no sprite is assigned.
  int color;
  String? spriteId;
  bool isTransition;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': color,
        'spriteId': spriteId,
        'isTransition': isTransition,
      };

  factory TerrainType.fromJson(Map<String, dynamic> j) => TerrainType(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Terrain',
        color: (j['color'] as num?)?.toInt() ?? 0xFF4CAF50,
        spriteId: j['spriteId'] as String?,
        isTransition: j['isTransition'] as bool? ?? false,
      );
}
