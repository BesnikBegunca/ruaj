import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../main.dart';
import '../models/download_item.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/media_tiles.dart';
import 'player_screen.dart';

/// Të gjitha këngët e shkarkuara, gati për t'u luajtur pa rrjet.
class MusicScreen extends StatelessWidget {
  const MusicScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final top = MediaQuery.paddingOf(context).top;

    return ListenableBuilder(
      listenable: DownloadManager.instance,
      builder: (context, _) {
        final songs = DownloadManager.instance.done.where((e) => e.kind == MediaKind.audio).toList();
        final totalSec = songs.fold<int>(0, (s, e) => s + (e.durationSeconds ?? 0));

        return ListView(
          padding: EdgeInsets.fromLTRB(16, top + (ios ? 10 : 8), 16, 24),
          children: [
            SizedBox(
              height: ios ? 44 : 56,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text('Muzika',
                    style: ios
                        ? const TextStyle(fontSize: 32, fontWeight: FontWeight.w700, letterSpacing: -0.5)
                        : const TextStyle(fontSize: 22)),
              ),
            ),
            const SizedBox(height: 8),
            if (songs.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 48),
                child: Column(
                  children: [
                    const Icon(Icons.library_music_outlined, size: 48, color: RuajColors.muted),
                    const SizedBox(height: 12),
                    const Text('Nuk ke muzikë të ruajtur', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                    const SizedBox(height: 4),
                    const Text('Te paneli "Shkarko" zgjidh "Vetëm audio".', style: TextStyle(color: RuajColors.muted)),
                    const SizedBox(height: 16),
                    OutlinedButton(onPressed: () => AppShell.of(context).goTo(0), child: const Text('Hap shfletuesin')),
                  ],
                ),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: Text('${songs.length} këngë · ${formatDuration(Duration(seconds: totalSec))}',
                        style: const TextStyle(color: RuajColors.muted, fontSize: 13)),
                  ),
                  FilledButton.icon(
                    onPressed: () => openItem(context, songs.first),
                    style: FilledButton.styleFrom(
                      backgroundColor: RuajColors.accent,
                      foregroundColor: RuajColors.onAccent,
                    ),
                    icon: Icon(ios ? CupertinoIcons.play_fill : Icons.play_arrow),
                    label: const Text('Luaj të gjitha'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ...songs.map((s) => SavedTile(
                    key: ValueKey(s.id),
                    item: s,
                    onTap: () => openItem(context, s),
                    trailing: const Padding(
                      padding: EdgeInsets.only(left: 8),
                      child: Icon(Icons.play_circle_outline, color: RuajColors.accent),
                    ),
                  )),
            ],
          ],
        );
      },
    );
  }
}
