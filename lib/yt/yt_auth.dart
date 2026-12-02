// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import '../bili/prefs.dart';
import 'ytdlp.dart';

/// YouTube 凭证模式。
/// - none：未配置，匿名访问（可能触发人机验证）
/// - browser：yt-dlp 从本机浏览器读取已登录的 YouTube cookie
/// - file：使用用户导入的 Netscape 格式 cookies.txt
enum YtAuthMode { none, browser, file }

/// YouTube 登录凭证管理。
///
/// 不保存任何 cookie 内容本身：browser 模式只记浏览器名，
/// file 模式只把用户选中的文件复制到应用数据目录并记路径。
class YtAuth {
  YtAuth._();

  static final YtAuth instance = YtAuth._();

  static const String _cookieFileName = 'yt-cookies.txt';

  final ValueNotifier<YtAuthMode> mode =
      ValueNotifier<YtAuthMode>(YtAuthMode.none);
  final ValueNotifier<String> browser = ValueNotifier<String>('edge');
  final ValueNotifier<String> cookiePath = ValueNotifier<String>('');

  /// 凭证是否验证通过。只有验证成功才算真正登录——
  /// 新版 Edge/Chrome 的 App-Bound Encryption 会让 yt-dlp 读不到 cookie，
  /// 此时 mode 是 browser 但实际上没有凭证，不能显示成已登录。
  final ValueNotifier<bool> verified = ValueNotifier<bool>(false);

  AppPrefs? _prefs;

  /// 常用浏览器列表，yt-dlp 支持的名称。
  static const List<String> browsers = [
    'edge',
    'chrome',
    'firefox',
    'brave',
    'chromium',
    'opera',
    'vivaldi',
  ];

  Future<void> load(AppPrefs prefs) async {
    _prefs = prefs;
    mode.value = _parseMode(prefs.ytAuthMode);
    browser.value = prefs.ytAuthBrowser.isEmpty
        ? 'edge'
        : prefs.ytAuthBrowser;
    cookiePath.value = prefs.ytCookiePath;
    // 启动时凭证一律视为未验证：浏览器 cookie 会过期，必须重新验证才算登录。
    verified.value = false;
    // file 模式下文件被用户删掉时，自动降级为未登录，避免 yt-dlp 一直报错。
    if (mode.value == YtAuthMode.file && !await cookieFileExists()) {
      mode.value = YtAuthMode.none;
      prefs.ytAuthMode = 'none';
      await prefs.save();
    }
  }

  YtAuthMode _parseMode(String value) => switch (value) {
    'browser' => YtAuthMode.browser,
    'file' => YtAuthMode.file,
    _ => YtAuthMode.none,
  };

  Future<void> _persist() async {
    final prefs = _prefs;
    if (prefs == null) return;
    prefs.ytAuthMode = switch (mode.value) {
      YtAuthMode.browser => 'browser',
      YtAuthMode.file => 'file',
      YtAuthMode.none => 'none',
    };
    prefs.ytAuthBrowser = browser.value;
    prefs.ytCookiePath = cookiePath.value;
    await prefs.save();
  }

  /// 设置浏览器读取模式。此时只是"选择了方式"，还不算登录，需 verify 通过。
  Future<void> useBrowser(String value) async {
    browser.value = value;
    mode.value = YtAuthMode.browser;
    verified.value = false;
    await _persist();
  }

  /// 导入 cookies.txt：复制到应用数据目录，避免原文件被移动/删除后失效。
  Future<void> importCookieFile(String sourcePath) async {
    final source = File(sourcePath);
    if (!await source.exists()) {
      throw const YtAuthException('找不到选中的 cookies.txt 文件');
    }
    final dir = await getApplicationSupportDirectory();
    final target = File('${dir.path}${Platform.pathSeparator}$_cookieFileName');
    await source.copy(target.path);
    cookiePath.value = target.path;
    mode.value = YtAuthMode.file;
    verified.value = false;
    await _persist();
  }

  /// 清除凭证（只删应用内的副本，不碰用户原文件）。
  Future<void> clear() async {
    final path = cookiePath.value;
    if (path.isNotEmpty) {
      try {
        final file = File(path);
        if (await file.exists()) await file.delete();
      } catch (_) {}
    }
    mode.value = YtAuthMode.none;
    cookiePath.value = '';
    verified.value = false;
    await _persist();
  }

  Future<bool> cookieFileExists() async {
    final path = cookiePath.value;
    if (path.isEmpty) return false;
    try {
      return await File(path).exists();
    } catch (_) {
      return false;
    }
  }

  /// 注入到 yt-dlp 的全局参数。
  List<String> get ytDlpArgs => switch (mode.value) {
    YtAuthMode.browser => [
        '--cookies-from-browser',
        browser.value,
      ],
    YtAuthMode.file when cookiePath.value.isNotEmpty => [
        '--cookies',
        cookiePath.value,
      ],
    _ => const [],
  };

  /// 验证凭证是否可用：用 yt-dlp 探测一个公开视频。
  /// 返回 null 表示可用，否则返回错误文案。
  Future<String?> verify() async {
    if (mode.value == YtAuthMode.none) {
      return '还没有配置 YouTube 登录凭证';
    }
    if (mode.value == YtAuthMode.file && !await cookieFileExists()) {
      return 'cookies.txt 文件不存在，请重新导入';
    }
    try {
      await YtDlp.instance.json(
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
        extra: const ['--no-playlist', '--skip-download'],
        timeout: const Duration(seconds: 45),
      );
      verified.value = true;
      return null;
    } on YtDlpException catch (error) {
      verified.value = false;
      final text = error.message;
      // 新版 Edge/Chrome 的 App-Bound Encryption：yt-dlp 读不到 cookie 数据库。
      if (text.contains('Could not copy') ||
          text.contains('cookie database') ||
          text.contains('7271')) {
        return '无法读取 ${browser.value} 的 cookie（浏览器加密限制）。'
            '请改用 Firefox，或导出 cookies.txt 后导入。';
      }
      if (text.contains('人机验证') || text.contains('bot')) {
        return '仍被人机验证拦截：凭证没有生效，请换浏览器或导入 cookies.txt。';
      }
      if (text.contains('浏览器') || text.contains('cookie')) {
        return text;
      }
      return '凭证验证失败：$text';
    } catch (error) {
      verified.value = false;
      return '凭证验证失败：$error';
    }
  }

  /// 当前状态描述，供顶栏/设置页显示。
  /// 只有验证通过才显示"已登录"，否则显示"待验证"，避免误导。
  String get statusLabel => switch (mode.value) {
    YtAuthMode.none => '未登录',
    YtAuthMode.browser => verified.value
        ? '${browser.value} 已登录'
        : '${browser.value} 待验证',
    YtAuthMode.file => verified.value
        ? 'cookies.txt 已登录'
        : 'cookies.txt 待验证',
  };

  /// 顶栏图标是否按已登录着色。
  bool get isActive => mode.value != YtAuthMode.none && verified.value;
}

class YtAuthException implements Exception {
  const YtAuthException(this.message);

  final String message;

  @override
  String toString() => message;
}
