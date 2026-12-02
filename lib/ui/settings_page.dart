// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';

import 'package:flutter/material.dart';

import '../app/proxy_settings.dart';
import '../app/theme_controller.dart';
import '../app/window_chrome.dart';
import '../bili/prefs.dart';
import 'font_settings.dart';
import 'glass_surface.dart';
import 'theme/app_theme.dart';
import 'wallpaper.dart';
import 'surface_settings.dart';
import '../yt/cookie_picker.dart';
import '../yt/yt_auth.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, required this.prefs, this.onBack});

  final AppPrefs prefs;
  final VoidCallback? onBack;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final TextEditingController _proxyCtrl;
  late final TextEditingController _ytCookiePathCtrl;

  @override
  void initState() {
    super.initState();
    _proxyCtrl = TextEditingController(text: widget.prefs.proxyUrl);
    _ytCookiePathCtrl = TextEditingController(
      text: YtAuth.instance.cookiePath.value,
    );
    unawaited(
      widget.prefs.load().then((_) {
        if (!mounted) return;
        _proxyCtrl.text = widget.prefs.proxyUrl;
        setState(() {});
      }),
    );
  }

  @override
  void dispose() {
    _proxyCtrl.dispose();
    _ytCookiePathCtrl.dispose();
    super.dispose();
  }

  void _setProxyMode(String mode) {
    _apply(() => widget.prefs.proxyMode = mode);
    unawaited(ProxySettings.instance.apply(widget.prefs, mode: mode));
  }

  void _setProxyUrl(String value) {
    final text = value.trim();
    if (text == widget.prefs.proxyUrl) return;
    _apply(() => widget.prefs.proxyUrl = text);
    unawaited(ProxySettings.instance.apply(widget.prefs, manual: text));
  }

  void _apply(void Function() update) {
    setState(update);
    unawaited(widget.prefs.save());
  }

  void _setFontDelta(int value) {
    final delta = value.clamp(-4, 12);
    _apply(() {
      widget.prefs.fontDelta = delta;
      FontSettings.instance.restore(delta);
    });
  }

  void _setThemeMode(ThemeMode mode) {
    final value = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.system => 'system',
      ThemeMode.dark => 'dark',
    };
    _apply(() {
      widget.prefs.themeMode = value;
      ThemeController.instance.setMode(mode);
    });
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        children: [
          // 顶部条：返回按钮单独放在拖动区之外，点击不会被拖窗手势抢；
          // 标题与右侧空白按住即可拖动窗口，双击最大化。
          SizedBox(
            height: 64,
            child: Row(
              children: [
                if (widget.onBack != null)
                  Padding(
                    padding: const EdgeInsets.only(left: 12),
                    child: IconButton(
                      tooltip: '返回',
                      onPressed: widget.onBack,
                      icon: const Icon(Icons.arrow_back, size: 19),
                    ),
                  ),
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onPanStart: (_) => WindowChrome.drag(),
                    onDoubleTap: () => WindowChrome.maximize(),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: const Text(
                          '设置',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              children: [
          Text(
            '外观、播放、弹幕、下载与视频来源',
            style: TextStyle(fontSize: 12, color: Theme.of(context).colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          _section(
            context,
            icon: Icons.text_fields,
            title: '外观',
            children: [
              const Text('外观模式', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const {
                    'dark': '黑夜',
                    'light': '白天',
                    'system': '跟随系统',
                  }.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: widget.prefs.themeMode == entry.key,
                      onSelected: (_) => _setThemeMode(
                        switch (entry.key) {
                          'light' => ThemeMode.light,
                          'system' => ThemeMode.system,
                          _ => ThemeMode.dark,
                        },
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('全局字号'),
                subtitle: Text('当前 ${14 + widget.prefs.fontDelta}px，点击数值可重置'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: '缩小字体',
                      onPressed: widget.prefs.fontDelta <= -4
                          ? null
                          : () => _setFontDelta(widget.prefs.fontDelta - 1),
                      icon: const Icon(Icons.text_decrease),
                    ),
                    ActionChip(
                      label: Text('${14 + widget.prefs.fontDelta}px'),
                      onPressed: () => _setFontDelta(0),
                    ),
                    IconButton(
                      tooltip: '放大字体',
                      onPressed: widget.prefs.fontDelta >= 12
                          ? null
                          : () => _setFontDelta(widget.prefs.fontDelta + 1),
                      icon: const Icon(Icons.text_increase),
                    ),
                  ],
                ),
              ),
              Slider(
                min: -4,
                max: 12,
                divisions: 16,
                value: widget.prefs.fontDelta.toDouble(),
                onChanged: (value) => _setFontDelta(value.round()),
              ),
              const SizedBox(height: 8),
              _sliderTile(
                title: '内容底板不透明度',
                value: widget.prefs.surfaceOpacity,
                min: SurfaceSettings.minOpacity,
                max: SurfaceSettings.maxOpacity,
                onChanged: (value) => _apply(() {
                  widget.prefs.surfaceOpacity = value;
                  SurfaceSettings.instance.update(value);
                }),
              ),
              Text(
                '正文面板的主题底板，越高越易读；与壁纸风格无关。',
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.wallpaper,
            title: '壁纸',
            children: [
              Text(
                '背景由代码实时绘制，不依赖图片资源；深色 8 套、浅色 8 套，'
                '切换即时生效。浅色壁纸会自动换用浅色底板并把强度提到推荐值。',
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _wallpaperTile(null),
                  for (final style in kWallpaperStyles) _wallpaperTile(style),
                ],
              ),
              const SizedBox(height: 4),
              _sliderTile(
                title: '背景强度',
                value: widget.prefs.wallpaperIntensity,
                // 浅色壁纸要接近全不透明才不发灰，上限放到 1.0；
                // 深色壁纸保持原来的 0.7。
                max: wallpaperStyleById(
                      widget.prefs.wallpaperId,
                    )?.maxIntensity ??
                    0.7,
                onChanged: (value) => _apply(() {
                  widget.prefs.wallpaperIntensity = value;
                  _syncWallpaper();
                }),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('跟随时间切换日间 / 夜间'),
                subtitle: const Text('7:00-19:00 使用日间配色'),
                value: widget.prefs.wallpaperAuto,
                onChanged: (value) => _apply(() {
                  widget.prefs.wallpaperAuto = value;
                  _syncWallpaper();
                }),
              ),
              if (!widget.prefs.wallpaperAuto &&
                  (wallpaperStyleById(widget.prefs.wallpaperId)?.dayNight ??
                      false))
                Wrap(
                  spacing: 8,
                  children: [
                    for (final entry in const {false: '夜间', true: '日间'}.entries)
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
          ),
          _section(
            context,
            icon: Icons.language,
            title: '网络与 YouTube',
            children: [
              Text(
                'YouTube 通常需要代理，B站一般直连即可。代理会同时用于地址解析与视频播放。',
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const {
                    'system': '跟随系统',
                    'manual': '手动',
                    'direct': '直连',
                  }.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: widget.prefs.proxyMode == entry.key,
                      onSelected: (_) => _setProxyMode(entry.key),
                    ),
                ],
              ),
              if (widget.prefs.proxyMode == 'manual') ...[
                const SizedBox(height: 10),
                TextField(
                  controller: _proxyCtrl,
                  decoration: const InputDecoration(
                    isDense: true,
                    labelText: '代理地址',
                    hintText: 'http://127.0.0.1:10808',
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: _setProxyUrl,
                  onTapOutside: (_) => _setProxyUrl(_proxyCtrl.text),
                ),
              ],
              const SizedBox(height: 8),
              ValueListenableBuilder<String>(
                valueListenable: ProxySettings.instance.current,
                builder: (_, value, __) => Text(
                  '当前生效：${value.isEmpty ? '直连' : value}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Text('YouTube 默认画质上限', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final height in const [480, 720, 1080, 1440, 2160])
                    ChoiceChip(
                      label: Text('${height}P'),
                      selected: widget.prefs.ytMaxHeight == height,
                      onSelected: (_) => _apply(
                        () => widget.prefs.ytMaxHeight = height,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '代理带宽不足时高画质会频繁缓冲，按实际线路选择。',
                style: TextStyle(fontSize: 11, color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.play_circle_outline,
            title: '播放',
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('默认音量'),
                subtitle: Text('${widget.prefs.volume.round()}%'),
                trailing: SizedBox(
                  width: 220,
                  child: Slider(
                    value: widget.prefs.volume.clamp(0, 100),
                    max: 100,
                    onChanged: (value) =>
                        _apply(() => widget.prefs.volume = value),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              const Text('画面适配', style: TextStyle(fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [
                  for (final entry in const {
                    'contain': '适应',
                    'cover': '裁剪',
                    'fill': '拉伸',
                  }.entries)
                    ChoiceChip(
                      label: Text(entry.value),
                      selected: widget.prefs.fit == entry.key,
                      onSelected: (_) =>
                          _apply(() => widget.prefs.fit = entry.key),
                    ),
                ],
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.subtitles,
            title: '弹幕',
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('默认开启弹幕'),
                value: widget.prefs.danmakuOn,
                onChanged: (value) =>
                    _apply(() => widget.prefs.danmakuOn = value),
              ),
              _sliderTile(
                title: '透明度',
                value: widget.prefs.danmakuOpacity,
                onChanged: (value) =>
                    _apply(() => widget.prefs.danmakuOpacity = value),
              ),
              _sliderTile(
                title: '字号',
                value: widget.prefs.danmakuScale,
                min: 0.5,
                max: 2,
                onChanged: (value) =>
                    _apply(() => widget.prefs.danmakuScale = value),
              ),
              _sliderTile(
                title: '速度',
                value: widget.prefs.danmakuSpeed,
                min: 0.5,
                max: 2,
                onChanged: (value) =>
                    _apply(() => widget.prefs.danmakuSpeed = value),
              ),
              _sliderTile(
                title: '显示区域',
                value: widget.prefs.danmakuArea,
                min: 0.25,
                max: 1,
                onChanged: (value) =>
                    _apply(() => widget.prefs.danmakuArea = value),
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.download,
            title: '下载',
            children: [
              DropdownButtonFormField<int>(
                initialValue: widget.prefs.downloadQualityId,
                decoration: const InputDecoration(labelText: '默认画质'),
                dropdownColor: AppTheme.readingBase(Theme.of(context).brightness),
                items: const [
                  DropdownMenuItem(value: -1, child: Text('每次询问')),
                  DropdownMenuItem(value: 16, child: Text('360P')),
                  DropdownMenuItem(value: 64, child: Text('720P')),
                  DropdownMenuItem(value: 80, child: Text('1080P')),
                  DropdownMenuItem(value: 116, child: Text('1080P 高码率')),
                  DropdownMenuItem(value: 120, child: Text('4K')),
                ],
                onChanged: (value) {
                  if (value != null) {
                    _apply(() => widget.prefs.downloadQualityId = value);
                  }
                },
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('下载线程数'),
                subtitle: Text('${widget.prefs.downloadThreads} 个线程'),
                trailing: SizedBox(
                  width: 220,
                  child: Slider(
                    min: 1,
                    max: 16,
                    divisions: 15,
                    value: widget.prefs.downloadThreads.toDouble(),
                    onChanged: (value) => _apply(
                      () => widget.prefs.downloadThreads = value.round(),
                    ),
                  ),
                ),
              ),
              DropdownButtonFormField<int>(
                initialValue: widget.prefs.downloadSpeedLimit,
                decoration: const InputDecoration(labelText: '下载限速'),
                dropdownColor: AppTheme.readingBase(Theme.of(context).brightness),
                items: const [
                  DropdownMenuItem(value: 0, child: Text('不限速')),
                  DropdownMenuItem(value: 1024 * 1024, child: Text('1 MB/s')),
                  DropdownMenuItem(
                    value: 3 * 1024 * 1024,
                    child: Text('3 MB/s'),
                  ),
                  DropdownMenuItem(
                    value: 5 * 1024 * 1024,
                    child: Text('5 MB/s'),
                  ),
                ],
                onChanged: (value) {
                  if (value != null) {
                    _apply(() => widget.prefs.downloadSpeedLimit = value);
                  }
                },
              ),
            ],
          ),
          _section(
            context,
            icon: Icons.public,
            title: '视频来源',
            children: [
              const ListTile(
                leading: CircleAvatar(child: Icon(Icons.play_arrow)),
                title: Text('哔哩哔哩'),
                subtitle: Text('当前已接入 · 支持完整功能'),
                trailing: Icon(Icons.check_circle, color: Color(0xFF69DB7C)),
              ),
              const ListTile(
                leading: CircleAvatar(child: Icon(Icons.smart_display)),
                title: Text('YouTube'),
                subtitle: Text('已接入 · 搜索、播放与下载，需要代理'),
                trailing: Icon(Icons.check_circle, color: Color(0xFF69DB7C)),
              ),
              const SizedBox(height: 8),
              _buildYtAuth(),
              const SizedBox(height: 8),
              Text(
                '新平台将通过统一 VideoSource 接口接入，不会在主页中增加平台分支。',
                style: TextStyle(fontSize: 11, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// YouTube 登录区：浏览器一键读取 / 导入 cookies.txt / 验证 / 清除。
  Widget _buildYtAuth() {
    final scheme = Theme.of(context).colorScheme;
    final auth = YtAuth.instance;
    return AnimatedBuilder(
      animation: Listenable.merge([auth.mode, auth.verified]),
      builder: (context, _) {
        final active = auth.isActive;
        return Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: SurfaceSettings.instance.color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: context.glass.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    active ? Icons.check_circle : Icons.info_outline,
                    size: 16,
                    color: active ? scheme.primary : scheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'YouTube 登录：${auth.statusLabel}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: scheme.onSurface,
                    ),
                  ),
                  const Spacer(),
                  if (active)
                    TextButton(
                      onPressed: () => unawaited(_clearYtAuth()),
                      child: const Text('清除', style: TextStyle(fontSize: 11)),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '遇到人机验证时，配置登录凭证可恢复搜索与播放。'
                '凭证仅保存在本机，不会上传。',
                style: TextStyle(
                  fontSize: 11,
                  color: scheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              // 浏览器读取
              Row(
                children: [
                  SizedBox(
                    width: 130,
                    child: DropdownButtonFormField<String>(
                      initialValue: auth.browser.value,
                      decoration: const InputDecoration(
                        labelText: '浏览器',
                        isDense: true,
                      ),
                      dropdownColor: AppTheme.readingBase(scheme.brightness),
                      items: [
                        for (final browser in YtAuth.browsers)
                          DropdownMenuItem(
                            value: browser,
                            child: Text(browser, style: TextStyle(fontSize: 12)),
                          ),
                      ],
                      onChanged: (value) {
                        if (value != null) auth.browser.value = value;
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: () => unawaited(_useBrowserCookies()),
                    child: const Text(
                      '从浏览器读取',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  OutlinedButton.icon(
                    onPressed: () => unawaited(_importCookies()),
                    icon: const Icon(Icons.upload_file, size: 14),
                    label: const Text(
                      '导入 cookies.txt',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: auth.mode.value != YtAuthMode.none
                        ? () => unawaited(_verifyYtAuth())
                        : null,
                    icon: const Icon(Icons.verified_user, size: 14),
                    label: const Text(
                      '验证登录',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // 对话框识别不到文件时，可直接粘贴完整路径导入。
              TextField(
                controller: _ytCookiePathCtrl,
                decoration: InputDecoration(
                  labelText: 'cookies.txt 完整路径（可直接粘贴）',
                  hintText: r'C:\Users\<用户名>\Downloads\Video\cookies.txt',
                  isDense: true,
                  suffixIcon: IconButton(
                    tooltip: '导入此路径的文件',
                    icon: const Icon(Icons.login, size: 15),
                    onPressed: () => unawaited(_importCookiesFromPath()),
                  ),
                ),
                style: TextStyle(fontSize: 11, color: scheme.onSurface),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _useBrowserCookies() async {
    final auth = YtAuth.instance;
    try {
      await auth.useBrowser(auth.browser.value);
      _snackYt('已选择从 ${auth.browser.value} 读取，点「验证登录」确认');
    } catch (error) {
      _snackYt('设置失败：$error');
    }
  }

  Future<void> _importCookies() async {
    final path = CookiePicker.pickCookieFile();
    if (path == null) return;
    try {
      await YtAuth.instance.importCookieFile(path);
      setState(() {});
      _snackYt('cookies.txt 已导入，点「验证登录」确认');
    } catch (error) {
      _snackYt('导入失败：$error');
    }
  }

  /// 从输入框里的完整路径导入，绕开文件对话框。
  Future<void> _importCookiesFromPath() async {
    var path = _ytCookiePathCtrl.text.trim();
    if (path.isEmpty) {
      _snackYt('请先粘贴 cookies.txt 的完整路径');
      return;
    }
    // 支持带引号粘贴（从资源管理器复制路径时常见）。
    if (path.length >= 2 &&
        path.startsWith('"') &&
        path.endsWith('"')) {
      path = path.substring(1, path.length - 1);
    }
    try {
      await YtAuth.instance.importCookieFile(path);
      setState(() {});
      _snackYt('cookies.txt 已导入，请点「验证登录」确认');
    } catch (error) {
      _snackYt('导入失败：$error');
    }
  }

  Future<void> _verifyYtAuth() async {
    _snackYt('正在验证 YouTube 登录…');
    final error = await YtAuth.instance.verify();
    if (!mounted) return;
    _snackYt(error ?? 'YouTube 登录有效，可以正常搜索和播放');
    setState(() {});
  }

  Future<void> _clearYtAuth() async {
    await YtAuth.instance.clear();
    setState(() {});
    _snackYt('已清除 YouTube 登录凭证');
  }

  void _snackYt(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), duration: const Duration(seconds: 4)),
    );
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

  Widget _wallpaperTile(WallpaperStyle? style) {
    final id = style?.id ?? '';
    final selected = widget.prefs.wallpaperId == id;
    final dayNight = style?.dayNight ?? false;
    final isDay = dayNight && _previewIsDay(style!);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _apply(() {
        widget.prefs.wallpaperId = id;
        // 每套壁纸都有自己的最佳强度：切换时按推荐值初始化，
        // 否则浅色壁纸沿用深色的 0.40 会整幅发灰。
        final recommended = style?.recommendedOpacity;
        if (recommended != null) {
          widget.prefs.wallpaperIntensity = recommended;
        } else {
          // 原有 6 套没有推荐值，沿用当前强度但不能超过它自己的上限。
          widget.prefs.wallpaperIntensity = widget.prefs.wallpaperIntensity
              .clamp(0.0, style?.maxIntensity ?? 0.7);
        }
        _syncWallpaper();
      }),
      child: Container(
        width: 176,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: SurfaceSettings.instance.color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: selected
                ? Theme.of(context).colorScheme.primary
                : context.glass.border,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: SizedBox(
                height: 78,
                width: double.infinity,
                child: style == null
                    ? ColoredBox(
                        color: AppTheme.readingBase(
                          Theme.of(context).brightness,
                        ),
                        child: Center(
                          child: Text(
                            '关闭',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      )
                    : WallpaperCanvas(
                        style: style,
                        isDay: isDay,
                        intensity: 0.92,
                      ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                Text(
                  style?.name ?? '纯色',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (dayNight) ...[
                  const SizedBox(width: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 4,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      '日/夜',
                      style: TextStyle(
                        fontSize: 9,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
                const Spacer(),
                if (selected)
                  Icon(
                    Icons.check_circle,
                    size: 13,
                    color: Theme.of(context).colorScheme.primary,
                  ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              style?.desc ?? '只用纯底色，不绘制背景',
              maxLines: 2,
              style: TextStyle(
                fontSize: 10,
                height: 1.35,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _section(
    BuildContext context, {
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return GlassSurface(
      level: GlassLevel.reading,
      blur: false,
      margin: const EdgeInsets.only(bottom: 14),
      borderRadius: BorderRadius.circular(14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                icon,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ...children,
        ],
      ),
    );
  }

  Widget _sliderTile({
    required String title,
    required double value,
    required ValueChanged<double> onChanged,
    double min = 0,
    double max = 1,
  }) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      subtitle: Text(value.toStringAsFixed(2)),
      trailing: SizedBox(
        width: 220,
        child: Slider(
          min: min,
          max: max,
          value: value.clamp(min, max),
          onChanged: onChanged,
        ),
      ),
    );
  }
}
