// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/material.dart';

import '../bili/client.dart' show kUserAgent;
import '../bili/history.dart';
import '../bili/models.dart';
import 'surface_settings.dart';
import 'theme/app_theme.dart';

enum _HistoryTimeFilter { all, today, earlier }

enum _HistorySourceFilter { all, local, cloud }

/// 平台筛选：默认跟随当前视频源，“全部”可跨源查看。
enum _HistoryPlatformFilter { all, bilibili, youtube }

class HistoryView extends StatefulWidget {
  const HistoryView({
    super.key,
    required this.store,
    required this.cloudEntries,
    required this.onSelect,
    this.currentPlatform = 'bilibili',
  });

  final HistoryStore store;
  final List<HistoryEntry> cloudEntries;
  final ValueChanged<HistoryEntry> onSelect;
  /// 当前视频源，用于平台筛选的默认值（bili / youtube / other）。
  final String currentPlatform;

  @override
  State<HistoryView> createState() => _HistoryViewState();
}

class _HistorySection {
  const _HistorySection(this.label, this.entries);

  final String label;
  final List<HistoryEntry> entries;
}

class _HistoryViewState extends State<HistoryView> {
  _HistoryTimeFilter _timeFilter = _HistoryTimeFilter.all;
  _HistorySourceFilter _sourceFilter = _HistorySourceFilter.all;
  late _HistoryPlatformFilter _platformFilter;

  @override
  void initState() {
    super.initState();
    _platformFilter = _initialPlatformFilter();
  }

  /// 老记录没有 platform 字段（默认 bilibili），按当前源展示。
  _HistoryPlatformFilter _initialPlatformFilter() {
    if (widget.currentPlatform == 'youtube') {
      return _HistoryPlatformFilter.youtube;
    }
    return _HistoryPlatformFilter.bilibili;
  }

  List<HistoryEntry> _merged() {
    final map = <String, HistoryEntry>{};
    for (final entry in widget.store.entries) {
      map[entry.key] = entry;
    }
    for (final entry in widget.cloudEntries) {
      final local = map[entry.key];
      if (local == null || entry.updatedAt > local.updatedAt) {
        map[entry.key] = entry;
      }
    }
    return map.values.toList()
      ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
  }

  bool _matchesTime(HistoryEntry entry) {
    if (_timeFilter == _HistoryTimeFilter.all) return true;
    final date = DateTime.fromMillisecondsSinceEpoch(entry.updatedAt);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    return _timeFilter == _HistoryTimeFilter.today
        ? day == today
        : day.isBefore(today);
  }

  bool _matchesSource(HistoryEntry entry) => switch (_sourceFilter) {
    _HistorySourceFilter.all => true,
    _HistorySourceFilter.local => !entry.fromCloud,
    _HistorySourceFilter.cloud => entry.fromCloud,
  };

  /// 老记录没有 platform 字段， HistoryEntry 默认 bilibili，直接按值比较即可。
  bool _matchesPlatform(HistoryEntry entry) => switch (_platformFilter) {
    _HistoryPlatformFilter.all => true,
    _HistoryPlatformFilter.bilibili => entry.platform != 'youtube',
    _HistoryPlatformFilter.youtube => entry.platform == 'youtube',
  };

  List<_HistorySection> _sections(List<HistoryEntry> entries) {
    final sections = <_HistorySection>[];
    for (final entry in entries) {
      final label = _groupLabel(entry.updatedAt);
      if (sections.isEmpty || sections.last.label != label) {
        sections.add(_HistorySection(label, [entry]));
      } else {
        sections.last.entries.add(entry);
      }
    }
    return sections;
  }

  String _groupLabel(int milliseconds) {
    final date = DateTime.fromMillisecondsSinceEpoch(milliseconds);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(date.year, date.month, date.day);
    final month = date.month.toString().padLeft(2, '0');
    final dayOfMonth = date.day.toString().padLeft(2, '0');
    if (day == today) return '今天';
    if (day == today.subtract(const Duration(days: 1))) return '昨天';
    return date.year == now.year
        ? '$month-$dayOfMonth'
        : '${date.year}-$month-$dayOfMonth';
  }

  Widget _chip(String label, bool active, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(7),
      child: Container(
        height: 30,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          color: active
              ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.16)
              : SurfaceSettings.instance.color,
          borderRadius: BorderRadius.circular(7),
          border: Border.all(
            color: active
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.42)
                : context.glass.border,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: active
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _iconButton({
    required IconData icon,
    required String tooltip,
    required VoidCallback? onPressed,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: Colors.transparent),
          ),
          child: Icon(
            icon,
            size: 18,
            color: onPressed == null
                ? Theme.of(context).colorScheme.onSurfaceVariant
                : Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }

  Widget _cover(HistoryEntry entry) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(7),
      child: SizedBox(
        width: 144,
        height: 82,
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (entry.cover.isEmpty)
              Container(color: const Color(0xFF2A313E))
            else
              Image.network(
                entry.cover,
                fit: BoxFit.cover,
                // YouTube 封面不能带 B站 Referer，否则 CDN 会拒绝。
                headers: entry.platform == 'youtube'
                    ? const {'User-Agent': kUserAgent}
                    : const {
                        'Referer': 'https://www.bilibili.com/',
                        'User-Agent': kUserAgent,
                      },
                errorBuilder: (_, __, ___) =>
                    Container(color: const Color(0xFF2A313E)),
              ),
            if (entry.durationSeconds > 0)
              Positioned(
                right: 6,
                bottom: 6,
                child: Text(
                  formatSeconds(entry.durationSeconds),
                  style: const TextStyle(
                    fontSize: 9,
                    color: Color(0xFFEEF1F4),
                    shadows: [Shadow(blurRadius: 4, color: Colors.black87)],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _subtitle(HistoryEntry entry) {
    if (entry.partTitle.isNotEmpty && entry.partTitle != entry.title) {
      return entry.partTitle;
    }
    if (entry.kind == 'pgc') return '版权内容';
    return entry.platform == 'youtube' ? 'YouTube' : '哔哩哔哩';
  }

  String _progressLabel(HistoryEntry entry) {
    if (entry.positionSeconds > 0) {
      return '看到 ${formatSeconds(entry.positionSeconds)} / ${formatSeconds(entry.durationSeconds)}';
    }
    if (entry.finished && !entry.fromCloud) {
      return '已看完 · ${formatSeconds(entry.durationSeconds)}';
    }
    return '未观看${entry.durationSeconds > 0 ? ' · ${formatSeconds(entry.durationSeconds)}' : ''}';
  }

  Widget _card(HistoryEntry entry, double width) {
    return SizedBox(
      width: width,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: () => widget.onSelect(entry),
        onSecondaryTapDown: (details) =>
            _showEntryMenu(entry, details.globalPosition),
        child: Container(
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
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _cover(entry),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            height: 1.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _subtitle(entry),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          _progressLabel(entry),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 9,
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    entry.fromCloud ? '云端记录' : '本地记录',
                    style: TextStyle(
                      fontSize: 9,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  InkWell(
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => widget.onSelect(entry),
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 11),
                      decoration: BoxDecoration(
                        color: Theme.of(context).colorScheme.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.play_arrow, size: 12, color: Colors.white),
                          SizedBox(width: 5),
                          Text(
                            '继续播放',
                            style: TextStyle(fontSize: 10, color: Colors.white),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _section(
    _HistorySection section,
    double cardWidth,
    double availableWidth,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        Row(
          children: [
            Icon(
              Icons.calendar_today_outlined,
              size: 15,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: 7),
            Text(
              section.label,
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: availableWidth,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final entry in section.entries) _card(entry, cardWidth),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showEntryMenu(HistoryEntry entry, Offset globalPosition) async {
    final size = MediaQuery.sizeOf(context);
    final action = await showMenu<String>(
      context: context,
      color: SurfaceSettings.instance.color,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(color: context.glass.border),
      ),
      position: RelativeRect.fromLTRB(
        globalPosition.dx,
        globalPosition.dy,
        size.width - globalPosition.dx,
        size.height - globalPosition.dy,
      ),
      items: [
        if (entry.fromCloud)
          PopupMenuItem<String>(
            height: 36,
            enabled: false,
            child: Text(
              '云端记录，请在 B站 删除',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          )
        else
          PopupMenuItem<String>(
            value: 'delete',
            height: 36,
            child: Text(
              '删除这条记录',
              style: TextStyle(
                fontSize: 12,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
      ],
    );
    if (action == 'delete') {
      await widget.store.remove(entry.key);
      if (mounted) setState(() {});
    }
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('清空播放历史'),
        content: Text(
          widget.cloudEntries.isEmpty
              ? '所有播放记录和续播进度都会被删除，确定吗？'
              : '会清空本机记录；云端记录需要在 B站 里删除。确定吗？',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('取消'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('清空'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await widget.store.clear();
      if (mounted) setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final allEntries = _merged();
    final entries = allEntries
        .where(
          (entry) =>
              _matchesTime(entry) &&
              _matchesSource(entry) &&
              _matchesPlatform(entry),
        )
        .toList();
    final sections = _sections(entries);

    return ColoredBox(
      color: Colors.transparent,
      child: LayoutBuilder(
        builder: (context, constraints) {
          const padding = 22.0;
          const gap = 12.0;
          final contentWidth = (constraints.maxWidth - padding * 2).clamp(
            0.0,
            double.infinity,
          );
          final columns = (contentWidth / 340).floor().clamp(3, 6);
          final cardWidth = contentWidth > gap * (columns - 1)
              ? (contentWidth - gap * (columns - 1)) / columns
              : contentWidth;

          return SingleChildScrollView(
            padding: const EdgeInsets.all(padding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Text(
                              '观看历史',
                              style: TextStyle(
                                fontSize: 21,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            if (widget.cloudEntries.isNotEmpty) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: Theme.of(context).colorScheme.primary
                                      .withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  '已同步云端',
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: Color(0xFF7C93FF),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '合并本地与云端记录，继续上次未看完的视频。',
                          style: TextStyle(
                            fontSize: 11,
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    _chip(
                      '全部',
                      _timeFilter == _HistoryTimeFilter.all,
                      () =>
                          setState(() => _timeFilter = _HistoryTimeFilter.all),
                    ),
                    _chip(
                      '今天',
                      _timeFilter == _HistoryTimeFilter.today,
                      () => setState(
                        () => _timeFilter = _HistoryTimeFilter.today,
                      ),
                    ),
                    _chip(
                      '更早',
                      _timeFilter == _HistoryTimeFilter.earlier,
                      () => setState(
                        () => _timeFilter = _HistoryTimeFilter.earlier,
                      ),
                    ),
                    _iconButton(
                      icon: Icons.delete_outline,
                      tooltip: '清空历史',
                      onPressed: allEntries.isEmpty ? null : _clearAll,
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    _chip(
                      '全部平台',
                      _platformFilter == _HistoryPlatformFilter.all,
                      () => setState(
                        () => _platformFilter = _HistoryPlatformFilter.all,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _chip(
                      '哔哩哔哩',
                      _platformFilter == _HistoryPlatformFilter.bilibili,
                      () => setState(
                        () => _platformFilter = _HistoryPlatformFilter.bilibili,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _chip(
                      'YouTube',
                      _platformFilter == _HistoryPlatformFilter.youtube,
                      () => setState(
                        () => _platformFilter = _HistoryPlatformFilter.youtube,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _chip(
                      '全部来源',
                      _sourceFilter == _HistorySourceFilter.all,
                      () => setState(
                        () => _sourceFilter = _HistorySourceFilter.all,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _chip(
                      '本地',
                      _sourceFilter == _HistorySourceFilter.local,
                      () => setState(
                        () => _sourceFilter = _HistorySourceFilter.local,
                      ),
                    ),
                    const SizedBox(width: 6),
                    _chip(
                      '云端',
                      _sourceFilter == _HistorySourceFilter.cloud,
                      () => setState(
                        () => _sourceFilter = _HistorySourceFilter.cloud,
                      ),
                    ),
                  ],
                ),
                if (entries.isEmpty)
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: (constraints.maxHeight - padding * 2).clamp(
                        240.0,
                        double.infinity,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        allEntries.isEmpty ? '还没有播放记录' : '没有符合条件的播放记录',
                        style: TextStyle(
                          fontSize: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  )
                else
                  for (final section in sections)
                    _section(section, cardWidth, contentWidth),
              ],
            ),
          );
        },
      ),
    );
  }
}
