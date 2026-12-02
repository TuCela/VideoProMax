// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:async';

import 'package:flutter/material.dart';

import 'window_chrome.dart';

class ThemeController with WidgetsBindingObserver {
  ThemeController._();

  static final ThemeController instance = ThemeController._();

  final ValueNotifier<ThemeMode> mode = ValueNotifier<ThemeMode>(ThemeMode.dark);
  final ValueNotifier<Brightness> effectiveBrightness =
      ValueNotifier<Brightness>(Brightness.dark);

  bool _initialized = false;

  void init() {
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addObserver(this);
    _syncEffectiveBrightness();
  }

  void restore(String value) {
    mode.value = switch (value) {
      'light' => ThemeMode.light,
      'system' => ThemeMode.system,
      _ => ThemeMode.dark,
    };
    _syncEffectiveBrightness();
  }

  void setMode(ThemeMode value) {
    if (mode.value == value) return;
    mode.value = value;
    _syncEffectiveBrightness();
  }

  String get storageValue => switch (mode.value) {
    ThemeMode.light => 'light',
    ThemeMode.system => 'system',
    ThemeMode.dark => 'dark',
  };

  @override
  void didChangePlatformBrightness() {
    _syncEffectiveBrightness();
  }

  void _syncEffectiveBrightness() {
    final platform = WidgetsBinding.instance.platformDispatcher.platformBrightness;
    final effective = switch (mode.value) {
      ThemeMode.light => Brightness.light,
      ThemeMode.dark => Brightness.dark,
      ThemeMode.system => platform,
    };
    effectiveBrightness.value = effective;
    unawaited(WindowChrome.setDarkMode(effective == Brightness.dark));
  }
}
