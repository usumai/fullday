/// A placed asset on the map's layer-2. (cx, cy) is the top-left cell;
/// the asset extends right/down by its definition's footprint.
class AssetInstance {
  AssetInstance({required this.defId, required this.cx, required this.cy});

  String defId;
  int cx;
  int cy;

  Map<String, dynamic> toJson() => {'defId': defId, 'cx': cx, 'cy': cy};

  factory AssetInstance.fromJson(Map<String, dynamic> j) => AssetInstance(
        defId: j['defId'] as String,
        cx: (j['cx'] as num).toInt(),
        cy: (j['cy'] as num).toInt(),
      );
}

/// A placed character/NPC on the map's layer-3, positioned by cell.
class CharacterInstance {
  CharacterInstance({required this.defId, required this.cx, required this.cy});

  String defId;
  int cx;
  int cy;

  Map<String, dynamic> toJson() => {'defId': defId, 'cx': cx, 'cy': cy};

  factory CharacterInstance.fromJson(Map<String, dynamic> j) =>
      CharacterInstance(
        defId: j['defId'] as String,
        cx: (j['cx'] as num).toInt(),
        cy: (j['cy'] as num).toInt(),
      );
}
