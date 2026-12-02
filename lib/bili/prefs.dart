// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// 本机偏好设置（弹幕、音量、画面比例）
class AppPrefs {
  bool danmakuOn = true;
  double danmakuOpacity = 0.85;
  double danmakuScale = 1.0;
  double danmakuSpeed = 1.0;
  double danmakuArea = 0.5;
  double volume = 100;
  String fit = 'contain';

  /// 应用主题模式：dark / light / system。
  String themeMode = 'dark';

  /// 壁纸风格 id（空字符串表示关闭）。
  String wallpaperId = 'graphite';

  /// 壁纸可见强度 0~1.0，越低越暗、越利于阅读。
  /// 深色壁纸的滑块上限仍是 0.7，浅色壁纸才用到 1.0。
  double wallpaperIntensity = 0.40;

  /// 壁纸是否跟随时间自动切换日夜。
  bool wallpaperAuto = true;

  /// 手动选择的日夜（[wallpaperAuto] 为 false 时生效）。
  bool wallpaperDay = false;

  /// 可阅读区域底板的不透明度 0.40~1.00（默认 0.50，越高越易读）。
  double surfaceOpacity = 0.50;

  /// 下载画质 id（-1 表示每集都弹窗选择，其它为固定的画质 id）。
  int downloadQualityId = -1;

  /// 在线播放手动选定的画质 id（0 表示自动：默认最高 1080P）。
  int playQualityId = 0;

  /// 下载线程数（1~16）。
  int downloadThreads = 4;

  /// 下载限速（字节/秒），0 表示不限速。
  int downloadSpeedLimit = 0;

  /// 全局字体增量（px）。
  int fontDelta = 0;

  /// 预缓冲目标时长（秒）。
  int bufferSeconds = 60;

  /// 当前视频源平台（bili / youtube / other）。
  String platform = 'bili';

  /// 代理模式：system（跟随系统）/ manual（手动）/ direct（直连）。
  String proxyMode = 'system';

  /// 手动代理地址，例如 http://127.0.0.1:10808。
  String proxyUrl = '';

  /// YouTube 默认画质上限（像素高度）。
  int ytMaxHeight = 720;

  /// YouTube 手动选定的画质（像素高度，0 表示自动）。
  int ytQualityId = 0;

  /// YouTube 凭证模式：none / browser / file。不存任何 cookie 内容本身。
  String ytAuthMode = 'none';

  /// 从浏览器读取 cookie 时的浏览器名（edge / chrome / firefox 等）。
  String ytAuthBrowser = 'edge';

  /// 手动导入的 cookies.txt 路径（Netscape 格式）。
  String ytCookiePath = '';

  /// 最后一次从视频下方点击进入的 UP 主 mid（0 表示还没点过）。
  int lastUpMid = 0;

  File? _file;

  Future<void> load() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final file = File('${dir.path}${Platform.pathSeparator}prefs.json');
      _file = file;
      if (!await file.exists()) return;
      final raw = jsonDecode(await file.readAsString());
      if (raw is! Map) return;
      danmakuOn = raw['danmakuOn'] as bool? ?? danmakuOn;
      danmakuOpacity =
          (raw['danmakuOpacity'] as num?)?.toDouble() ?? danmakuOpacity;
      danmakuScale = (raw['danmakuScale'] as num?)?.toDouble() ?? danmakuScale;
      danmakuSpeed = (raw['danmakuSpeed'] as num?)?.toDouble() ?? danmakuSpeed;
      danmakuArea = (raw['danmakuArea'] as num?)?.toDouble() ?? danmakuArea;
      volume = (raw['volume'] as num?)?.toDouble() ?? volume;
      fit = raw['fit'] as String? ?? fit;
      themeMode = raw['themeMode'] as String? ?? themeMode;
      wallpaperId = raw['wallpaperId'] as String? ?? wallpaperId;
      wallpaperIntensity =
          (raw['wallpaperIntensity'] as num?)?.toDouble().clamp(0.0, 1.0) ??
          wallpaperIntensity;
      wallpaperAuto = raw['wallpaperAuto'] as bool? ?? wallpaperAuto;
      wallpaperDay = raw['wallpaperDay'] as bool? ?? wallpaperDay;
      surfaceOpacity =
          (raw['surfaceOpacity'] as num?)?.toDouble() ?? surfaceOpacity;
      // 上一版默认值是 0.70；未拖动过滑块的用户迁移到新的 0.50 默认。
      if (surfaceOpacity == 0.70) surfaceOpacity = 0.50;
      downloadQualityId =
          (raw['downloadQualityId'] as num?)?.toInt() ?? downloadQualityId;
      playQualityId = (raw['playQualityId'] as num?)?.toInt() ?? playQualityId;
      downloadThreads =
          (raw['downloadThreads'] as num?)?.toInt() ?? downloadThreads;
      downloadSpeedLimit =
          (raw['downloadSpeedLimit'] as num?)?.toInt() ?? downloadSpeedLimit;
      fontDelta = (raw['fontDelta'] as num?)?.toInt() ?? fontDelta;
      bufferSeconds =
          (raw['bufferSeconds'] as num?)?.toInt().clamp(5, 120) ??
          bufferSeconds;
      platform = raw['platform'] as String? ?? platform;
      proxyMode = raw['proxyMode'] as String? ?? proxyMode;
      proxyUrl = raw['proxyUrl'] as String? ?? proxyUrl;
      ytMaxHeight =
          (raw['ytMaxHeight'] as num?)?.toInt().clamp(360, 2160) ??
          ytMaxHeight;
      ytQualityId = (raw['ytQualityId'] as num?)?.toInt() ?? ytQualityId;
      ytAuthMode = raw['ytAuthMode'] as String? ?? ytAuthMode;
      ytAuthBrowser = raw['ytAuthBrowser'] as String? ?? ytAuthBrowser;
      ytCookiePath = raw['ytCookiePath'] as String? ?? ytCookiePath;
      lastUpMid = (raw['lastUpMid'] as num?)?.toInt() ?? lastUpMid;
    } catch (_) {
      // 配置损坏就用默认值
    }
  }

  Future<void> save() async {
    try {
      final dir = await getApplicationSupportDirectory();
      final file =
          _file ?? File('${dir.path}${Platform.pathSeparator}prefs.json');
      _file = file;
      await file.writeAsString(
        jsonEncode({
          'danmakuOn': danmakuOn,
          'danmakuOpacity': danmakuOpacity,
          'danmakuScale': danmakuScale,
          'danmakuSpeed': danmakuSpeed,
          'danmakuArea': danmakuArea,
          'volume': volume,
          'fit': fit,
          'themeMode': themeMode,
          'wallpaperId': wallpaperId,
          'wallpaperIntensity': wallpaperIntensity,
          'wallpaperAuto': wallpaperAuto,
          'wallpaperDay': wallpaperDay,
          'surfaceOpacity': surfaceOpacity,
          'downloadQualityId': downloadQualityId,
          'playQualityId': playQualityId,
          'downloadThreads': downloadThreads,
          'downloadSpeedLimit': downloadSpeedLimit,
          'fontDelta': fontDelta,
          'bufferSeconds': bufferSeconds,
          'platform': platform,
          'proxyMode': proxyMode,
          'proxyUrl': proxyUrl,
          'ytMaxHeight': ytMaxHeight,
          'ytQualityId': ytQualityId,
          'ytAuthMode': ytAuthMode,
          'ytAuthBrowser': ytAuthBrowser,
          'ytCookiePath': ytCookiePath,
          'lastUpMid': lastUpMid,
        }),
      );
    } catch (_) {
      // 保存失败不影响播放
    }
  }
}
