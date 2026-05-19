import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/sprite_def.dart';
import '../../services/image_codec.dart';
import '../../state/editor_state.dart';
import '../widgets/pickers.dart';

enum _Tool { pencil, eraser, fill }

class SpriteEditorScreen extends StatefulWidget {
  const SpriteEditorScreen({super.key, required this.sprite});
  final SpriteDef sprite;

  @override
  State<SpriteEditorScreen> createState() => _SpriteEditorScreenState();
}

class _SpriteEditorScreenState extends State<SpriteEditorScreen> {
  PixelBuffer? _buf;
  final _version = ValueNotifier<int>(0);
  final _tc = TransformationController();

  _Tool _tool = _Tool.pencil;
  int _color = 0xFF000000;
  int _pixelSize = 16;
  bool _drawMode = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<EditorState>();
    final buf = await state.loadSpritePixels(widget.sprite);
    if (!mounted) return;
    setState(() {
      _buf = buf;
      _pixelSize = (520 / buf.width).floor().clamp(1, 40);
    });
  }

  @override
  void dispose() {
    _version.dispose();
    _tc.dispose();
    super.dispose();
  }

  void _apply(Offset local) {
    final buf = _buf;
    if (buf == null) return;
    final x = (local.dx / _pixelSize).floor();
    final y = (local.dy / _pixelSize).floor();
    if (x < 0 || y < 0 || x >= buf.width || y >= buf.height) return;
    switch (_tool) {
      case _Tool.pencil:
        buf.set(x, y, _color);
      case _Tool.eraser:
        buf.set(x, y, 0x00000000);
      case _Tool.fill:
        _flood(buf, x, y, buf.get(x, y), _color);
    }
    _version.value++;
  }

  void _flood(PixelBuffer buf, int x, int y, int target, int replacement) {
    if (target == replacement) return;
    final stack = <List<int>>[
      [x, y]
    ];
    while (stack.isNotEmpty) {
      final p = stack.removeLast();
      final px = p[0], py = p[1];
      if (px < 0 || py < 0 || px >= buf.width || py >= buf.height) continue;
      if (buf.get(px, py) != target) continue;
      buf.set(px, py, replacement);
      stack.add([px + 1, py]);
      stack.add([px - 1, py]);
      stack.add([px, py + 1]);
      stack.add([px, py - 1]);
    }
  }

  Future<void> _save() async {
    final buf = _buf;
    if (buf == null) return;
    setState(() => _saving = true);
    await context.read<EditorState>().saveSpritePixels(widget.sprite, buf);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('Sprite saved'), duration: Duration(seconds: 1)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final buf = _buf;
    final s = widget.sprite;
    return Scaffold(
      appBar: AppBar(
        title: Text('Sprite — ${s.name}'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2)),
            )
          else
            IconButton(
                onPressed: _save,
                icon: const Icon(Icons.save),
                tooltip: 'Save'),
        ],
      ),
      body: buf == null
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                SizedBox(width: 190, child: _sidePanel(s)),
                const VerticalDivider(width: 1),
                Expanded(
                  child: Column(
                    children: [
                      _toolbar(),
                      Expanded(
                        child: ColoredBox(
                          color: const Color(0xFF101010),
                          child: InteractiveViewer(
                            transformationController: _tc,
                            constrained: false,
                            panEnabled: !_drawMode,
                            scaleEnabled: !_drawMode,
                            minScale: 0.2,
                            maxScale: 8,
                            boundaryMargin:
                                const EdgeInsets.all(1200),
                            child: SizedBox(
                              width: buf.width * _pixelSize.toDouble(),
                              height:
                                  buf.height * _pixelSize.toDouble(),
                              child: GestureDetector(
                                behavior: HitTestBehavior.opaque,
                                onTapDown: _drawMode
                                    ? (d) => _apply(d.localPosition)
                                    : null,
                                onPanStart: _drawMode
                                    ? (d) => _apply(d.localPosition)
                                    : null,
                                onPanUpdate: _drawMode
                                    ? (d) => _apply(d.localPosition)
                                    : null,
                                child: CustomPaint(
                                  painter: _PixelPainter(
                                    buf,
                                    _pixelSize,
                                    s.frameWidth,
                                    _version,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Widget _toolbar() {
    return Material(
      elevation: 1,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                    value: true,
                    icon: Icon(Icons.brush),
                    label: Text('Draw')),
                ButtonSegment(
                    value: false,
                    icon: Icon(Icons.pan_tool),
                    label: Text('Move')),
              ],
              selected: {_drawMode},
              onSelectionChanged: (v) =>
                  setState(() => _drawMode = v.first),
            ),
            const Spacer(),
            IconButton(
                onPressed: () => setState(() =>
                    _pixelSize = (_pixelSize - 2).clamp(1, 60)),
                icon: const Icon(Icons.zoom_out)),
            Text('${_pixelSize}px'),
            IconButton(
                onPressed: () => setState(() =>
                    _pixelSize = (_pixelSize + 2).clamp(1, 60)),
                icon: const Icon(Icons.zoom_in)),
          ],
        ),
      ),
    );
  }

  Widget _sidePanel(SpriteDef s) {
    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        Text('Tool', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        SegmentedButton<_Tool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
                value: _Tool.pencil, icon: Icon(Icons.edit)),
            ButtonSegment(
                value: _Tool.eraser,
                icon: Icon(Icons.cleaning_services)),
            ButtonSegment(
                value: _Tool.fill, icon: Icon(Icons.format_color_fill)),
          ],
          selected: {_tool},
          onSelectionChanged: (v) => setState(() => _tool = v.first),
        ),
        const Divider(height: 20),
        Row(
          children: [
            Text('Color',
                style: Theme.of(context).textTheme.labelLarge),
            const SizedBox(width: 8),
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: Color(_color),
                border: Border.all(color: Colors.white24),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final c in kPaletteColors)
              GestureDetector(
                onTap: () => setState(() => _color = c),
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Color(c),
                    border: Border.all(
                      color: c == _color
                          ? Colors.amber
                          : Colors.white24,
                      width: c == _color ? 2 : 1,
                    ),
                  ),
                  child: c == 0x00000000
                      ? const Icon(Icons.block, size: 16)
                      : null,
                ),
              ),
          ],
        ),
        const Divider(height: 20),
        Text('Sheet: ${s.sheetWidth}x${s.sheetHeight}',
            style: const TextStyle(fontSize: 12)),
        Text(
            'Frame ${s.frameWidth}x${s.frameHeight} ×${s.frameCount}',
            style: const TextStyle(fontSize: 12)),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: _resizeDialog,
          icon: const Icon(Icons.aspect_ratio, size: 18),
          label: const Text('Frames & size'),
        ),
      ],
    );
  }

  Future<void> _resizeDialog() async {
    final s = widget.sprite;
    final wC = TextEditingController(text: s.frameWidth.toString());
    final hC = TextEditingController(text: s.frameHeight.toString());
    final fC = TextEditingController(text: s.frameCount.toString());
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Frames & size'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
                controller: wC,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Frame width')),
            TextField(
                controller: hC,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Frame height')),
            TextField(
                controller: fC,
                keyboardType: TextInputType.number,
                decoration:
                    const InputDecoration(labelText: 'Frame count')),
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text('Existing pixels are kept where they overlap.',
                  style: TextStyle(fontSize: 11)),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Apply')),
        ],
      ),
    );
    if (ok != true || _buf == null) return;
    final fw = (int.tryParse(wC.text) ?? s.frameWidth).clamp(1, 256);
    final fh = (int.tryParse(hC.text) ?? s.frameHeight).clamp(1, 256);
    final fc = (int.tryParse(fC.text) ?? s.frameCount).clamp(1, 32);
    final newW = fw * fc;
    final next = PixelBuffer(newW, fh, null);
    final old = _buf!;
    for (var y = 0; y < fh && y < old.height; y++) {
      for (var x = 0; x < newW && x < old.width; x++) {
        next.set(x, y, old.get(x, y));
      }
    }
    s.frameWidth = fw;
    s.frameHeight = fh;
    s.frameCount = fc;
    setState(() {
      _buf = next;
      _pixelSize = (520 / next.width).floor().clamp(1, 40);
    });
    if (!mounted) return;
    final st = context.read<EditorState>();
    await st.saveSpritePixels(s, next);
    await st.refreshSprite(s);
  }
}

class _PixelPainter extends CustomPainter {
  _PixelPainter(this.buf, this.scale, this.frameWidth, Listenable repaint)
      : super(repaint: repaint);

  final PixelBuffer buf;
  final int scale;
  final int frameWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final s = scale.toDouble();
    // checkerboard for transparency
    final c1 = Paint()..color = const Color(0xFF2A2A2A);
    final c2 = Paint()..color = const Color(0xFF3A3A3A);
    for (var y = 0; y < buf.height; y++) {
      for (var x = 0; x < buf.width; x++) {
        final cell = Rect.fromLTWH(x * s, y * s, s, s);
        canvas.drawRect(cell, ((x + y) & 1) == 0 ? c1 : c2);
        final argb = buf.get(x, y);
        if ((argb >> 24) & 0xFF != 0) {
          canvas.drawRect(cell, Paint()..color = Color(argb));
        }
      }
    }
    if (scale >= 6) {
      final grid = Paint()
        ..color = Colors.white.withValues(alpha: 0.08)
        ..strokeWidth = 0.5;
      for (var x = 0; x <= buf.width; x++) {
        canvas.drawLine(
            Offset(x * s, 0), Offset(x * s, buf.height * s), grid);
      }
      for (var y = 0; y <= buf.height; y++) {
        canvas.drawLine(
            Offset(0, y * s), Offset(buf.width * s, y * s), grid);
      }
    }
    // frame dividers
    final fd = Paint()
      ..color = Colors.amberAccent.withValues(alpha: 0.6)
      ..strokeWidth = 1.5;
    for (var fx = frameWidth; fx < buf.width; fx += frameWidth) {
      canvas.drawLine(
          Offset(fx * s, 0), Offset(fx * s, buf.height * s), fd);
    }
  }

  @override
  bool shouldRepaint(covariant _PixelPainter old) =>
      old.buf != buf || old.scale != scale;
}
