import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/theme/auralis_theme.dart';
import 'presentation/controllers/settings_controller.dart';
import 'presentation/shell/auralis_shell.dart';

class AuralisApp extends StatelessWidget {
  const AuralisApp({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    return MaterialApp(
      title: 'Auralis',
      debugShowCheckedModeBanner: false,
      theme: AuralisTheme.build(
        settings.themeId,
        settings.darkMode ? Brightness.dark : Brightness.light,
      ),
      themeAnimationDuration: const Duration(milliseconds: 240),
      themeAnimationCurve: const Cubic(0.2, 0, 0, 1),
      home: const AuralisShell(),
    );
  }
}
