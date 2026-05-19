/// A sprite is stored on disk as a horizontal PNG spritesheet
/// (`sprites/<id>.png`) of size `frameWidth*frameCount` x `frameHeight`.
/// This is the real runtime format consumed by Flame in play mode.
class SpriteDef {
  SpriteDef({
    required this.id,
    required this.name,
    required this.frameWidth,
    required this.frameHeight,
    this.frameCount = 1,
    this.fps = 6,
  });

  final String id;
  String name;
  int frameWidth;
  int frameHeight;
  int frameCount;

  /// Frames per second when this sprite is animated (frameCount > 1).
  double fps;

  String get fileName => '$id.png';

  int get sheetWidth => frameWidth * frameCount;
  int get sheetHeight => frameHeight;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'frameWidth': frameWidth,
        'frameHeight': frameHeight,
        'frameCount': frameCount,
        'fps': fps,
      };

  factory SpriteDef.fromJson(Map<String, dynamic> j) => SpriteDef(
        id: j['id'] as String,
        name: j['name'] as String? ?? 'Sprite',
        frameWidth: (j['frameWidth'] as num).toInt(),
        frameHeight: (j['frameHeight'] as num).toInt(),
        frameCount: (j['frameCount'] as num?)?.toInt() ?? 1,
        fps: (j['fps'] as num?)?.toDouble() ?? 6,
      );
}
