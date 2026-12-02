// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';

@immutable
class GlassTokens extends ThemeExtension<GlassTokens> {
  const GlassTokens({
    required this.navFill,
    required this.contentFill,
    required this.readingFill,
    required this.overlayFill,
    required this.border,
    required this.highlight,
    required this.fieldFill,
    required this.scrim,
    required this.shadow,
    required this.navBlur,
    required this.contentBlur,
    required this.overlayBlur,
  });

  final Color navFill;
  final Color contentFill;
  final Color readingFill;
  final Color overlayFill;
  final Color border;
  final Color highlight;
  final Color fieldFill;
  final Color scrim;
  final Color shadow;
  final double navBlur;
  final double contentBlur;
  final double overlayBlur;

  static const GlassTokens dark = GlassTokens(
    navFill: Color(0xB8161A22),
    contentFill: Color(0xD1161A22),
    readingFill: Color(0xE6141820),
    overlayFill: Color(0xE0141820),
    border: Color(0x1FFFFFFF),
    highlight: Color(0x29FFFFFF),
    fieldFill: Color(0x0FFFFFFF),
    scrim: Color(0x75000000),
    shadow: Color(0x59000000),
    navBlur: 26,
    contentBlur: 16,
    overlayBlur: 24,
  );

  static const GlassTokens light = GlassTokens(
    navFill: Color(0xADFFFFFF),
    contentFill: Color(0xD1FFFFFF),
    readingFill: Color(0xEBFFFFFF),
    overlayFill: Color(0xE0FFFFFF),
    border: Color(0x1F3C3C43),
    highlight: Color(0xDBFFFFFF),
    fieldFill: Color(0x17767680),
    scrim: Color(0x471E232D),
    shadow: Color(0x29283C50),
    navBlur: 26,
    contentBlur: 16,
    overlayBlur: 24,
  );

  @override
  GlassTokens copyWith({
    Color? navFill,
    Color? contentFill,
    Color? readingFill,
    Color? overlayFill,
    Color? border,
    Color? highlight,
    Color? fieldFill,
    Color? scrim,
    Color? shadow,
    double? navBlur,
    double? contentBlur,
    double? overlayBlur,
  }) {
    return GlassTokens(
      navFill: navFill ?? this.navFill,
      contentFill: contentFill ?? this.contentFill,
      readingFill: readingFill ?? this.readingFill,
      overlayFill: overlayFill ?? this.overlayFill,
      border: border ?? this.border,
      highlight: highlight ?? this.highlight,
      fieldFill: fieldFill ?? this.fieldFill,
      scrim: scrim ?? this.scrim,
      shadow: shadow ?? this.shadow,
      navBlur: navBlur ?? this.navBlur,
      contentBlur: contentBlur ?? this.contentBlur,
      overlayBlur: overlayBlur ?? this.overlayBlur,
    );
  }

  @override
  GlassTokens lerp(GlassTokens? other, double t) {
    if (other == null) return this;
    return GlassTokens(
      navFill: Color.lerp(navFill, other.navFill, t)!,
      contentFill: Color.lerp(contentFill, other.contentFill, t)!,
      readingFill: Color.lerp(readingFill, other.readingFill, t)!,
      overlayFill: Color.lerp(overlayFill, other.overlayFill, t)!,
      border: Color.lerp(border, other.border, t)!,
      highlight: Color.lerp(highlight, other.highlight, t)!,
      fieldFill: Color.lerp(fieldFill, other.fieldFill, t)!,
      scrim: Color.lerp(scrim, other.scrim, t)!,
      shadow: Color.lerp(shadow, other.shadow, t)!,
      navBlur: lerpDouble(navBlur, other.navBlur, t),
      contentBlur: lerpDouble(contentBlur, other.contentBlur, t),
      overlayBlur: lerpDouble(overlayBlur, other.overlayBlur, t),
    );
  }

  static double lerpDouble(double a, double b, double t) => a + (b - a) * t;
}

class AppTheme {
  AppTheme._();

  static const seed = Color(0xFF0A84FF);
  static const fontFamily = 'Microsoft YaHei UI';

  static final ThemeData dark = _build(Brightness.dark, GlassTokens.dark);
  static final ThemeData light = _build(Brightness.light, GlassTokens.light);

  static ThemeData _build(Brightness brightness, GlassTokens glass) {
    final dark = brightness == Brightness.dark;
    final scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
      surface: dark ? const Color(0xFF0B0E14) : const Color(0xFFF7F8FA),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: Colors.transparent,
      canvasColor: Colors.transparent,
      cardColor: Colors.transparent,
      dividerColor: glass.border,
      visualDensity: VisualDensity.compact,
      fontFamily: fontFamily,
      fontFamilyFallback: const [
        'Microsoft YaHei',
        'Deng',
        'Segoe UI',
        'Arial',
      ],
      extensions: [glass],
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.windows: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: CupertinoPageTransitionsBuilder(),
          TargetPlatform.fuchsia: CupertinoPageTransitionsBuilder(),
        },
      ),
      sliderTheme: SliderThemeData(
        activeTrackColor: scheme.primary,
        inactiveTrackColor: glass.fieldFill,
        thumbColor: scheme.primary,
        overlayColor: scheme.primary.withValues(alpha: 0.12),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: glass.fieldFill,
        selectedColor: scheme.primary,
        secondarySelectedColor: scheme.primary,
        side: BorderSide(color: glass.border),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(999),
        ),
        labelStyle: TextStyle(
          color: dark ? const Color(0xFFF5F5F7) : const Color(0xFF1C1C1E),
        ),
        secondaryLabelStyle: const TextStyle(color: Colors.white),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AppTheme.readingBase(brightness),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(color: glass.border),
        ),
      ),
      // 下拉菜单必须是不透明底板：popupMenuTheme 用带 alpha 的玻璃色时，
      // DropdownButton 的浮层会透出下层控件，表现为选项与标签文字叠在一起。
      popupMenuTheme: PopupMenuThemeData(
        color: AppTheme.readingBase(brightness),
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: glass.border),
        ),
      ),
    );
  }

  static Color readingBase(Brightness brightness) =>
      brightness == Brightness.dark
          ? const Color(0xFF141820)
          : const Color(0xFFFFFFFF);
}

extension GlassTokensContext on BuildContext {
  GlassTokens get glass =>
      Theme.of(this).extension<GlassTokens>() ??
      (Theme.of(this).brightness == Brightness.dark
          ? GlassTokens.dark
          : GlassTokens.light);
}
