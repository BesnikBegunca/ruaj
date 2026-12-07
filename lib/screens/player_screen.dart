import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:video_player/video_player.dart';

import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';

/// Hap një skedar të ruajtur në luajtësin e duhur.
/// [music]: luaje si këngë (edhe nëse është video deri në 7 minuta).
void openItem(BuildContext context, DownloadItem item, {bool music = false}) {
  final route = item.kind == MediaKind.audio || music
      ? MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) {
            final queue = DownloadManager.instance.music;
            if (!queue.any((e) => e.id == item.id)) queue.insert(0, item);
            final start = queue.indexWhere((e) => e.id == item.id);
            return AudioPlayerScreen(queue: queue, startIndex: start);
          },
        )
      : MaterialPageRoute<void>(builder: (_) => VideoPlayerScreen(item: item));
  Navigator.of(context, rootNavigator: true).push(route);
}

// ---------------------------------------------------------------------------
// Muzika
// ---------------------------------------------------------------------------

class AudioPlayerScreen extends StatefulWidget {
  const AudioPlayerScreen({super.key, required this.queue, required this.startIndex});

  final List<DownloadItem> queue;
  final int startIndex;

  @override
  State<AudioPlayerScreen> createState() => _AudioPlayerScreenState();
}

class _AudioPlayerScreenState extends State<AudioPlayerScreen> {
  final _player = AudioPlayer();
  late int _index = widget.startIndex;
  bool _shuffle = false;
  bool _repeatOne = false;
  StreamSubscription<PlayerState>? _stateSub;

  DownloadItem get _item => widget.queue[_index];

  @override
  void initState() {
    super.initState();
    _stateSub = _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) _next(auto: true);
    });
    _load();
  }

  Future<void> _load() async {
    try {
      await _player.setFilePath(DownloadManager.instance.fileOf(_item).path);
      await _player.play();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Skedari nuk mund të luhet.')));
      }
    }
    if (mounted) setState(() {});
  }

  void _next({bool auto = false}) {
    if (auto && _repeatOne) {
      _player.seek(Duration.zero);
      _player.play();
      return;
    }
    if (widget.queue.length <= 1) {
      _player.seek(Duration.zero);
      if (auto) {
        _player.pause();
      } else {
        _player.play();
      }
      return;
    }
    setState(() {
      if (_shuffle) {
        final r = DateTime.now().microsecond % (widget.queue.length - 1);
        _index = (_index + 1 + r) % widget.queue.length;
      } else {
        _index = (_index + 1) % widget.queue.length;
      }
    });
    _load();
  }

  void _prev() {
    if (_player.position > const Duration(seconds: 3) || widget.queue.length <= 1) {
      _player.seek(Duration.zero);
      return;
    }
    setState(() => _index = (_index - 1 + widget.queue.length) % widget.queue.length);
    _load();
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final thumb = DownloadManager.instance.thumbOf(_item);
    final nextItem = widget.queue.length > 1 ? widget.queue[(_index + 1) % widget.queue.length] : null;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Mbyll',
          icon: Icon(ios ? CupertinoIcons.chevron_down : Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        centerTitle: ios,
        title: ios
            ? const Column(
                children: [
                  Text('PO LUHET NGA', style: TextStyle(fontSize: 11, color: RuajColors.muted, letterSpacing: 0.4)),
                  Text('Muzika', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                ],
              )
            : const Text('Po luhet', style: TextStyle(fontSize: 20)),
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, c) {
            final art = (c.maxWidth - 64).clamp(160.0, c.maxHeight * 0.42);
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(32, 0, 32, 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: c.maxHeight - 24),
                child: IntrinsicHeight(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: ios ? Alignment.center : Alignment.centerLeft,
                        child: Container(
                          height: ios ? 28 : 32,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: ios ? RuajColors.accentSoft : Colors.transparent,
                            border: ios ? null : Border.all(color: const Color(0xFF2F5C43)),
                            borderRadius: BorderRadius.circular(ios ? 14 : 8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(ios ? CupertinoIcons.wifi_slash : Icons.wifi_off, size: 15, color: RuajColors.accent),
                              const SizedBox(width: 6),
                              Text(ios ? 'Pa rrjet · luhet nga telefoni' : 'Offline · nga memoria e telefonit',
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: ios ? RuajColors.accent : RuajColors.onAccentContainer,
                                  )),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(ios ? 20 : 28),
                          child: SizedBox(
                            width: art,
                            height: art,
                            child: thumb != null
                                ? Image.file(thumb, fit: BoxFit.cover)
                                : ColoredBox(
                                    color: RuajColors.audioTile,
                                    child: Icon(Icons.album_outlined, size: art * 0.45, color: RuajColors.accent),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(_item.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 22, fontWeight: ios ? FontWeight.w700 : FontWeight.w500, height: 1.25)),
                      const SizedBox(height: 4),
                      Text('${_item.author} · ${_item.container.toUpperCase()} ${_item.quality}',
                          style: const TextStyle(fontSize: 15, color: RuajColors.muted)),
                      const SizedBox(height: 18),
                      _Scrubber(player: _player),
                      const SizedBox(height: 12),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          IconButton(
                            tooltip: 'Përziej',
                            onPressed: () => setState(() => _shuffle = !_shuffle),
                            icon: Icon(ios ? CupertinoIcons.shuffle : Icons.shuffle,
                                color: _shuffle ? RuajColors.accent : RuajColors.muted),
                          ),
                          IconButton(
                            tooltip: 'E mëparshmja',
                            iconSize: 34,
                            onPressed: _prev,
                            icon: Icon(ios ? CupertinoIcons.backward_end_fill : Icons.skip_previous_rounded),
                          ),
                          StreamBuilder<bool>(
                            stream: _player.playingStream,
                            builder: (context, snap) {
                              final playing = snap.data ?? false;
                              return SizedBox(
                                width: ios ? 76 : 88,
                                height: ios ? 76 : 64,
                                child: FilledButton(
                                  style: FilledButton.styleFrom(
                                    padding: EdgeInsets.zero,
                                    backgroundColor: RuajColors.accent,
                                    foregroundColor: RuajColors.onAccent,
                                    shape: ios
                                        ? const CircleBorder()
                                        : RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                                  ),
                                  onPressed: () => playing ? _player.pause() : _player.play(),
                                  child: Icon(
                                    playing
                                        ? (ios ? CupertinoIcons.pause_fill : Icons.pause_rounded)
                                        : (ios ? CupertinoIcons.play_fill : Icons.play_arrow_rounded),
                                    size: 32,
                                    semanticLabel: playing ? 'Pauzë' : 'Luaj',
                                  ),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            tooltip: 'Tjetra',
                            iconSize: 34,
                            onPressed: () => _next(),
                            icon: Icon(ios ? CupertinoIcons.forward_end_fill : Icons.skip_next_rounded),
                          ),
                          IconButton(
                            tooltip: 'Përsërit',
                            onPressed: () => setState(() => _repeatOne = !_repeatOne),
                            icon: Icon(
                              _repeatOne ? (ios ? CupertinoIcons.repeat_1 : Icons.repeat_one) : (ios ? CupertinoIcons.repeat : Icons.repeat),
                              color: _repeatOne ? RuajColors.accent : RuajColors.muted,
                            ),
                          ),
                        ],
                      ),
                      const Spacer(),
                      if (nextItem != null) ...[
                        const SizedBox(height: 20),
                        Container(
                          height: 56,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          decoration: BoxDecoration(color: RuajColors.surface, borderRadius: BorderRadius.circular(ios ? 14 : 16)),
                          child: Row(
                            children: [
                              const Icon(Icons.queue_music, size: 20, color: RuajColors.muted),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(ios ? 'Në radhë' : 'Radha', style: const TextStyle(fontSize: 12, color: RuajColors.muted)),
                                    Text('${nextItem.title} · ${formatDuration(nextItem.duration)}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _Scrubber extends StatefulWidget {
  const _Scrubber({required this.player});
  final AudioPlayer player;

  @override
  State<_Scrubber> createState() => _ScrubberState();
}

class _ScrubberState extends State<_Scrubber> {
  double? _drag;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: widget.player.positionStream,
      builder: (context, snap) {
        final total = widget.player.duration ?? Duration.zero;
        final pos = snap.data ?? Duration.zero;
        final max = total.inMilliseconds.toDouble().clamp(1.0, double.infinity);
        final value = (_drag ?? pos.inMilliseconds.toDouble()).clamp(0.0, max);
        return Column(
          children: [
            SliderTheme(
              data: SliderTheme.of(context).copyWith(
                overlayShape: SliderComponentShape.noOverlay,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                activeTrackColor: isCupertino(context) ? RuajColors.text : RuajColors.accent,
                thumbColor: isCupertino(context) ? RuajColors.text : RuajColors.accent,
              ),
              child: Slider(
                value: value,
                max: max,
                onChanged: (v) => setState(() => _drag = v),
                onChangeEnd: (v) {
                  widget.player.seek(Duration(milliseconds: v.round()));
                  setState(() => _drag = null);
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatDuration(Duration(milliseconds: value.round())),
                    style: const TextStyle(fontSize: 12, color: RuajColors.muted, fontFeatures: [FontFeature.tabularFigures()])),
                Text(formatDuration(total),
                    style: const TextStyle(fontSize: 12, color: RuajColors.muted, fontFeatures: [FontFeature.tabularFigures()])),
              ],
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Video
// ---------------------------------------------------------------------------

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.item});
  final DownloadItem item;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final VideoPlayerController _ctrl;
  bool _showControls = true;
  bool _error = false;
  Timer? _hide;

  @override
  void initState() {
    super.initState();
    _ctrl = VideoPlayerController.file(DownloadManager.instance.fileOf(widget.item));
    _ctrl.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      _ctrl.play();
      _scheduleHide();
    }).catchError((Object _) {
      if (mounted) setState(() => _error = true);
    });
    _ctrl.addListener(_tick);
  }

  void _tick() {
    if (mounted) setState(() {});
  }

  void _scheduleHide() {
    _hide?.cancel();
    _hide = Timer(const Duration(seconds: 3), () {
      if (mounted && _ctrl.value.isPlaying) setState(() => _showControls = false);
    });
  }

  @override
  void dispose() {
    _hide?.cancel();
    _ctrl.removeListener(_tick);
    _ctrl.dispose();
    SystemChrome.setPreferredOrientations([]);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = _ctrl.value;
    final ios = isCupertino(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          setState(() => _showControls = !_showControls);
          if (_showControls) _scheduleHide();
        },
        child: Stack(
          children: [
            Center(
              child: _error
                  ? const Text('Video nuk mund të luhet.', style: TextStyle(color: RuajColors.muted))
                  : v.isInitialized
                      ? AspectRatio(aspectRatio: v.aspectRatio, child: VideoPlayer(_ctrl))
                      : const CircularProgressIndicator(),
            ),
            AnimatedOpacity(
              opacity: _showControls ? 1 : 0,
              duration: const Duration(milliseconds: 200),
              child: IgnorePointer(
                ignoring: !_showControls,
                child: Container(
                  color: Colors.black38,
                  child: SafeArea(
                    child: Column(
                      children: [
                        Row(
                          children: [
                            IconButton(
                              tooltip: 'Mbyll',
                              onPressed: () => Navigator.pop(context),
                              icon: Icon(ios ? CupertinoIcons.chevron_down : Icons.arrow_back, color: Colors.white),
                            ),
                            Expanded(
                              child: Text(widget.item.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500)),
                            ),
                            Container(
                              margin: const EdgeInsets.only(right: 12, left: 8),
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(color: RuajColors.accentSoft, borderRadius: BorderRadius.circular(12)),
                              child: const Text('Pa rrjet', style: TextStyle(color: RuajColors.accent, fontSize: 12, fontWeight: FontWeight.w600)),
                            ),
                          ],
                        ),
                        const Spacer(),
                        if (v.isInitialized)
                          IconButton(
                            iconSize: 64,
                            tooltip: v.isPlaying ? 'Pauzë' : 'Luaj',
                            onPressed: () {
                              v.isPlaying ? _ctrl.pause() : _ctrl.play();
                              _scheduleHide();
                            },
                            icon: Icon(v.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled, color: Colors.white),
                          ),
                        const Spacer(),
                        if (v.isInitialized)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                            child: Column(
                              children: [
                                VideoProgressIndicator(
                                  _ctrl,
                                  allowScrubbing: true,
                                  padding: const EdgeInsets.symmetric(vertical: 8),
                                  colors: const VideoProgressColors(
                                    playedColor: RuajColors.accent,
                                    bufferedColor: Colors.white24,
                                    backgroundColor: Colors.white12,
                                  ),
                                ),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(formatDuration(v.position), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                    Text(formatDuration(v.duration), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                                  ],
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
