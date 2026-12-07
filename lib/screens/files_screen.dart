import 'package:flutter/material.dart';

import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/media_tiles.dart';
import 'player_screen.dart';

/// Të gjithë skedarët e ruajtur, renditur sipas madhësisë, me hapësirën e zënë.
class FilesScreen extends StatelessWidget {
  const FilesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final top = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: DownloadManager.instance,
      builder: (context, _) {
        final m = DownloadManager.instance;
        final files = m.done.toList()..sort((a, b) => b.totalBytes.compareTo(a.totalBytes));
        final videoBytes = files.where((e) => e.kind == MediaKind.video).fold<int>(0, (s, e) => s + e.totalBytes);
        final audioBytes = files.where((e) => e.kind == MediaKind.audio).fold<int>(0, (s, e) => s + e.totalBytes);
        final total = videoBytes + audioBytes;

        return ListView(
          padding: EdgeInsets.fromLTRB(16, top + (ios ? 10 : 8), 16, 24),
          children: [
            SizedBox(
              height: ios ? 44 : 56,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Skedarët',
                    style: ios
                        ? const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5)
                        : const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: RuajColors.surface, borderRadius: BorderRadius.circular(ios ? 14 : 16)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Hapësira e përdorur nga Ruaj', style: TextStyle(color: RuajColors.muted, fontSize: 13)),
                  const SizedBox(height: 4),
                  Text(formatBytes(total), style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: SizedBox(
                      height: 8,
                      child: total == 0
                          ? const ColoredBox(color: RuajColors.track)
                          : Row(
                              children: [
                                Expanded(flex: videoBytes == 0 ? 0 : (videoBytes * 1000 ~/ total).clamp(1, 1000), child: const ColoredBox(color: RuajColors.mutedLight)),
                                if (videoBytes > 0 && audioBytes > 0) const SizedBox(width: 2),
                                Expanded(flex: audioBytes == 0 ? 0 : (audioBytes * 1000 ~/ total).clamp(1, 1000), child: const ColoredBox(color: RuajColors.accent)),
                              ],
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      const _Dot(color: RuajColors.mutedLight),
                      Text(' Video ${formatBytes(videoBytes)}', style: const TextStyle(fontSize: 13)),
                      const SizedBox(width: 16),
                      const _Dot(color: RuajColors.accent),
                      Text(' Muzikë ${formatBytes(audioBytes)}', style: const TextStyle(fontSize: 13)),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            const Text('Rrëshqit majtas ose shtyp gjatë për ta fshirë një skedar.',
                style: TextStyle(fontSize: 12, color: RuajColors.muted)),
            const SizedBox(height: 4),
            ...files.map((f) => SavedTile(
                  key: ValueKey(f.id),
                  item: f,
                  onTap: () => openItem(context, f),
                  trailing: Padding(
                    padding: const EdgeInsets.only(left: 8),
                    child: Text(formatBytes(f.totalBytes), style: const TextStyle(fontSize: 13, color: RuajColors.muted)),
                  ),
                )),
          ],
        );
      },
    );
  }
}

class _Dot extends StatelessWidget {
  const _Dot({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) =>
      Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle));
}
