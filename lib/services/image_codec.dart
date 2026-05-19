import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;

/// In-memory editable pixel buffer for the sprite editor. Pixels are
/// 0xAARRGGBB ints, row-major, length == width * height.
class PixelBuffer {
  PixelBuffer(this.width, this.height, List<int>? pixels)
      : pixels = pixels ?? List<int>.filled(width * height, 0x00000000);

  final int width;
  final int height;
  final List<int> pixels;

  int get(int x, int y) => pixels[y * width + x];
  void set(int x, int y, int argb) => pixels[y * width + x] = argb;

  PixelBuffer clone() => PixelBuffer(width, height, List<int>.from(pixels));
}

/// Encode an ARGB pixel buffer to PNG bytes (the on-disk sprite format).
Uint8List encodePng(PixelBuffer buf) {
  final image = img.Image(width: buf.width, height: buf.height, numChannels: 4);
  for (var y = 0; y < buf.height; y++) {
    for (var x = 0; x < buf.width; x++) {
      final c = buf.get(x, y);
      image.setPixelRgba(
        x,
        y,
        (c >> 16) & 0xFF,
        (c >> 8) & 0xFF,
        c & 0xFF,
        (c >> 24) & 0xFF,
      );
    }
  }
  return img.encodePng(image);
}

/// Decode PNG bytes back into an editable ARGB pixel buffer.
PixelBuffer decodePngToBuffer(Uint8List bytes) {
  final image = img.decodePng(bytes);
  if (image == null) return PixelBuffer(1, 1, null);
  final out = List<int>.filled(image.width * image.height, 0);
  for (var y = 0; y < image.height; y++) {
    for (var x = 0; x < image.width; x++) {
      final p = image.getPixel(x, y);
      out[y * image.width + x] = (p.a.toInt() << 24) |
          (p.r.toInt() << 16) |
          (p.g.toInt() << 8) |
          p.b.toInt();
    }
  }
  return PixelBuffer(image.width, image.height, out);
}

/// Decode PNG bytes into a GPU [ui.Image] for rendering (Flame + painters).
Future<ui.Image> decodeUiImage(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  final frame = await codec.getNextFrame();
  return frame.image;
}
