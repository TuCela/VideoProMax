// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../bili/prefs.dart';
import '../ui/fade_through.dart';
import '../ui/glass_surface.dart';
import '../ui/home_page.dart';
import '../ui/settings_panel.dart';
import '../ui/settings_page.dart';
import '../ui/surface_settings.dart';
import '../ui/theme/app_theme.dart';
import '../ui/wallpaper.dart';
import 'app_destination.dart';
import 'theme_controller.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

AppDestination _initialDestination() {
  return switch (Platform.environment['VIDEOHUB_PAGE']) {
    'history' => AppDestination.history,
    'downloads' => AppDestination.downloads,
    'space' => AppDestination.space,
    'settings' => AppDestination.settings,
    _ => AppDestination.home,
  };
}

class _AppShellState extends State<AppShell> {
  final AppPrefs _prefs = AppPrefs();
  final ValueNotifier<AppDestination> _destination =
      ValueNotifier<AppDestination>(_initialDestination());
  final ValueNotifier<int> _downloadCount = ValueNotifier<int>(0);
  final ValueNotifier<bool> _settingsPanelOpen = ValueNotifier<bool>(false);
  final ValueNotifier<String> _platform = ValueNotifier<String>('bili');

  /// 进入整页设置前所在的目的地。返回时恢复到这里，而不是一律回主页
  /// —— 从下载 / 历史 / UP空间点进设置的人应该回到原来的页面。
  AppDestination? _settingsReturnTo;

  Timer? _dayNightTimer;

  @override
  void initState() {
    super.initState();
    // 壁纸设置存在 prefs 里：先读配置，再让环境变量覆盖（截图/回归用）。
    unawaited(
      _prefs.load().then((_) {
        _syncWallpaper();
        ThemeController.instance.restore(_prefs.themeMode);
        _platform.value = _prefs.platform;
        SurfaceSettings.instance.update(_prefs.surfaceOpacity);
        WallpaperSettings.instance.applyEnvironmentOverride();
      }),
    );
    // 跟随时间切换日夜时，每 5 分钟重算一次，避免长时间挂机后不切换。
    _dayNightTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      if (mounted) setState(() {});
    });
  }

  void _syncWallpaper() {
    final settings = WallpaperSettings.instance;
    settings.update(
      settings.state.value.copyWith(
        styleId: _prefs.wallpaperId,
        intensity: _prefs.wallpaperIntensity,
        auto: _prefs.wallpaperAuto,
        manualDay: _prefs.wallpaperDay,
      ),
    );
  }

  @override
  void dispose() {
    _dayNightTimer?.cancel();
    _downloadCount.dispose();
    _settingsPanelOpen.dispose();
    _destination.dispose();
    _platform.dispose();
    super.dispose();
  }

  void _select(AppDestination destination) {
    _settingsPanelOpen.value = false;
    if (destination == AppDestination.settings) {
      // 从非设置页切进设置：记住来路，供设置页返回按钮使用。
      if (_destination.value != AppDestination.settings) {
        _settingsReturnTo = _destination.value;
      }
    } else {
      // 主动切到别的页面，旧的返回点就失效了。
      _settingsReturnTo = null;
    }
    _destination.value = destination;
  }

  void _changePlatform(String code) {
    if (_platform.value == code) return;
    _platform.value = code;
    _prefs.platform = code;
    unawaited(_prefs.save());
  }

  void _openFullSettings() {
    _settingsPanelOpen.value = false;
    if (_destination.value != AppDestination.settings) {
      _settingsReturnTo = _destination.value;
    }
    _destination.value = AppDestination.settings;
  }

  /// 从整页设置返回：回到进入前的页面，没有记录时才退回主页。
  void _closeFullSettings() {
    _destination.value = _settingsReturnTo ?? AppDestination.home;
    _settingsReturnTo = null;
  }

  void _showHelp() {
    showDialog<void>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: SurfaceSettings.instance.color,
        title: const Text('Video Pro Max'),
        content: const Text(
          'Windows 桌面端视频客户端\n当前版本：0.3.0\n视频来源：哔哩哔哩',
          style: TextStyle(fontSize: 12, height: 1.8),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('关闭'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 壁纸铺满整个窗口；正文落在统一的半透明底板上，不透明度与壁纸
    // 解耦，换任何壁纸都能保持对比度。底板变化时整窗重建即时生效。
    return ValueListenableBuilder<double>(
      valueListenable: SurfaceSettings.instance.opacity,
      builder: (context, _, __) {
        return ValueListenableBuilder<bool>(
          valueListenable: _settingsPanelOpen,
          builder: (context, panelOpen, _) {
            return ValueListenableBuilder<WallpaperState>(
              valueListenable: WallpaperSettings.instance.state,
              builder: (context, wallpaper, _) {
                return Scaffold(
                  backgroundColor: Colors.transparent,
                  body: WallpaperBackground(
                    state: wallpaper,
                    isDay: wallpaper.isDayAt(DateTime.now()),
                    child: Stack(
                      children: [
                        Row(
                          children: [
                            _Sidebar(
                              destination: _destination,
                              downloadCount: _downloadCount,
                              platform: _platform,
                              onSelect: _select,
                              onSettings: () =>
                                  _settingsPanelOpen.value = !panelOpen,
                              onPlatformChanged: _changePlatform,
                              onHelp: _showHelp,
                            ),
                            Expanded(
                              // 导航状态必须在这里被监听：IndexedStack 的
                              // index 只在构建时求值，不监听 _destination
                              // 的话，返回和侧栏切页都不会触发重建（表现
                              // 就是点了没反应）。
                              child: ValueListenableBuilder<AppDestination>(
                                valueListenable: _destination,
                                builder: (context, current, _) {
                                  return FadeThroughIndexedStack(
                                    index:
                                        current == AppDestination.settings
                                        ? 1
                                        : 0,
                                    children: [
                                      HomePage(
                                        destination: _destination,
                                        prefs: _prefs,
                                        platformNotifier: _platform,
                                        onDownloadCountChanged: (count) =>
                                            _downloadCount.value = count,
                                      ),
                                      SettingsPage(
                                        prefs: _prefs,
                                        onBack: _closeFullSettings,
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ],
                        ),
                        if (panelOpen) ...[
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () =>
                                  _settingsPanelOpen.value = false,
                            ),
                          ),
                          Positioned(
                            left: 90,
                            top: 100,
                            child: Focus(
                              autofocus: true,
                              onKeyEvent: (node, event) {
                                if (event is KeyDownEvent &&
                                    event.logicalKey ==
                                        LogicalKeyboardKey.escape) {
                                  _settingsPanelOpen.value = false;
                                  return KeyEventResult.handled;
                                }
                                return KeyEventResult.ignored;
                              },
                              child: SizedBox(
                                width: 320,
                                height: 426,
                                child: WallpaperSettingsPanel(
                                  prefs: _prefs,
                                  onClose: () =>
                                      _settingsPanelOpen.value = false,
                                  onOpenFullSettings: _openFullSettings,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              },
            );
          },
        );
      },
    );
  }
}

class _Sidebar extends StatelessWidget {
  const _Sidebar({
    required this.destination,
    required this.downloadCount,
    required this.platform,
    required this.onSelect,
    required this.onSettings,
    required this.onPlatformChanged,
    required this.onHelp,
  });

  final ValueListenable<AppDestination> destination;
  final ValueListenable<int> downloadCount;
  final ValueListenable<String> platform;
  final ValueChanged<AppDestination> onSelect;
  final VoidCallback onSettings;
  final ValueChanged<String> onPlatformChanged;
  final VoidCallback onHelp;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 78,
      child: GlassSurface(
        level: GlassLevel.navigation,
        borderRadius: BorderRadius.zero,
        shadow: false,
        child: ValueListenableBuilder<AppDestination>(
          valueListenable: destination,
          builder: (context, current, _) {
            return Column(
              children: [
                const SizedBox(height: 12),
                ValueListenableBuilder<String>(
                  valueListenable: platform,
                  builder: (context, current, _) => _PlatformSwitcher(
                    platform: current,
                    onChanged: onPlatformChanged,
                  ),
                ),
                const SizedBox(height: 18),
                for (final item in const [
                  (AppDestination.home, Icons.home_outlined),
                  (AppDestination.history, Icons.history),
                  (AppDestination.downloads, Icons.download_outlined),
                  (AppDestination.space, Icons.people_outline),
                ])
                  _NavItem(
                    destination: item.$1,
                    icon: item.$2,
                    selected: current == item.$1,
                    downloadCount: downloadCount,
                    onTap: () => onSelect(item.$1),
                  ),
                const Spacer(),
                IconButton(
                  tooltip: '设置',
                  onPressed: onSettings,
                  icon: Icon(
                    Icons.settings_outlined,
                    size: 19,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                IconButton(
                  tooltip: '帮助',
                  onPressed: onHelp,
                  icon: Icon(
                    Icons.help_outline,
                    size: 19,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 12),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PlatformSwitcher extends StatelessWidget {
  const _PlatformSwitcher({required this.platform, required this.onChanged});

  final String platform;
  final ValueChanged<String> onChanged;

  static const Map<String, String> _labels = {
    'bili': '哔哩哔哩',
    'youtube': 'YouTube',
    'other': '其他平台',
  };

  static Color _color(String value) => switch (value) {
    'bili' => const Color(0xFFFB7299),
    'youtube' => const Color(0xFFFF0033),
    _ => const Color(0xFF657086),
  };

  static IconData _icon(String value) => switch (value) {
    'bili' => Icons.tv_outlined,
    'youtube' => Icons.play_circle_fill,
    _ => Icons.video_collection_outlined,
  };

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: '切换视频源（当前：${_labels[platform] ?? '其他平台'}）',
      color: context.glass.overlayFill,
      padding: EdgeInsets.zero,
      onSelected: onChanged,
      itemBuilder: (_) => [
        for (final entry in _labels.entries)
          PopupMenuItem<String>(
            value: entry.key,
            child: Row(
              children: [
                Icon(_icon(entry.key), size: 15, color: _color(entry.key)),
                const SizedBox(width: 8),
                Text(entry.value, style: const TextStyle(fontSize: 12)),
                const Spacer(),
                if (entry.key == platform)
                  Icon(
                    Icons.check,
                    size: 14,
                    color: Theme.of(context).colorScheme.primary,
                  ),
              ],
            ),
          ),
      ],
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: _color(platform),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0x2EFFFFFF)),
          boxShadow: const [
            BoxShadow(
              color: Color(0x33000000),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Icon(_icon(platform), size: 20, color: Colors.white),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.destination,
    required this.icon,
    required this.selected,
    required this.downloadCount,
    required this.onTap,
  });

  final AppDestination destination;
  final IconData icon;
  final bool selected;
  final ValueListenable<int> downloadCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 140),
          width: 62,
          height: 54,
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: 0.16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              if (selected)
                Positioned(
                  left: -8,
                  top: 14,
                  child: Container(
                    width: 3,
                    height: 26,
                    decoration: BoxDecoration(
                      color: scheme.primary,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      icon,
                      size: 19,
                      color: selected
                          ? scheme.primary
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(height: 5),
                    Text(
                      destination.label,
                      style: TextStyle(
                        fontSize: 9,
                        color: selected
                            ? scheme.primary
                            : scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (destination == AppDestination.downloads)
                ValueListenableBuilder<int>(
                  valueListenable: downloadCount,
                  builder: (context, count, _) {
                    if (count <= 0) return const SizedBox.shrink();
                    return Positioned(
                      top: 6,
                      right: 9,
                      child: Container(
                        constraints: const BoxConstraints(minWidth: 15),
                        height: 15,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: scheme.primary,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '$count',
                          style: const TextStyle(
                            fontSize: 8,
                            height: 1,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }
}
