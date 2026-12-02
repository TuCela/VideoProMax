// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';

import 'app/app_shell.dart';
import 'app/theme_controller.dart';
import 'bili/data_migration.dart';
import 'bili/prefs.dart';
import 'ui/font_settings.dart';
import 'ui/theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  // App rename changed the support dir; move old data over before starting.
  await migrateLegacyData();
  final prefs = AppPrefs();
  await prefs.load();
  ThemeController.instance.init();
  ThemeController.instance.restore(prefs.themeMode);
  runApp(const VideoHubApp());
}

class VideoHubApp extends StatelessWidget {
  const VideoHubApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeController.instance.mode,
      builder: (_, themeMode, __) {
        return ValueListenableBuilder<int>(
          valueListenable: FontSettings.instance.delta,
          builder: (_, __, ___) {
            return MaterialApp(
              title: 'Video Pro Max',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: themeMode,
              themeAnimationDuration: const Duration(milliseconds: 220),
              themeAnimationCurve: Curves.easeOutCubic,
              builder: (context, child) {
                return MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(FontSettings.instance.scaler),
                  ),
                  child: child ?? const SizedBox.shrink(),
                );
              },
              home: const AppShell(),
            );
          },
        );
      },
    );
  }
}
