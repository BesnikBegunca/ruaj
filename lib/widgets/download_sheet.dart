import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../services/youtube_service.dart';
import '../theme.dart';

Future<void> showDownloadSheet(BuildContext context, String videoId) {
  final shell = AppShell.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    barrierColor: Colors.black.withValues(alpha: 0.6),
    builder: (_) => DownloadSheet(
      videoId: videoId,
      onStarted: () => shell.goTo(1),
    ),
  );
}

class DownloadSheet extends StatefulWidget {
  const DownloadSheet({super.key, required this.videoId, required this.onStarted});

  final String videoId;
  final VoidCallback onStarted;

  @override
  State<DownloadSheet> createState() => _DownloadSheetState();
}

class _DownloadSheetState extends State<DownloadSheet> {
  VideoDetails? _details;
  Object? _error;
  MediaKind _kind = MediaKind.video;
  DownloadOption? _picked;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _apply(VideoDetails d) {
    _details = d;
    if (d.video.isEmpty && d.audio.isNotEmpty) _kind = MediaKind.audio;
    _picked = _defaultFor(_kind);
  }

  Future<void> _load() async {
    // Nëse të dhënat janë marrë kur u hap videoja, shfaqi menjëherë.
    final ready = YoutubeService.instance.cached(widget.videoId);
    if (ready != null) {
      setState(() => _apply(ready));
      return;
    }
    setState(() {
      _error = null;
      _details = null;
    });
    try {
      final d = await YoutubeService.instance.details(widget.videoId);
      if (!mounted) return;
      setState(() => _apply(d));
    } catch (e) {
      if (mounted) setState(() => _error = e);
    }
  }

  List<DownloadOption> get _opts =>
      _details == null ? const [] : (_kind == MediaKind.video ? _details!.video : _details!.audio);

  DownloadOption? _defaultFor(MediaKind k) => defaultOption(_details!, k);

  void _setKind(MediaKind k) => setState(() {
        _kind = k;
        _picked = _defaultFor(k);
      });

  void _start() {
    final d = _details;
    final p = _picked;
    if (d == null || p == null) return;
    DownloadManager.instance.start(d, p);
    Navigator.of(context).pop();
    widget.onStarted();
  }

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final bottom = MediaQuery.paddingOf(context).bottom;

    Widget content;
    if (_error != null) {
      content = Padding(
        padding: const EdgeInsets.symmetric(vertical: 32),
        child: Column(
          children: [
            const Icon(Icons.error_outline, size: 40, color: RuajColors.danger),
            const SizedBox(height: 12),
            const Text('Nuk u lexuan të dhënat e videos.', style: TextStyle(fontSize: 16)),
            const SizedBox(height: 4),
            const Text('Kontrollo internetin dhe provo përsëri.', style: TextStyle(color: RuajColors.muted)),
            const SizedBox(height: 16),
            OutlinedButton(onPressed: _load, child: const Text('Provo përsëri')),
          ],
        ),
      );
    } else if (_details == null) {
      content = const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    } else {
      final d = _details!;
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  d.thumbnailUrl,
                  width: 96,
                  height: 54,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => Container(width: 96, height: 54, color: RuajColors.surface3),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, height: 1.3)),
                    const SizedBox(height: 3),
                    Text('${d.author} · ${formatDuration(d.duration)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13, color: RuajColors.muted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ios ? _iosSegment() : _androidChips(),
          const SizedBox(height: 8),
          if (_opts.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text('Nuk ka formate të disponueshme për këtë zgjedhje.',
                  textAlign: TextAlign.center, style: TextStyle(color: RuajColors.muted)),
            )
          else
            ..._opts.map((o) => _optionRow(o, ios)),
          const SizedBox(height: 12),
          Text(
            _kind == MediaKind.video
                ? 'Video ruhet me figurë dhe zë në një skedar MP4.'
                : 'Audio ruhet si ${_picked?.container.toUpperCase() ?? 'M4A'} dhe luhet pa rrjet.',
            style: const TextStyle(fontSize: 13, color: RuajColors.muted),
          ),
          const SizedBox(height: 12),
          SizedBox(
            // I njëjtë në iOS dhe Android: gjerësi e plotë, 52px, me madhësinë në MB.
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: _picked == null ? null : _start,
              style: FilledButton.styleFrom(
                backgroundColor: RuajColors.accent,
                foregroundColor: RuajColors.onAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
              icon: Icon(ios ? CupertinoIcons.arrow_down_to_line : Icons.download, size: 22),
              label: Text(_picked == null ? 'Shkarko' : 'Shkarko · ${formatBytes(_picked!.bytes)}'),
            ),
          ),
        ],
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(16, 0, 16, 16 + bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              margin: EdgeInsets.only(top: ios ? 8 : 14, bottom: ios ? 14 : 18),
              width: ios ? 36 : 32,
              height: ios ? 5 : 4,
              decoration: BoxDecoration(
                color: ios ? const Color(0xFF3A3F4A) : const Color(0xFF5A6170),
                borderRadius: BorderRadius.circular(3),
              ),
            ),
          ),
          if (!ios) ...[
            const Text('Shkarko si', style: TextStyle(fontSize: 22)),
            const SizedBox(height: 16),
          ],
          content,
        ],
      ),
    );
  }

  Widget _iosSegment() => CupertinoSlidingSegmentedControl<MediaKind>(
        groupValue: _kind,
        backgroundColor: RuajColors.surface2,
        thumbColor: const Color(0xFF3A404C),
        onValueChanged: (k) {
          if (k != null) _setKind(k);
        },
        children: const {
          MediaKind.video: Padding(
            padding: EdgeInsets.symmetric(vertical: 7),
            child: Text('Video', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
          MediaKind.audio: Padding(
            padding: EdgeInsets.symmetric(vertical: 7),
            child: Text('Vetëm audio', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
          ),
        },
      );

  Widget _androidChips() => Wrap(
        spacing: 8,
        children: [
          FilterChip(
            label: const Text('Video'),
            selected: _kind == MediaKind.video,
            onSelected: (_) => _setKind(MediaKind.video),
          ),
          FilterChip(
            label: const Text('Vetëm audio'),
            selected: _kind == MediaKind.audio,
            onSelected: (_) => _setKind(MediaKind.audio),
          ),
        ],
      );

  Widget _optionRow(DownloadOption o, bool ios) {
    final on = identical(o, _picked);
    return Material(
      color: on && ios ? const Color(0xFF232A27) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => _picked = o),
        child: SizedBox(
          height: 56,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: on ? RuajColors.accent : const Color(0xFF5A6170), width: 2),
                  ),
                  child: on
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: const BoxDecoration(shape: BoxShape.circle, color: RuajColors.accent),
                        )
                      : null,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    o.kind == MediaKind.video ? o.label : '${o.container.toUpperCase()} · ${o.label}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                  ),
                ),
                Text(
                  o.kind == MediaKind.video ? '${o.container.toUpperCase()} · ${formatBytes(o.bytes)}' : formatBytes(o.bytes),
                  style: const TextStyle(fontSize: 14, color: RuajColors.muted),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Formati i zgjedhur paraprakisht: 720p për video, cilësia më e lartë për audio.
DownloadOption? defaultOption(VideoDetails d, MediaKind k) {
  final list = k == MediaKind.video ? d.video : d.audio;
  if (list.isEmpty) return null;
  if (k == MediaKind.video) {
    return list.firstWhere((o) => o.label.startsWith('720'), orElse: () => list.first);
  }
  return list.first;
}
