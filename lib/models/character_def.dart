/// Layer 3 content. Characters/NPCs move over the terrain + asset layers.
/// Exactly one character per map flagged `isPlayer` is controlled in play
/// mode; the rest are static NPCs for now.
class CharacterDef {
  CharacterDef({
    required this.id,
    required this.name,
    required this.color,
    this.spriteId,
    this.isPlayer = false,
    this.speed = 80,
  });

  final String id;
  String name;

  /// Fallback ARGB color drawn when no sprite is assigned.
  int color;
  String? spriteId;
  bool isPlayer;

  /// Movement speed in pixels/second (play mode, player only).
  double speed;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'color': color,
        'spriteId': spriteId,
        'isPlayer': isPlayer,
        'speed': speed,
      };

  factory CharacterDef.fromJson(Map<String, dynamic> j) => CharacterDef(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Character',
        color: (j['color'] as num?)?.toInt() ?? 0xFFE91E63,
        spriteId: j['spriteId'] as String?,
        isPlayer: j['isPlayer'] as bool? ?? false,
        speed: (j['speed'] as num?)?.toDouble() ?? 80,
      );
}
