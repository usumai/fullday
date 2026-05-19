import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/project_repository.dart';
import 'state/editor_state.dart';
import 'ui/home_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FulldayApp());
}

class FulldayApp extends StatelessWidget {
  const FulldayApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => EditorState(ProjectRepository()),
      child: MaterialApp(
        title: 'Fullday',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          useMaterial3: true,
          colorSchemeSeed: const Color(0xFF2E7D32),
          brightness: Brightness.dark,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
