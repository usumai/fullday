import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/character_def.dart';
import '../models/game_map.dart';
import '../models/project.dart';
import '../services/sprite_image_cache.dart';
import '../ui/build/map_canvas.dart';

/// Flame game for Play mode. Terrain + assets are pre-composed into one
/// background image for performance; characters are live components.
class MapGame extends FlameGame {
  MapGame({
    required this.map,
    required this.project,
    required this.cache,
  });

  final GameMap map;
  final Project project;
  final SpriteImageCache cache;

  final Set<int> blocked = {};
  JoystickComponent? joystick;

  Vector2 get joystickDelta => joystick?.relativeDelta ?? Vector2.zero();

  Set<LogicalKeyboardKey> get keys =>
      HardwareKeyboard.instance.logicalKeysPressed;

  @override
  Color backgroundColor() => const Color(0xFF0E0E0E);

  @override
  Future<void> onLoad() async {
    final cs = map.cellSize.toDouble();

    // Solid asset cells -> collision set.
    for (final inst in map.assets) {
      final def = project.asset(inst.defId);
      if (def == null || !def.solid) continue;
      for (var dy = 0; dy < def.footprintH; dy++) {
        for (var dx = 0; dx < def.footprintW; dx++) {
          blocked.add((inst.cy + dy) * map.cols + (inst.cx + dx));
        }
      }
    }

    // Static terrain + asset composite.
    final bg = await _composeBackground();
    world.add(_BackgroundComponent(bg));

    // Characters: NPCs static, one flagged player is controllable.
    CharacterInstanceRef? playerRef;
    for (final ci in map.characters) {
      final def = project.character(ci.defId);
      if (def == null) continue;
      final sdef = project.sprite(def.spriteId);
      if (def.isPlayer && playerRef == null) {
        playerRef = CharacterInstanceRef(ci.cx, ci.cy, def, sdef?.frameWidth,
            sdef?.frameCount ?? 1, sdef?.fps ?? 6);
        continue;
      }
      world.add(_CharacterSprite(
        def: def,
        cache: cache,
        frameWidth: sdef?.frameWidth,
        rect: Rect.fromLTWH(ci.cx * cs, ci.cy * cs, cs, cs),
      ));
    }

    final startCx = playerRef?.cx ?? map.cols ~/ 2;
    final startCy = playerRef?.cy ?? map.rows ~/ 2;
    final player = PlayerComponent(
      game: this,
      def: playerRef?.def,
      cache: cache,
      cellSize: cs,
      frameWidth: playerRef?.frameWidth,
      frameCount: playerRef?.frameCount ?? 1,
      fps: playerRef?.fps ?? 6,
      start: Vector2(startCx * cs, startCy * cs),
    );
    world.add(player);

    camera.viewfinder.zoom = (48.0 / cs).clamp(1.5, 6.0);
    camera.follow(player);

    // Touch controls.
    joystick = JoystickComponent(
      knob: CircleComponent(
          radius: 18, paint: Paint()..color = Colors.white70),
      background: CircleComponent(
          radius: 44, paint: Paint()..color = Colors.white24),
      margin: const EdgeInsets.only(left: 32, bottom: 32),
    );
    camera.viewport.add(joystick!);
  }

  Future<ui.Image> _composeBackground() async {
    final pw = map.pixelWidth.toInt().clamp(1, 60000);
    final ph = map.pixelHeight.toInt().clamp(1, 60000);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);
    MapPainter(
      map: map,
      project: project,
      cache: cache,
      showGrid: false,
      drawCharacters: false,
    ).paint(canvas, Size(pw.toDouble(), ph.toDouble()));
    final picture = recorder.endRecording();
    return picture.toImage(pw, ph);
  }
}

class CharacterInstanceRef {
  CharacterInstanceRef(
      this.cx, this.cy, this.def, this.frameWidth, this.frameCount, this.fps);
  final int cx;
  final int cy;
  final CharacterDef def;
  final int? frameWidth;
  final int frameCount;
  final double fps;
}

class _BackgroundComponent extends PositionComponent {
  _BackgroundComponent(this.image)
      : super(
          position: Vector2.zero(),
          size: Vector2(image.width.toDouble(), image.height.toDouble()),
        );

  final ui.Image image;

  @override
  void render(Canvas canvas) {
    canvas.drawImage(
        image, Offset.zero, Paint()..filterQuality = FilterQuality.none);
  }
}

class _CharacterSprite extends PositionComponent {
  _CharacterSprite({
    required this.def,
    required this.cache,
    required this.frameWidth,
    required Rect rect,
  }) : super(
          position: Vector2(rect.left, rect.top),
          size: Vector2(rect.width, rect.height),
        );

  final CharacterDef def;
  final SpriteImageCache cache;
  final int? frameWidth;

  @override
  void render(Canvas canvas) {
    final img = cache.peek(def.spriteId);
    final dst = Rect.fromLTWH(0, 0, size.x, size.y);
    if (img != null) {
      final fw = (frameWidth ?? img.width).toDouble();
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, fw, img.height.toDouble()),
        dst,
        Paint()..filterQuality = FilterQuality.none,
      );
    } else {
      canvas.drawOval(dst, Paint()..color = Color(def.color));
    }
  }
}

class PlayerComponent extends PositionComponent {
  PlayerComponent({
    required this.game,
    required this.def,
    required this.cache,
    required this.cellSize,
    required Vector2 start,
    required this.frameWidth,
    required this.frameCount,
    required this.fps,
  }) : super(position: start, size: Vector2.all(cellSize), priority: 10);

  final MapGame game;
  final CharacterDef? def;
  final SpriteImageCache cache;
  final double cellSize;
  final int? frameWidth;
  final int frameCount;
  final double fps;

  double _animT = 0;
  int _frame = 0;

  double get speed => def?.speed ?? 90;

  @override
  void update(double dt) {
    super.update(dt);
    var dx = 0.0, dy = 0.0;
    final k = game.keys;
    if (k.contains(LogicalKeyboardKey.arrowLeft) ||
        k.contains(LogicalKeyboardKey.keyA)) {
      dx -= 1;
    }
    if (k.contains(LogicalKeyboardKey.arrowRight) ||
        k.contains(LogicalKeyboardKey.keyD)) {
      dx += 1;
    }
    if (k.contains(LogicalKeyboardKey.arrowUp) ||
        k.contains(LogicalKeyboardKey.keyW)) {
      dy -= 1;
    }
    if (k.contains(LogicalKeyboardKey.arrowDown) ||
        k.contains(LogicalKeyboardKey.keyS)) {
      dy += 1;
    }
    final j = game.joystickDelta;
    dx += j.x;
    dy += j.y;
    if (dx == 0 && dy == 0) return;
    final mag = math.sqrt(dx * dx + dy * dy);
    if (mag > 1) {
      dx /= mag;
      dy /= mag;
    }
    final step = speed * dt;
    _tryMove(dx * step, dy * step);
    _animT += dt;
    if (frameCount > 1 && _animT >= 1 / fps) {
      _animT = 0;
      _frame = (_frame + 1) % frameCount;
    }
  }

  void _tryMove(double mx, double my) {
    final nx = position.x + mx;
    if (!_collides(nx, position.y)) position.x = nx;
    final ny = position.y + my;
    if (!_collides(position.x, ny)) position.y = ny;
    position.x = position.x
        .clamp(0.0, game.map.pixelWidth - size.x)
        .toDouble();
    position.y = position.y
        .clamp(0.0, game.map.pixelHeight - size.y)
        .toDouble();
  }

  bool _collides(double x, double y) {
    final cs = game.map.cellSize;
    final inset = size.x * 0.18;
    final pts = <List<double>>[
      [x + inset, y + inset],
      [x + size.x - inset, y + inset],
      [x + inset, y + size.y - inset],
      [x + size.x - inset, y + size.y - inset],
    ];
    for (final p in pts) {
      final cx = (p[0] / cs).floor();
      final cy = (p[1] / cs).floor();
      if (cx < 0 ||
          cy < 0 ||
          cx >= game.map.cols ||
          cy >= game.map.rows) {
        return true;
      }
      if (game.blocked.contains(cy * game.map.cols + cx)) return true;
    }
    return false;
  }

  @override
  void render(Canvas canvas) {
    final img = cache.peek(def?.spriteId);
    final dst = Rect.fromLTWH(0, 0, size.x, size.y);
    if (img != null) {
      final fw = (frameWidth ?? img.width).toDouble();
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(_frame * fw, 0, fw, img.height.toDouble()),
        dst,
        Paint()..filterQuality = FilterQuality.none,
      );
    } else {
      canvas.drawOval(
          dst, Paint()..color = Color(def?.color ?? 0xFF1E88E5));
    }
  }
}
