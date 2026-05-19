import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../state/editor_state.dart';
import 'asset_manager_screen.dart';
import 'character_manager_screen.dart';
import 'map_editor_screen.dart';
import 'map_layout_screen.dart';
import 'sprite_manager_screen.dart';
import 'terrain_manager_screen.dart';

class BuildShell extends StatefulWidget {
  const BuildShell({super.key});

  @override
  State<BuildShell> createState() => _BuildShellState();
}

class _BuildShellState extends State<BuildShell> {
  int _index = 0;

  static const _sections = <(String, IconData)>[
    ('Map Layout', Icons.grid_on),
    ('Map Editor', Icons.brush),
    ('Terrain', Icons.terrain),
    ('Assets', Icons.park),
    ('Characters', Icons.directions_walk),
    ('Sprites', Icons.image),
  ];

  Widget _body() {
    switch (_index) {
      case 0:
        return const MapLayoutScreen();
      case 1:
        return const MapEditorScreen();
      case 2:
        return const TerrainManagerScreen();
      case 3:
        return const AssetManagerScreen();
      case 4:
        return const CharacterManagerScreen();
      default:
        return const SpriteManagerScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<EditorState>();
    final wide = MediaQuery.of(context).size.width >= 900;
    return Scaffold(
      appBar: AppBar(
        title: Text('Build — ${_sections[_index].$1}'),
        actions: [
          if (state.dirty)
            const Padding(
              padding: EdgeInsets.only(right: 8),
              child: Center(child: Text('● unsaved')),
            ),
          IconButton(
            icon: const Icon(Icons.save),
            tooltip: 'Save project',
            onPressed: () async {
              await context.read<EditorState>().save();
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                      content: Text('Project saved'),
                      duration: Duration(seconds: 1)),
                );
              }
            },
          ),
        ],
      ),
      body: Row(
        children: [
          NavigationRail(
            extended: wide,
            selectedIndex: _index,
            labelType: wide
                ? NavigationRailLabelType.none
                : NavigationRailLabelType.all,
            onDestinationSelected: (i) => setState(() => _index = i),
            destinations: [
              for (final s in _sections)
                NavigationRailDestination(
                  icon: Icon(s.$2),
                  label: Text(s.$1),
                ),
            ],
          ),
          const VerticalDivider(width: 1),
          Expanded(child: _body()),
        ],
      ),
    );
  }
}
