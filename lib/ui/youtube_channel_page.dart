// Copyright (c) 2026 TuCela
// SPDX-License-Identifier: GPL-3.0-only

import 'package:flutter/material.dart';

import '../bili/client.dart' show kUserAgent;
import '../bili/models.dart';
import '../yt/youtube_client.dart';
import 'surface_settings.dart';
import 'theme/app_theme.dart';

/// YouTube 频道页：频道简介 + 投稿视频网格。
/// 与 B站 SpacePage 分开实现：YouTube 没有数字 mid、关注数等字段。
class YoutubeChannelPage extends StatefulWidget {
  const YoutubeChannelPage({
    super.key,
    required this.channelId,
    required this.onPlay,
    this.onBack,
    this.initialName = '',
    this.initialAvatar = '',
  });

  final String channelId;
  final VoidCallback? onBack;
  final String initialName;
  final String initialAvatar;
  final ValueChanged<VideoItem> onPlay;

  @override
  State<YoutubeChannelPage> createState() => _YoutubeChannelPageState();
}

class _YoutubeChannelPageState extends State<YoutubeChannelPage> {
  YtChannel? _channel;
  String? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant YoutubeChannelPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.channelId != widget.channelId) {
      _channel = null;
      _error = null;
      _loading = true;
      _load();
    }
  }

  Future<void> _load() async {
    try {
      final channel = await YoutubeClient.instance.channel(widget.channelId);
      if (!mounted) return;
      setState(() {
        _channel = channel;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = '$error';
        _loading = false;
      });
    }
  }

  static String _countText(int n) {
    if (n >= 100000000) return '${(n / 100000000).toStringAsFixed(1)}亿';
    if (n >= 10000) return '${(n / 10000).toStringAsFixed(1)}万';
    return '$n';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final channel = _channel;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 频道头部：返回按钮 + 名称。
        Container(
          margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: SurfaceSettings.instance.color,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: context.glass.border),
          ),
          child: Row(
            children: [
              if (widget.onBack != null)
                IconButton(
                  tooltip: '返回',
                  icon: const Icon(Icons.arrow_back, size: 18),
                  onPressed: widget.onBack,
                ),
              _avatar(channel?.avatar ?? widget.initialAvatar),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      channel?.name ??
                          (widget.initialName.isEmpty
                              ? 'YouTube 频道'
                              : widget.initialName),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      channel == null
                          ? 'YouTube · 频道'
                          : 'YouTube · 共 ${channel.videos.length} 个投稿',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              '频道加载失败：$_error',
              style: TextStyle(fontSize: 12, color: scheme.error),
            ),
          )
        else if (_loading)
          const Expanded(
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          )
        else if (channel != null)
          Expanded(
            child: CustomScrollView(
              slivers: [
                if (channel.description.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                      child: Text(
                        channel.description,
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.4,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                    child: Text(
                      '投稿视频',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  sliver: SliverLayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.crossAxisExtent;
                      final columns = width >= 1100
                          ? 5
                          : width >= 850
                          ? 4
                          : width >= 600
                          ? 3
                          : 2;
                      return SliverGrid(
                        gridDelegate:
                            SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: columns,
                          childAspectRatio: 1.12,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 14,
                        ),
                        delegate: SliverChildBuilderDelegate(
                          (context, index) =>
                              _videoTile(channel.videos[index]),
                          childCount: channel.videos.length,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          )
        else
          const Spacer(),
      ],
    );
  }

  Widget _avatar(String url) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: context.glass.fieldFill,
        border: Border.all(color: context.glass.border),
        image: url.isNotEmpty
            ? DecorationImage(
                image: NetworkImage(
                  url,
                  headers: const {'User-Agent': kUserAgent},
                ),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: url.isEmpty
          ? Icon(
              Icons.person,
              size: 20,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            )
          : null,
    );
  }

  Widget _videoTile(VideoItem item) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => widget.onPlay(item),
      child: Container(
        decoration: BoxDecoration(
          color: SurfaceSettings.instance.color,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: context.glass.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: item.cover.isEmpty
                  ? Container(color: const Color(0xFF23262D))
                  : Image.network(
                      item.cover,
                      fit: BoxFit.cover,
                      headers: const {'User-Agent': kUserAgent},
                      errorBuilder: (_, __, ___) =>
                          Container(color: const Color(0xFF23262D)),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: scheme.onSurface),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_countText(item.play)}播放 · ${item.durationText}',
                    style: TextStyle(
                      fontSize: 10,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
