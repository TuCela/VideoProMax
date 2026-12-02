// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/material.dart';

class FadeThroughIndexedStack extends StatefulWidget {
  const FadeThroughIndexedStack({
    super.key,
    required this.index,
    required this.children,
    this.duration = const Duration(milliseconds: 220),
  });

  final int index;
  final List<Widget> children;
  final Duration duration;

  @override
  State<FadeThroughIndexedStack> createState() =>
      _FadeThroughIndexedStackState();
}

class _FadeThroughIndexedStackState extends State<FadeThroughIndexedStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late int _displayIndex;
  bool _switched = true;

  @override
  void initState() {
    super.initState();
    _displayIndex = widget.index;
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(_onTick);
  }

  @override
  void didUpdateWidget(covariant FadeThroughIndexedStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _switched = false;
      _controller.forward(from: 0);
    }
  }

  void _onTick() {
    if (!_switched && _controller.value >= 0.5) {
      setState(() {
        _displayIndex = widget.index;
        _switched = true;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final value = _controller.value;
        final opacity = value < 0.5
            ? 1 - value * 2
            : (value - 0.5) * 2;
        final scale = 0.985 + opacity * 0.015;
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(
            scale: scale,
            child: IndexedStack(index: _displayIndex, children: widget.children),
          ),
        );
      },
    );
  }
}

class FadeThroughSwitcher extends StatefulWidget {
  const FadeThroughSwitcher({
    super.key,
    required this.pageKey,
    required this.child,
    this.duration = const Duration(milliseconds: 200),
  });

  final Object pageKey;
  final Widget child;
  final Duration duration;

  @override
  State<FadeThroughSwitcher> createState() => _FadeThroughSwitcherState();
}

class _FadeThroughSwitcherState extends State<FadeThroughSwitcher>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late Widget _displayChild;
  Object? _pendingKey;
  Widget? _pendingChild;
  bool _switched = true;

  @override
  void initState() {
    super.initState();
    _displayChild = widget.child;
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..addListener(_onTick);
  }

  @override
  void didUpdateWidget(covariant FadeThroughSwitcher oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.pageKey != widget.pageKey) {
      _pendingKey = widget.pageKey;
      _pendingChild = widget.child;
      _switched = false;
      _controller.forward(from: 0);
    } else {
      _displayChild = widget.child;
    }
  }

  void _onTick() {
    if (!_switched &&
        _controller.value >= 0.5 &&
        _pendingKey != null &&
        _pendingChild != null) {
      setState(() {
        _displayChild = _pendingChild!;
        _pendingKey = null;
        _pendingChild = null;
        _switched = true;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final value = _controller.value;
        final opacity = value < 0.5
            ? 1 - value * 2
            : (value - 0.5) * 2;
        final scale = 0.99 + opacity * 0.01;
        return Opacity(
          opacity: opacity.clamp(0.0, 1.0),
          child: Transform.scale(scale: scale, child: _displayChild),
        );
      },
    );
  }
}
