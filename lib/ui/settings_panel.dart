// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../bili/prefs.dart';
import 'theme/app_theme.dart';
import 'wallpaper.dart';
import 'surface_settings.dart';

/// 点击左下角设置按钮弹出的紧凑壁纸面板（约 320×426）。
///
/// 只承载壁纸相关设置；字号、播放、弹幕、下载等仍在 [SettingsPage] 整页里。
class WallpaperSettingsPanel extends StatefulWidget {
  const WallpaperSettingsPanel({
    super.key,
    required this.prefs,
    required this.onClose,
    required this.onOpenFullSettings,
  });

  final AppPrefs prefs;
  final VoidCallback onClose;
  final VoidCallback onOpenFullSettings;

  @override
  State<WallpaperSettingsPanel> createState() => _WallpaperSettingsPanelState();
}

class _WallpaperSettingsPanelState extends State<WallpaperSettingsPanel> {
  @override
  void initState() {
    super.initState();
    unawaited(
      widget.prefs.load().then((_) {
        if (mounted) setState(() {});
      }),
    );
  }

  void _apply(void Function() update) {
    setState(update);
    unawaited(widget.prefs.save());
  }

  void _syncWallpaper() {
    final settings = WallpaperSettings.instance;
    settings.update(
      settings.state.value.copyWith(
        styleId: widget.prefs.wallpaperId,
        intensity: widget.prefs.wallpaperIntensity,
        auto: widget.prefs.wallpaperAuto,
        manualDay: widget.prefs.wallpaperDay,
      ),
    );
  }

  bool _previewIsDay(WallpaperStyle style) {
    if (!style.dayNight) return false;
    if (widget.prefs.wallpaperAuto) {
      final hour = DateTime.now().hour;
      return hour >= 7 && hour < 19;
    }
    return widget.prefs.wallpaperDay;
  }

  /// 当前壁纸的强度上限：浅色到 1.0，深色与原 6 套到 0.7。
  double get _intensityMax =>
      wallpaperStyleById(widget.prefs.wallpaperId)?.maxIntensity ?? 0.7;

  Widget _wallpaperTile(WallpaperStyle style) {
    final selected = widget.prefs.wallpaperId == style.id;
    final isDay = style.dayNight && _previewIsDay(style);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _apply(() {
        widget.prefs.wallpaperId = style.id;
        // 每套壁纸都有自己的最佳强度：切换时按推荐值初始化，
        // 否则浅色壁纸沿用深色的 0.40 会整幅发灰。
        final recommended = style.recommendedOpacity;
        if (recommended != null) {
          widget.prefs.wallpaperIntensity = recommended;
        } else {
          widget.prefs.wallpaperIntensity = widget.prefs.wallpaperIntensity
              .clamp(0.0, style.maxIntensity);
        }
        _syncWallpaper();
      }),
      child: Container(
        width: 143,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: SurfaceSettings.instance.color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: selected ? Theme.of(context).colorScheme.primary : context.glass.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                height: 36,
                width: double.infinity,
                child: WallpaperCanvas(
                  style: style,
                  isDay: isDay,
                  intensity: 0.92,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                Text(
                  style.name,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
                if (style.dayNight) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 1),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(3),
                    ),
                    child: Text(
                      '日/夜',
                      style: TextStyle(fontSize: 9, color: Theme.of(context).colorScheme.primary),
                    ),
                  ),
                ],
                const Spacer(),
                if (selected)
                  Icon(
                    Icons.check_circle,
                    size: 12,
                    color: Theme.of(context).colorScheme.primary,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayNightSwitch() {
    final on = widget.prefs.wallpaperAuto;
    return GestureDetector(
      onTap: () => _apply(() {
        widget.prefs.wallpaperAuto = !on;
        _syncWallpaper();
      }),
      child: Container(
        width: 30,
        height: 17,
        padding: const EdgeInsets.all(2),
        decoration: BoxDecoration(
          color: on ? Theme.of(context).colorScheme.primary : context.glass.border,
          borderRadius: BorderRadius.circular(9),
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 140),
          alignment: on ? Alignment.centerRight : Alignment.centerLeft,
          child: const DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
            ),
            child: SizedBox(width: 13, height: 13),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // 背景取面板下方那一块主页（壁纸 + 列表）：先高斯模糊，
    // 再叠统一的半透明底板 —— 既保留壁纸色调，又不会被下层文字干扰。
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Material(
          color: context.glass.overlayFill,
          child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 42,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: [
                  Container(
                    width: 20,
                    height: 20,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF1B2433),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      '设',
                      style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '设置',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    '即时生效',
                    style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    tooltip: '关闭',
                    onPressed: widget.onClose,
                    icon: Icon(
                      Icons.close,
                      size: 15,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(width: 20, height: 20),
                  ),
                ],
              ),
            ),
          ),
          Divider(height: 1, color: context.glass.border),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '壁纸',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Theme.of(context).colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '点击缩略图即时预览 · 自动保存',
                    style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final style in kWallpaperStyles) _wallpaperTile(style),
                    ],
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => _apply(() {
                      widget.prefs.wallpaperId = '';
                      _syncWallpaper();
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: widget.prefs.wallpaperId.isEmpty
                            ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16).withValues(alpha: 0.6)
                            : SurfaceSettings.instance.color,
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color: widget.prefs.wallpaperId.isEmpty
                              ? Theme.of(context).colorScheme.primary
                              : context.glass.border,
                        ),
                      ),
                      child: Text(
                        '关闭壁纸 · 只用纯底色',
                        style: TextStyle(
                          fontSize: 11,
                          color: widget.prefs.wallpaperId.isEmpty
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Divider(height: 1, color: context.glass.border),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Text(
                        '背景强度',
                        style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      const Spacer(),
                      Text(
                        widget.prefs.wallpaperIntensity.toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    min: 0,
                    max: _intensityMax,
                    value: widget.prefs.wallpaperIntensity.clamp(
                      0.0,
                      _intensityMax,
                    ),
                    onChanged: (value) => _apply(() {
                      widget.prefs.wallpaperIntensity = value;
                      _syncWallpaper();
                    }),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Text(
                        '内容底板不透明度',
                        style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurface),
                      ),
                      const Spacer(),
                      Text(
                        widget.prefs.surfaceOpacity.toStringAsFixed(2),
                        style: TextStyle(
                          fontSize: 11,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    min: SurfaceSettings.minOpacity,
                    max: SurfaceSettings.maxOpacity,
                    value: widget.prefs.surfaceOpacity,
                    onChanged: (value) => _apply(() {
                      widget.prefs.surfaceOpacity = value;
                      SurfaceSettings.instance.update(value);
                    }),
                  ),
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '跟随时间切换日间 / 夜间',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                        ),
                      ),
                      _dayNightSwitch(),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '7:00–19:00 日间',
                    style: TextStyle(fontSize: 10, color: Theme.of(context).colorScheme.onSurfaceVariant),
                  ),
                  if (!widget.prefs.wallpaperAuto &&
                      (wallpaperStyleById(widget.prefs.wallpaperId)?.dayNight ??
                          false)) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final entry
                            in const {false: '夜间', true: '日间'}.entries)
                          ChoiceChip(
                            label: Text(entry.value),
                            selected: widget.prefs.wallpaperDay == entry.key,
                            onSelected: (_) => _apply(() {
                              widget.prefs.wallpaperDay = entry.key;
                              _syncWallpaper();
                            }),
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
          Divider(height: 1, color: context.glass.border),
          InkWell(
            onTap: widget.onOpenFullSettings,
            child: SizedBox(
              height: 36,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Text(
                      '完整设置',
                      style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.primary),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.arrow_forward,
                      size: 13,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
          ),
        ),
      ),
    );
  }
}
