import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';

import '../models/project.dart';

/// Loads/saves projects as JSON + PNG files under the app documents dir:
///
///   `{documents}/fullday_projects/{project}/project.json`
///   `{documents}/fullday_projects/{project}/sprites/{spriteId}.png`
class ProjectRepository {
  static String sanitize(String name) {
    final s = name.trim().replaceAll(RegExp(r'[^A-Za-z0-9 _-]'), '_');
    return s.isEmpty ? 'untitled' : s;
  }

  Future<Directory> _root() async {
    final docs = await getApplicationDocumentsDirectory();
    final root = Directory('${docs.path}/fullday_projects');
    if (!root.existsSync()) root.createSync(recursive: true);
    return root;
  }

  Future<Directory> _projectDir(String name) async {
    final root = await _root();
    final dir = Directory('${root.path}/${sanitize(name)}');
    if (!dir.existsSync()) dir.createSync(recursive: true);
    final sprites = Directory('${dir.path}/sprites');
    if (!sprites.existsSync()) sprites.createSync(recursive: true);
    return dir;
  }

  Future<List<String>> listProjects() async {
    final root = await _root();
    final names = <String>[];
    for (final entity in root.listSync()) {
      if (entity is Directory) {
        final manifest = File('${entity.path}/project.json');
        if (manifest.existsSync()) {
          try {
            final j = jsonDecode(manifest.readAsStringSync())
                as Map<String, dynamic>;
            names.add(j['name'] as String? ?? entity.uri.pathSegments
                .where((s) => s.isNotEmpty)
                .last);
          } catch (_) {/* skip corrupt */}
        }
      }
    }
    names.sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return names;
  }

  Future<bool> exists(String name) async {
    final root = await _root();
    return File('${root.path}/${sanitize(name)}/project.json').existsSync();
  }

  Future<Project> loadProject(String name) async {
    final dir = await _projectDir(name);
    final file = File('${dir.path}/project.json');
    final j = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    return Project.fromJson(j);
  }

  Future<void> saveProject(Project project) async {
    final dir = await _projectDir(project.name);
    final file = File('${dir.path}/project.json');
    file.writeAsStringSync(
      const JsonEncoder.withIndent('  ').convert(project.toJson()),
    );
  }

  Future<void> deleteProject(String name) async {
    final root = await _root();
    final dir = Directory('${root.path}/${sanitize(name)}');
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  }

  Future<File> _spriteFile(String projectName, String spriteId) async {
    final dir = await _projectDir(projectName);
    return File('${dir.path}/sprites/$spriteId.png');
  }

  Future<void> writeSpritePng(
      String projectName, String spriteId, Uint8List bytes) async {
    final f = await _spriteFile(projectName, spriteId);
    f.writeAsBytesSync(bytes);
  }

  Future<Uint8List?> readSpritePng(String projectName, String spriteId) async {
    final f = await _spriteFile(projectName, spriteId);
    if (!f.existsSync()) return null;
    return f.readAsBytesSync();
  }

  Future<void> deleteSpritePng(String projectName, String spriteId) async {
    final f = await _spriteFile(projectName, spriteId);
    if (f.existsSync()) f.deleteSync();
  }
}
