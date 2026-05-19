import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/editor_state.dart';

/// Draws a sprite's first frame (or a solid fallback color) into a box.
class SpriteThumb extends StatelessWidget {
  const SpriteThumb({
    super.key,
    required this.spriteId,
    required this.fallbackColor,
    this.size = 40,
    this.frameWidth,
  });

  final String? spriteId;
  final int fallbackColor;
  final double size;

  /// If set, only the first [frameWidth]-wide frame is drawn.
  final int? frameWidth;

  @override
  Widget build(BuildContext context) {
    final cache = context.read<EditorState>().spriteCache;
    final img = cache.peek(spriteId);
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _ThumbPainter(img, Color(fallbackColor), frameWidth),
      ),
    );
  }
}

class _ThumbPainter extends CustomPainter {
  _ThumbPainter(this.image, this.fallback, this.frameWidth);

  final ui.Image? image;
  final Color fallback;
  final int? frameWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final border = Paint()
      ..style = PaintingStyle.stroke
      ..color = Colors.white24;
    final img = image;
    if (img == null) {
      canvas.drawRect(rect, Paint()..color = fallback);
    } else {
      final fw = (frameWidth ?? img.width).toDouble();
      final fh = img.height.toDouble();
      // Fit the first frame into the box preserving aspect ratio.
      final scale =
          (size.width / fw).clamp(0.0, size.height / fh);
      final dw = fw * scale;
      final dh = fh * scale;
      final dst = Rect.fromLTWH(
        (size.width - dw) / 2,
        (size.height - dh) / 2,
        dw,
        dh,
      );
      canvas.drawImageRect(
        img,
        Rect.fromLTWH(0, 0, fw, fh),
        dst,
        Paint()..filterQuality = FilterQuality.none,
      );
    }
    canvas.drawRect(rect, border);
  }

  @override
  bool shouldRepaint(covariant _ThumbPainter old) =>
      old.image != image ||
      old.fallback != fallback ||
      old.frameWidth != frameWidth;
}
