import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import 'spotify.dart';

/// Miniatura e skedarit (foto e ruajtur në telefon, ose ikonë).
class MediaThumb extends StatelessWidget {
  const MediaThumb({super.key, required this.item, this.height = 48});

  final DownloadItem item;
  final double height;

  @override
  Widget build(BuildContext context) {
    final audio = item.kind == MediaKind.audio;
    final w = audio ? height : height * 16 / 11;
    final thumb = DownloadManager.instance.thumbOf(item);
    final ios = isCupertino(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(ios ? 8 : 12),
      child: SizedBox(
        width: w,
        height: height,
        child: thumb != null
            ? Image.file(thumb, fit: BoxFit.cover)
            : ColoredBox(
                color: audio ? RuajColors.audioTile : RuajColors.surface3,
                child: Icon(
                  audio ? (ios ? CupertinoIcons.music_note : Icons.music_note) : (ios ? CupertinoIcons.film : Icons.movie_outlined),
                  size: 20,
                  color: audio ? RuajColors.accent : RuajColors.mutedLight,
                ),
              ),
      ),
    );
  }
}

String itemMeta(DownloadItem i) {
  final parts = <String>[
    i.kind == MediaKind.video ? '${i.container.toUpperCase()} · ${i.quality}' : '${i.container.toUpperCase()} · ${i.quality}',
    formatBytes(i.totalBytes),
    if (i.duration != null) formatDuration(i.duration),
  ];
  return parts.join(' · ');
}

/// Rresht për shkarkim në progres.
class ActiveDownloadTile extends StatelessWidget {
  const ActiveDownloadTile({super.key, required this.item});

  final DownloadItem item;

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final pct = (item.progress * 100).round();
    final meta = item.status == DownloadStatus.queued
        ? (item.totalBytes == 0 ? 'Duke përgatitur…' : 'Në pritje · ${item.quality} · ${formatBytes(item.totalBytes)}')
        : '$pct% · ${formatBytes(item.receivedBytes)} / ${formatBytes(item.totalBytes)}'
            '${item.speed > 0 ? ' · ${formatBytes(item.speed.round())}/s' : ''}';
    return SizedBox(
      height: 72,
      child: Padding(
        padding: const EdgeInsets.only(left: 12, right: 4),
        child: Row(
          children: [
            MediaThumb(item: item),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(2),
                    child: LinearProgressIndicator(value: item.totalBytes == 0 ? null : item.progress, minHeight: 4),
                  ),
                  const SizedBox(height: 6),
                  Text(meta, style: const TextStyle(fontSize: 12, color: RuajColors.muted)),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Anulo',
              onPressed: () => DownloadManager.instance.cancel(item),
              icon: Icon(ios ? CupertinoIcons.xmark_circle_fill : Icons.close, color: RuajColors.mutedLight),
            ),
          ],
        ),
      ),
    );
  }
}

/// Rresht për shkarkim që dështoi.
class FailedDownloadTile extends StatelessWidget {
  const FailedDownloadTile({super.key, required this.item});

  final DownloadItem item;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      // Shtyp për të parë arsyen teknike të dështimit.
      onTap: item.detail == null
          ? null
          : () => showDialog<void>(
                context: context,
                builder: (c) => AlertDialog(
                  title: const Text('Pse dështoi'),
                  content: SelectableText(item.detail!, style: const TextStyle(fontSize: 13)),
                  actions: [TextButton(onPressed: () => Navigator.pop(c), child: const Text('Mbyll'))],
                ),
              ),
      child: SizedBox(
      height: 64,
      child: Row(
        children: [
          MediaThumb(item: item, height: 44),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 3),
                Text(item.error ?? 'Dështoi', style: const TextStyle(fontSize: 12, color: RuajColors.danger)),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Provo përsëri',
            onPressed: () => DownloadManager.instance.retry(item),
            icon: const Icon(Icons.refresh, color: RuajColors.accent),
          ),
          IconButton(
            tooltip: 'Hiq',
            onPressed: () => DownloadManager.instance.removeFromList(item),
            icon: const Icon(Icons.close, color: RuajColors.muted),
          ),
        ],
      ),
      ),
    );
  }
}

/// Rresht për skedar të ruajtur (punon pa rrjet).
class SavedTile extends StatelessWidget {
  const SavedTile({super.key, required this.item, required this.onTap, this.trailing});

  final DownloadItem item;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    return Dismissible(
      key: ValueKey(item.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        color: RuajColors.danger,
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      confirmDismiss: (_) => confirmDelete(context, item),
      onDismissed: (_) => DownloadManager.instance.delete(item),
      child: InkWell(
        onTap: onTap,
        onLongPress: () async {
          if (await confirmDelete(context, item)) DownloadManager.instance.delete(item);
        },
        child: Container(
          height: 64,
          decoration: ios ? const BoxDecoration(border: Border(bottom: BorderSide(color: Color(0xFF1F232B)))) : null,
          child: Row(
            children: [
              MediaThumb(item: item, height: 44),
              SizedBox(width: ios ? 12 : 16),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 3),
                    Text(itemMeta(item), maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: RuajColors.muted)),
                  ],
                ),
              ),
              trailing ??
                  Container(
                    width: 22,
                    height: 22,
                    margin: const EdgeInsets.only(left: 8),
                    decoration: const BoxDecoration(color: RuajColors.accentSoft, shape: BoxShape.circle),
                    child: Icon(ios ? CupertinoIcons.checkmark : Icons.check, size: 13, color: RuajColors.accent),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<bool> confirmDelete(BuildContext context, DownloadItem item) async {
  final ios = isCupertino(context);
  final title = const Text('Fshi skedarin?');
  final body = Text('"${item.title}" do të fshihet nga telefoni dhe nuk mund të rikthehet.');
  final res = await showDialog<bool>(
    context: context,
    builder: (c) => ios
        ? CupertinoAlertDialog(
            title: title,
            content: body,
            actions: [
              CupertinoDialogAction(onPressed: () => Navigator.pop(c, false), child: const Text('Anulo')),
              CupertinoDialogAction(isDestructiveAction: true, onPressed: () => Navigator.pop(c, true), child: const Text('Fshi')),
            ],
          )
        : AlertDialog(
            title: title,
            content: body,
            actions: [
              TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Anulo')),
              TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Fshi', style: TextStyle(color: RuajColors.danger))),
            ],
          ),
  );
  return res ?? false;
}

/// Kopertina katrore e këngës: foto e ruajtur në telefon (ose disku i aplikacionit).
class SongCover extends StatelessWidget {
  const SongCover({super.key, required this.item, required this.size, this.radius = 4});

  final DownloadItem item;
  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final thumb = DownloadManager.instance.thumbOf(item);
    if (thumb == null) return RingArt(size: size, radius: radius);
    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: Image.file(
        thumb,
        width: size,
        height: size,
        fit: BoxFit.cover,
        cacheWidth: (size * 3).round(),
        errorBuilder: (_, __, ___) => RingArt(size: size, radius: radius),
      ),
    );
  }
}
