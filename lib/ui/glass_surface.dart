// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'dart:io';
import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'surface_settings.dart';
import 'theme/app_theme.dart';

enum GlassLevel { navigation, content, reading, overlay }

class GlassSurface extends StatelessWidget {
  const GlassSurface({
    super.key,
    required this.child,
    this.level = GlassLevel.content,
    this.blur,
    this.padding,
    this.margin,
    this.borderRadius,
    this.border = true,
    this.shadow = true,
    this.color,
  });

  final Widget child;
  final GlassLevel level;
  final bool? blur;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final BorderRadiusGeometry? borderRadius;
  final bool border;
  final bool shadow;
  final Color? color;

  static bool get blurAllowed => Platform.environment['VIDEOHUB_BLUR'] != 'off';

  @override
  Widget build(BuildContext context) {
    final tokens = context.glass;
    final radius = borderRadius ?? BorderRadius.circular(18);
    final fill = color ?? _fill(context, tokens);
    final double sigma = switch (level) {
      GlassLevel.navigation => tokens.navBlur,
      GlassLevel.content => tokens.contentBlur,
      GlassLevel.reading => 0,
      GlassLevel.overlay => tokens.overlayBlur,
    };
    final useBlur = blur ?? (level == GlassLevel.navigation || level == GlassLevel.overlay);
    final decoration = BoxDecoration(
      color: fill,
      borderRadius: radius,
      border: border
          ? Border(
              top: BorderSide(color: tokens.highlight),
              left: BorderSide(color: tokens.border),
              right: BorderSide(color: tokens.border),
              bottom: BorderSide(color: tokens.border),
            )
          : null,
      boxShadow: shadow
          ? [
              BoxShadow(
                color: tokens.shadow,
                blurRadius: 28,
                offset: const Offset(0, 12),
              ),
            ]
          : null,
    );

    Widget surface = Container(
      padding: padding,
      decoration: decoration,
      child: child,
    );
    if (useBlur && blurAllowed && sigma > 0) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: surface,
      );
    }
    surface = ClipRRect(
      borderRadius: radius,
      clipBehavior: Clip.antiAlias,
      child: surface,
    );
    if (margin != null) {
      surface = Padding(padding: margin!, child: surface);
    }
    return RepaintBoundary(child: surface);
  }

  Color _fill(BuildContext context, GlassTokens tokens) {
    if (level == GlassLevel.reading) {
      return SurfaceSettings.instance.color;
    }
    return switch (level) {
      GlassLevel.navigation => tokens.navFill,
      GlassLevel.content => tokens.contentFill,
      GlassLevel.reading => tokens.readingFill,
      GlassLevel.overlay => tokens.overlayFill,
    };
  }
}
