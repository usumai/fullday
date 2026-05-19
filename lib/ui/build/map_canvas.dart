import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../models/game_map.dart';
import '../../models/project.dart';
import '../../services/sprite_image_cache.dart';

/// Renders the three map layers + grid. Used by the editor; the same draw
/// routine backs the Flame play-mode background composite.
class MapPainter extends CustomPainter {
  MapPainter({
    required this.map,
    required this.project,
    required this.cache,
    this.showGrid = true,
    this.drawCharacters = true,
    this.repaint,
  }) : super(repaint: repaint);

  final GameMap map;
  final Project project;
  final SpriteImageCache cache;
  final bool showGrid;
  final bool drawCharacters;
  final Listenable? repaint;

  void _drawSprite(
      Canvas canvas, ui.Image img, int frameW, Rect dst) {
    final src = Rect.fromLTWH(
        0, 0, frameW.toDouble(), img.height.toDouble());
    canvas.drawImageRect(img, src, dst,
        Paint()..filterQuality = FilterQuality.none);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cs = map.cellSize.toDouble();

    canvas.drawRect(
      Rect.fromLTWH(0, 0, map.pixelWidth, map.pixelHeight),
      Paint()..color = const Color(0xFF1A1A1A),
    );

    // Layer 1: terrain
    for (var y = 0; y < map.rows; y++) {
      for (var x = 0; x < map.cols; x++) {
        final id = map.terrain[y][x];
        if (id == null) continue;
        final t = project.terrain(id);
        if (t == null) continue;
        final dst = Rect.fromLTWH(x * cs, y * cs, cs, cs);
        final img = cache.peek(t.spriteId);
        final sdef = project.sprite(t.spriteId);
        if (img != null && sdef != null) {
          _drawSprite(canvas, img, sdef.frameWidth, dst);
        } else {
          canvas.drawRect(dst, Paint()..color = Color(t.color));
        }
      }
    }

    // Layer 2: assets (drawn back-to-front by row for slight depth)
    final assets = [...map.assets]
      ..sort((a, b) => a.cy.compareTo(b.cy));
    for (final inst in assets) {
      final def = project.asset(inst.defId);
      if (def == null) continue;
      final dst = Rect.fromLTWH(
        inst.cx * cs,
        inst.cy * cs,
        def.footprintW * cs,
        def.footprintH * cs,
      );
      final img = cache.peek(def.spriteId);
      final sdef = project.sprite(def.spriteId);
      if (img != null && sdef != null) {
        _drawSprite(canvas, img, sdef.frameWidth, dst);
      } else {
        canvas.drawRect(dst, Paint()..color = Color(def.color));
      }
    }

    // Layer 3: characters
    if (drawCharacters) {
      for (final inst in map.characters) {
        final def = project.character(inst.defId);
        if (def == null) continue;
        final dst = Rect.fromLTWH(inst.cx * cs, inst.cy * cs, cs, cs);
        final img = cache.peek(def.spriteId);
        final sdef = project.sprite(def.spriteId);
        if (img != null && sdef != null) {
          _drawSprite(canvas, img, sdef.frameWidth, dst);
        } else {
          canvas.drawOval(dst, Paint()..color = Color(def.color));
        }
        if (def.isPlayer) {
          canvas.drawRect(
            dst.deflate(0.5),
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 1
              ..color = Colors.amberAccent,
          );
        }
      }
    }

    // Grid overlay
    if (showGrid) {
      final grid = Paint()
        ..color = Colors.white.withValues(alpha: 0.12)
        ..strokeWidth = 0.5;
      for (var x = 0; x <= map.cols; x++) {
        canvas.drawLine(
            Offset(x * cs, 0), Offset(x * cs, map.pixelHeight), grid);
      }
      for (var y = 0; y <= map.rows; y++) {
        canvas.drawLine(
            Offset(0, y * cs), Offset(map.pixelWidth, y * cs), grid);
      }
    }
  }

  @override
  bool shouldRepaint(covariant MapPainter old) => true;
}
