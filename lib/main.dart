import 'package:flutter/material.dart';

import 'src/screens/home_shell.dart';
import 'src/state/atlas_controller.dart';
import 'src/theme/atlas_theme.dart';

void main() {
  runApp(const AtlasApp());
}

class AtlasApp extends StatefulWidget {
  const AtlasApp({super.key});

  @override
  State<AtlasApp> createState() => _AtlasAppState();
}

class _AtlasAppState extends State<AtlasApp> {
  late final AtlasController controller = AtlasController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) controller.initialize();
    });
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final accent = AtlasAccent.values[controller.accentIndex];
        return MaterialApp(
          title: 'Atlas',
          debugShowCheckedModeBanner: false,
          theme: AtlasTheme.light(accent),
          darkTheme: AtlasTheme.dark(accent),
          themeMode: controller.isDark ? ThemeMode.dark : ThemeMode.light,
          home: AtlasHomeShell(controller: controller),
        );
      },
    );
  }
}
