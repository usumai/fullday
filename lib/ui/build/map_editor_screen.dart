import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/game_map.dart';
import '../../state/editor_state.dart';
import '../widgets/sprite_thumb.dart';
import 'map_canvas.dart';

class MapEditorScreen extends StatefulWidget {
  const MapEditorScreen({super.key});

  @override
  State<MapEditorScreen> createState() => _MapEditorScreenState();
}

class _MapEditorScreenState extends State<MapEditorScreen> {
  final _tc = TransformationController();
  bool _drawMode = true;

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  void _zoom(double factor) {
    final m = _tc.value.clone()..scaleByDouble(factor, factor, 1, 1);
    _tc.value = m;
  }

  void _applyAt(EditorState state, GameMap map, Offset local) {
    final cx = (local.dx / map.cellSize).floor();
    final cy = (local.dy / map.cellSize).floor();
    if (!map.inBounds(cx, cy)) return;
    switch (state.activeLayer) {
      case EditorLayer.terrain:
        state.paintTerrainCell(cx, cy);
      case EditorLayer.asset:
        state.placeAsset(cx, cy);
      case EditorLayer.character:
        state.placeCharacter(cx, cy);
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final map = state.currentMap;
    if (map == null) {
      return const Center(
          child: Text('No map selected. Create one in Map Layout.'));
    }
    return Row(
      children: [
        SizedBox(
          width: 250,
          child: _Palette(state: state),
        ),
        const VerticalDivider(width: 1),
        Expanded(
          child: Column(
            children: [
              _Toolbar(
                drawMode: _drawMode,
                onModeChanged: (v) => setState(() => _drawMode = v),
                onZoomIn: () => _zoom(1.2),
                onZoomOut: () => _zoom(1 / 1.2),
                onReset: () => _tc.value = Matrix4.identity(),
              ),
              Expanded(
                child: ColoredBox(
                  color: const Color(0xFF101010),
                  child: InteractiveViewer(
                    transformationController: _tc,
                    constrained: false,
                    panEnabled: !_drawMode,
                    scaleEnabled: !_drawMode,
                    minScale: 0.1,
                    maxScale: 12,
                    boundaryMargin: const EdgeInsets.all(2000),
                    child: SizedBox(
                      width: map.pixelWidth,
                      height: map.pixelHeight,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: _drawMode
                            ? (d) => _applyAt(
                                state, map, d.localPosition)
                            : null,
                        onPanStart: _drawMode
                            ? (d) => _applyAt(
                                state, map, d.localPosition)
                            : null,
                        onPanUpdate: _drawMode
                            ? (d) => _applyAt(
                                state, map, d.localPosition)
                            : null,
                        child: CustomPaint(
                          painter: MapPainter(
                            map: map,
                            project: state.project!,
                            cache: state.spriteCache,
                            repaint: state,
                          ),
                          size: Size(map.pixelWidth, map.pixelHeight),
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
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.drawMode,
    required this.onModeChanged,
    required this.onZoomIn,
    required this.onZoomOut,
    required this.onReset,
  });

  final bool drawMode;
  final ValueChanged<bool> onModeChanged;
  final VoidCallback onZoomIn;
  final VoidCallback onZoomOut;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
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
              selected: {drawMode},
              onSelectionChanged: (s) => onModeChanged(s.first),
            ),
            const Spacer(),
            IconButton(
                onPressed: onZoomOut,
                icon: const Icon(Icons.zoom_out)),
            IconButton(
                onPressed: onReset,
                icon: const Icon(Icons.fit_screen)),
            IconButton(
                onPressed: onZoomIn,
                icon: const Icon(Icons.zoom_in)),
          ],
        ),
      ),
    );
  }
}

class _Palette extends StatelessWidget {
  const _Palette({required this.state});
  final EditorState state;

  @override
  Widget build(BuildContext context) {
    final project = state.project!;
    return ListView(
      padding: const EdgeInsets.all(8),
      children: [
        Text('Layer', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        SegmentedButton<EditorLayer>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
                value: EditorLayer.terrain,
                icon: Icon(Icons.terrain),
                tooltip: 'Terrain'),
            ButtonSegment(
                value: EditorLayer.asset,
                icon: Icon(Icons.park),
                tooltip: 'Assets'),
            ButtonSegment(
                value: EditorLayer.character,
                icon: Icon(Icons.directions_walk),
                tooltip: 'Characters'),
          ],
          selected: {state.activeLayer},
          onSelectionChanged: (s) => state.setLayer(s.first),
        ),
        const SizedBox(height: 12),
        Text('Tool', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        SegmentedButton<EditorTool>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
                value: EditorTool.paint,
                icon: Icon(Icons.edit),
                label: Text('Place')),
            ButtonSegment(
                value: EditorTool.erase,
                icon: Icon(Icons.cleaning_services),
                label: Text('Erase')),
          ],
          selected: {state.tool},
          onSelectionChanged: (s) => state.setTool(s.first),
        ),
        const Divider(height: 24),
        if (state.activeLayer == EditorLayer.terrain)
          ..._items(
            context,
            [
              for (final t in project.terrains)
                _PaletteItem(t.id, t.name, t.spriteId, t.color,
                    t.isTransition ? 'edge' : null),
            ],
            state.selectedTerrainId,
            state.selectTerrain,
          )
        else if (state.activeLayer == EditorLayer.asset)
          ..._items(
            context,
            [
              for (final a in project.assets)
                _PaletteItem(a.id, a.name, a.spriteId, a.color,
                    '${a.footprintW}x${a.footprintH}'),
            ],
            state.selectedAssetId,
            state.selectAsset,
          )
        else
          ..._items(
            context,
            [
              for (final c in project.characters)
                _PaletteItem(c.id, c.name, c.spriteId, c.color,
                    c.isPlayer ? 'player' : null),
            ],
            state.selectedCharacterId,
            state.selectCharacter,
          ),
      ],
    );
  }

  List<Widget> _items(BuildContext context, List<_PaletteItem> items,
      String? selectedId, ValueChanged<String> onSelect) {
    if (items.isEmpty) {
      return const [
        Padding(
          padding: EdgeInsets.all(8),
          child: Text('Nothing here yet — add some in its manager tab.'),
        )
      ];
    }
    return [
      for (final it in items)
        Card(
          color: it.id == selectedId
              ? Theme.of(context).colorScheme.primaryContainer
              : null,
          child: ListTile(
            dense: true,
            leading: SpriteThumb(
                spriteId: it.spriteId,
                fallbackColor: it.color,
                size: 32),
            title: Text(it.name, overflow: TextOverflow.ellipsis),
            subtitle: it.tag == null ? null : Text(it.tag!),
            onTap: () => onSelect(it.id),
          ),
        ),
    ];
  }
}

class _PaletteItem {
  _PaletteItem(this.id, this.name, this.spriteId, this.color, this.tag);
  final String id;
  final String name;
  final String? spriteId;
  final int color;
  final String? tag;
}
