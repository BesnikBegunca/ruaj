import 'package:flutter/material.dart';

import '../config.dart';
import '../main.dart';
import '../models/download_item.dart';
import '../services/audio_controller.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/media_tiles.dart';
import '../widgets/spotify.dart';
import 'player_screen.dart';

/// Biblioteka e muzikës në stil Spotify: kartë "Të gjitha këngët" me butonin e madh
/// play, rrjetë me këngët e fundit dhe lista e plotë.
class MusicScreen extends StatelessWidget {
  const MusicScreen({super.key});

  static String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Mirëmëngjes';
    if (h < 18) return 'Mirëdita';
    return 'Mirëmbrëma';
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final audio = AudioController.instance;

    return ListenableBuilder(
      listenable: DownloadManager.instance,
      builder: (context, _) {
        final songs = DownloadManager.instance.music;
        final active = DownloadManager.instance.active;
        final failed = DownloadManager.instance.failed;
        final totalSec = songs.fold<int>(0, (s, e) => s + (e.durationSeconds ?? 0));

        return StreamBuilder<int?>(
          stream: audio.player.currentIndexStream,
          builder: (context, _) {
            final playingId = audio.current?.id;
            return CustomScrollView(
              slivers: [
                // Gradient i gjelbër lart, si te Spotify.
                SliverToBoxAdapter(
                  child: Container(
                    padding: EdgeInsets.fromLTRB(16, top + 8, 16, 8),
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Color(0xFF1F4A33), RuajColors.bg],
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        PageHeader(_greeting()),
                        const SizedBox(height: 8),
                        if (songs.isNotEmpty) _QuickGrid(songs: songs.take(6).toList(), playingId: playingId),
                      ],
                    ),
                  ),
                ),
                // Shkarkimet në progres (çdo gjë ruhet këtu te Muzika).
                if (active.isNotEmpty || failed.isNotEmpty) ...[
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(16, 16, 16, 4),
                      child: Text('Po shkarkohen', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    ),
                  ),
                  SliverList.list(children: [
                    for (final a in active) ActiveDownloadTile(key: ValueKey(a.id), item: a),
                    for (final f in failed)
                      Padding(
                        key: ValueKey(f.id),
                        padding: const EdgeInsets.only(left: 16, right: 4),
                        child: FailedDownloadTile(item: f),
                      ),
                  ]),
                ],
                if (songs.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.library_music_outlined, size: 56, color: RuajColors.muted),
                          const SizedBox(height: 16),
                          const Text('Biblioteka është bosh',
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 6),
                          Text(kYoutube ? 'Kërko një këngë dhe shtyp shigjetën ⬇. Çdo gjë që shkarkon ruhet këtu.' : 'Shto muzikë te "Kërko": importo nga Files ose shkarko nga një lidhje.',
                              textAlign: TextAlign.center, style: const TextStyle(color: RuajColors.muted)),
                          const SizedBox(height: 20),
                          FilledButton(
                            onPressed: () => AppShell.of(context).goTo(0),
                            style: FilledButton.styleFrom(
                              backgroundColor: RuajColors.text,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                              textStyle: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            child: Text(kYoutube ? 'Gjej muzikë' : 'Shto muzikë'),
                          ),
                        ],
                      ),
                    ),
                  )
                else ...[
                  // Karta "Të gjitha këngët".
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                      child: Row(
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(4),
                              gradient: const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFF3BE08A), Color(0xFF1F4A33)],
                              ),
                            ),
                            child: const Icon(Icons.download_done_rounded, color: Colors.white, size: 30),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Të gjitha këngët',
                                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Row(
                                  children: [
                                    const Icon(Icons.arrow_circle_down, size: 15, color: RuajColors.accent),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        '${songs.length} këngë · ${formatDuration(Duration(seconds: totalSec))}',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13, color: RuajColors.muted),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Përziej',
                            onPressed: () async {
                              openItem(context, songs.first, music: true);
                              await Future<void>.delayed(const Duration(milliseconds: 400));
                              if (!audio.player.shuffleModeEnabled) await audio.toggleShuffle();
                            },
                            icon: const Icon(Icons.shuffle_rounded, color: RuajColors.muted, size: 26),
                          ),
                          const SizedBox(width: 4),
                          StreamBuilder<bool>(
                            stream: audio.player.playingStream,
                            builder: (context, snap) {
                              final playingHere = (snap.data ?? false) && playingId != null;
                              return BigPlayButton(
                                playing: playingHere,
                                onPressed: () {
                                  if (playingHere) {
                                    audio.player.pause();
                                  } else if (playingId != null) {
                                    audio.player.play();
                                  } else {
                                    openItem(context, songs.first, music: true);
                                  }
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverList.builder(
                    itemCount: songs.length,
                    itemBuilder: (context, i) => _SongRow(
                      item: songs[i],
                      playing: songs[i].id == playingId,
                    ),
                  ),
                  const SliverToBoxAdapter(child: SizedBox(height: 16)),
                ],
              ],
            );
          },
        );
      },
    );
  }
}

/// Rrjeta 2×3 me këngët e fundit (si faqja kryesore e Spotify).
class _QuickGrid extends StatelessWidget {
  const _QuickGrid({required this.songs, required this.playingId});

  final List<DownloadItem> songs;
  final String? playingId;

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.zero,
      itemCount: songs.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        mainAxisExtent: 56,
      ),
      itemBuilder: (context, i) {
        final s = songs[i];
        final on = s.id == playingId;
        return Material(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(4),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => openItem(context, s, music: true),
            child: Row(
              children: [
                SongCover(item: s, size: 56, radius: 0),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                      color: on ? RuajColors.accent : RuajColors.text,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Rresht kënge: kopertinë, titull (i gjelbër kur po luhet), autori · kohëzgjatja, ⋮.
class _SongRow extends StatelessWidget {
  const _SongRow({required this.item, required this.playing});

  final DownloadItem item;
  final bool playing;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => openItem(context, item, music: true),
      onLongPress: () async {
        if (await confirmDelete(context, item)) DownloadManager.instance.delete(item);
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        child: Row(
          children: [
            SongCover(item: item, size: 52),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: playing ? RuajColors.accent : RuajColors.text,
                      )),
                  const SizedBox(height: 3),
                  Row(
                    children: [
                      const Icon(Icons.arrow_circle_down, size: 14, color: RuajColors.accent),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          [if (item.author.isNotEmpty) item.author, formatDuration(item.duration)]
                              .where((e) => e.isNotEmpty)
                              .join(' • '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, color: RuajColors.muted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            IconButton(
              tooltip: 'Fshi',
              onPressed: () async {
                if (await confirmDelete(context, item)) DownloadManager.instance.delete(item);
              },
              icon: const Icon(Icons.more_vert, color: RuajColors.muted),
            ),
          ],
        ),
      ),
    );
  }
}
