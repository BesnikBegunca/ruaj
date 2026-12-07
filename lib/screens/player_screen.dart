import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';

import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/media_tiles.dart';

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
  static const _favKey = 'ruaj.favorites';

  final _player = AudioPlayer();
  late int _index = widget.startIndex;
  bool _shuffle = false;
  bool _repeatOne = false;
  Set<String> _favorites = {};
  StreamSubscription<PlayerState>? _stateSub;

  DownloadItem get _item => widget.queue[_index];
  DownloadItem? get _nextItem =>
      widget.queue.length > 1 ? widget.queue[(_index + 1) % widget.queue.length] : null;

  @override
  void initState() {
    super.initState();
    _stateSub = _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) _next(auto: true);
    });
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _favorites = (p.getStringList(_favKey) ?? const []).toSet());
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

  Future<void> _toggleFavorite() async {
    setState(() {
      if (!_favorites.remove(_item.id)) _favorites.add(_item.id);
    });
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_favKey, _favorites.toList());
  }

  Future<void> _more() async {
    final ios = isCupertino(context);
    final del = await showModalBottomSheet<bool>(
      context: context,
      builder: (c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: Icon(ios ? CupertinoIcons.trash : Icons.delete_outline, color: RuajColors.danger),
              title: const Text('Fshi nga telefoni', style: TextStyle(color: RuajColors.danger)),
              onTap: () => Navigator.pop(c, true),
            ),
            ListTile(
              leading: Icon(ios ? CupertinoIcons.xmark : Icons.close),
              title: const Text('Anulo'),
              onTap: () => Navigator.pop(c, false),
            ),
          ],
        ),
      ),
    );
    if (del != true || !mounted) return;
    final item = _item;
    if (!await confirmDelete(context, item)) return;
    await _player.stop();
    await DownloadManager.instance.delete(item);
    if (mounted) Navigator.pop(context);
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  static Widget _iconBtn({
    required String tooltip,
    required Widget icon,
    required VoidCallback onPressed,
    double size = 44,
  }) =>
      SizedBox(
        width: size,
        height: size,
        child: IconButton(padding: EdgeInsets.zero, tooltip: tooltip, onPressed: onPressed, icon: icon),
      );

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final next = _nextItem;
    final fav = _favorites.contains(_item.id);

    // --- Shiriti i sipërm ---
    final topBar = ios
        ? SizedBox(
            height: 44,
            child: Row(
              children: [
                _iconBtn(
                  tooltip: 'Mbyll luajtësin',
                  icon: const Icon(CupertinoIcons.chevron_down, size: 24, color: RuajColors.text),
                  onPressed: () => Navigator.pop(context),
                ),
                const Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('PO LUHET NGA', style: TextStyle(fontSize: 11, color: RuajColors.muted, letterSpacing: 0.4)),
                      SizedBox(height: 1),
                      Text('Shkarkimet', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ),
                _iconBtn(
                  tooltip: 'Më shumë',
                  icon: const Icon(CupertinoIcons.ellipsis, size: 22, color: RuajColors.text),
                  onPressed: _more,
                ),
              ],
            ),
          )
        : SizedBox(
            height: 64,
            child: Row(
              children: [
                _iconBtn(
                  size: 48,
                  tooltip: 'Kthehu',
                  icon: const Icon(Icons.arrow_back, size: 24, color: RuajColors.text),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 4),
                const Expanded(child: Text('Po luhet', style: TextStyle(fontSize: 20))),
                _iconBtn(
                  size: 48,
                  tooltip: 'Më shumë',
                  icon: const Icon(Icons.more_vert, size: 22, color: RuajColors.text),
                  onPressed: _more,
                ),
              ],
            ),
          );

    // --- "Pa rrjet" ---
    final offlinePill = ios
        ? Container(
            height: 28,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(color: RuajColors.accentSoft, borderRadius: BorderRadius.circular(14)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(CupertinoIcons.wifi_slash, size: 15, color: RuajColors.accent),
                SizedBox(width: 6),
                Text('Pa rrjet · luhet nga telefoni',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: RuajColors.accent)),
              ],
            ),
          )
        : Container(
            height: 32,
            padding: const EdgeInsets.only(left: 8, right: 12),
            decoration: BoxDecoration(
              border: Border.all(color: const Color(0xFF2F5C43)),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.wifi_off, size: 18, color: RuajColors.accent),
                SizedBox(width: 8),
                Text('Offline · nga memoria e telefonit',
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: RuajColors.onAccentContainer)),
              ],
            ),
          );

    // --- Kontrollet ---
    final controls = Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _iconBtn(
          size: ios ? 44 : 48,
          tooltip: 'Përziej',
          icon: Icon(ios ? CupertinoIcons.shuffle : Icons.shuffle, size: 22,
              color: _shuffle ? RuajColors.accent : RuajColors.muted),
          onPressed: () => setState(() => _shuffle = !_shuffle),
        ),
        _iconBtn(
          size: 52,
          tooltip: 'E mëparshmja',
          icon: Icon(ios ? CupertinoIcons.backward_end_fill : Icons.skip_previous_rounded,
              size: ios ? 30 : 34, color: RuajColors.text),
          onPressed: _prev,
        ),
        StreamBuilder<bool>(
          stream: _player.playingStream,
          builder: (context, snap) {
            final playing = snap.data ?? false;
            return Semantics(
              button: true,
              label: playing ? 'Pauzë' : 'Luaj',
              child: Material(
                color: RuajColors.accent,
                shape: ios ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                child: InkWell(
                  customBorder: ios ? const CircleBorder() : RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  onTap: () => playing ? _player.pause() : _player.play(),
                  child: SizedBox(
                    width: ios ? 76 : 88,
                    height: ios ? 76 : 64,
                    child: Icon(
                      playing
                          ? (ios ? CupertinoIcons.pause_fill : Icons.pause_rounded)
                          : (ios ? CupertinoIcons.play_fill : Icons.play_arrow_rounded),
                      size: 32,
                      color: RuajColors.onAccent,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        _iconBtn(
          size: 52,
          tooltip: 'Tjetra',
          icon: Icon(ios ? CupertinoIcons.forward_end_fill : Icons.skip_next_rounded,
              size: ios ? 30 : 34, color: RuajColors.text),
          onPressed: () => _next(),
        ),
        _iconBtn(
          size: ios ? 44 : 48,
          tooltip: 'Përsërit',
          icon: Icon(
            _repeatOne ? (ios ? CupertinoIcons.repeat_1 : Icons.repeat_one) : (ios ? CupertinoIcons.repeat : Icons.repeat),
            size: 22,
            color: RuajColors.accent.withValues(alpha: _repeatOne ? 1 : 0.55),
          ),
          onPressed: () => setState(() => _repeatOne = !_repeatOne),
        ),
      ],
    );

    // --- Radha ---
    final queueCard = next == null
        ? const SizedBox(height: 56)
        : Material(
            color: RuajColors.surface,
            borderRadius: BorderRadius.circular(ios ? 14 : 16),
            child: InkWell(
              borderRadius: BorderRadius.circular(ios ? 14 : 16),
              onTap: () => _next(),
              child: SizedBox(
                height: 56,
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: ios ? 14 : 16),
                  child: Row(
                    children: [
                      const Icon(Icons.format_list_bulleted, size: 20, color: RuajColors.muted),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ios ? 'Në radhë' : 'Radha', style: const TextStyle(fontSize: 12, color: RuajColors.muted)),
                            const SizedBox(height: 2),
                            Text('${next.title} · ${formatDuration(next.duration)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );

    return Scaffold(
      backgroundColor: RuajColors.bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, c) {
            // Kopertina katrore si në dizajn; zvogëlohet në ekrane të ulëta.
            final fixed = ios ? 470.0 : 490.0;
            final art = (c.maxWidth - 64).clamp(120.0, (c.maxHeight - fixed).clamp(120.0, 400.0));
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsets.fromLTRB(ios ? 16 : 12, ios ? 10 : 0, ios ? 16 : 12, 0),
                  child: topBar,
                ),
                Expanded(
                  child: Padding(
              padding: EdgeInsets.fromLTRB(32, 0, 32, ios ? 10 : 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SizedBox(height: ios ? 14 : 12),
                  Align(alignment: ios ? Alignment.center : Alignment.centerLeft, child: offlinePill),
                  const SizedBox(height: 20),
                  Center(child: _Artwork(size: art, radius: ios ? 20 : 28)),
                  SizedBox(height: ios ? 24 : 20),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_item.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 22,
                                  height: ios ? 1.2 : 28 / 22,
                                  fontWeight: ios ? FontWeight.w700 : FontWeight.w500,
                                )),
                            const SizedBox(height: 4),
                            Text(
                              [
                                if (_item.author.isNotEmpty) _item.author,
                                '${_item.container.toUpperCase()} ${_item.quality}'.trim(),
                              ].join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: ios ? 16 : 15, color: RuajColors.muted),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      _iconBtn(
                        size: ios ? 44 : 48,
                        tooltip: fav ? 'Hiq nga të preferuarat' : 'Shto te të preferuarat',
                        icon: Icon(
                          fav ? (ios ? CupertinoIcons.heart_fill : Icons.favorite) : (ios ? CupertinoIcons.heart : Icons.favorite_border),
                          size: 24,
                          color: RuajColors.accent,
                        ),
                        onPressed: _toggleFavorite,
                      ),
                    ],
                  ),
                  SizedBox(height: ios ? 22 : 20),
                  _Scrubber(player: _player, ios: ios),
                  const SizedBox(height: 18),
                  controls,
                  const Spacer(),
                  queueCard,
                ],
              ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Kopertina e dizajnit: katror i gjelbër i errët me rrathë koncentrikë.
class _Artwork extends StatelessWidget {
  const _Artwork({required this.size, required this.radius});
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: RuajColors.audioTile, borderRadius: BorderRadius.circular(radius)),
      alignment: Alignment.center,
      child: SizedBox(
        width: size * 180 / 326,
        height: size * 180 / 326,
        child: const CustomPaint(painter: _RingsPainter()),
      ),
    );
  }
}

class _RingsPainter extends CustomPainter {
  const _RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final u = size.width / 100; // viewBox 0 0 100 100
    void ring(double r, double w, double opacity) {
      canvas.drawCircle(
        c,
        r * u,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = w * u
          ..color = RuajColors.accent.withValues(alpha: opacity),
      );
    }

    ring(46, 1, 0.35);
    ring(36, 1, 0.5);
    ring(26, 1.2, 0.7);
    canvas.drawCircle(c, 8 * u, Paint()..color = RuajColors.accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Shiriti i kohës si në dizajn: iOS = vijë e hollë e bardhë me pikë;
/// Android = vijë e trashë e gjelbër me shenjë vertikale.
class _Scrubber extends StatefulWidget {
  const _Scrubber({required this.player, required this.ios});
  final AudioPlayer player;
  final bool ios;

  @override
  State<_Scrubber> createState() => _ScrubberState();
}

class _ScrubberState extends State<_Scrubber> {
  double? _drag; // 0..1 gjatë tërheqjes

  double _fraction(Offset local, double width) => (local.dx / width).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    const timeStyle = TextStyle(fontSize: 12, color: RuajColors.muted, fontFeatures: [FontFeature.tabularFigures()]);
    return StreamBuilder<Duration>(
      stream: widget.player.positionStream,
      builder: (context, snap) {
        final total = widget.player.duration ?? Duration.zero;
        final pos = snap.data ?? Duration.zero;
        final totalMs = total.inMilliseconds;
        final f = _drag ?? (totalMs == 0 ? 0.0 : (pos.inMilliseconds / totalMs).clamp(0.0, 1.0));
        final shown = Duration(milliseconds: (f * totalMs).round());
        final remaining = total - shown;

        void seekTo(double frac) => widget.player.seek(Duration(milliseconds: (frac * totalMs).round()));

        return Column(
          children: [
            LayoutBuilder(
              builder: (context, c) => GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) => seekTo(_fraction(d.localPosition, c.maxWidth)),
                onHorizontalDragStart: (d) => setState(() => _drag = _fraction(d.localPosition, c.maxWidth)),
                onHorizontalDragUpdate: (d) => setState(() => _drag = _fraction(d.localPosition, c.maxWidth)),
                onHorizontalDragEnd: (_) {
                  if (_drag != null) seekTo(_drag!);
                  setState(() => _drag = null);
                },
                child: SizedBox(
                  height: 24,
                  width: c.maxWidth,
                  child: CustomPaint(painter: _TrackPainter(fraction: f, ios: widget.ios)),
                ),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(formatDuration(shown), style: timeStyle),
                Text(widget.ios ? '-${formatDuration(remaining)}' : formatDuration(total), style: timeStyle),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _TrackPainter extends CustomPainter {
  _TrackPainter({required this.fraction, required this.ios});
  final double fraction;
  final bool ios;

  @override
  void paint(Canvas canvas, Size size) {
    final cy = size.height / 2;
    final w = size.width;
    if (ios) {
      final track = RRect.fromLTRBR(0, cy - 2, w, cy + 2, const Radius.circular(2));
      canvas.drawRRect(track, Paint()..color = RuajColors.track);
      final x = w * fraction;
      canvas.drawRRect(RRect.fromLTRBR(0, cy - 2, x, cy + 2, const Radius.circular(2)), Paint()..color = RuajColors.text);
      canvas.drawCircle(Offset(x.clamp(6.0, w - 6), cy), 6, Paint()..color = RuajColors.text);
    } else {
      const gap = 6.0;
      const thumbW = 4.0;
      final x = (w - thumbW - gap * 2) * fraction;
      if (x > 0) {
        canvas.drawRRect(RRect.fromLTRBR(0, cy - 3, x, cy + 3, const Radius.circular(3)), Paint()..color = RuajColors.accent);
      }
      final tx = x + gap;
      canvas.drawRRect(RRect.fromLTRBR(tx, cy - 10, tx + thumbW, cy + 10, const Radius.circular(2)), Paint()..color = RuajColors.accent);
      final rx = tx + thumbW + gap;
      if (rx < w) {
        canvas.drawRRect(RRect.fromLTRBR(rx, cy - 3, w, cy + 3, const Radius.circular(3)), Paint()..color = const Color(0xFF2C3A33));
      }
    }
  }

  @override
  bool shouldRepaint(covariant _TrackPainter old) => old.fraction != fraction || old.ios != ios;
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
