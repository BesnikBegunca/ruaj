import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

import '../screens/player_screen.dart';
import '../services/audio_controller.dart';
import '../theme.dart';
import 'media_tiles.dart';

/// Luajtësi i vogël mbi menunë poshtë (stil Spotify): shfaqet kur luhet muzikë.
class MiniPlayer extends StatelessWidget {
  const MiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AudioController.instance;
    return StreamBuilder<int?>(
      stream: c.player.currentIndexStream,
      builder: (context, _) {
        final item = c.current;
        if (item == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 6),
          child: Material(
            color: const Color(0xFF1F3A2D),
            borderRadius: BorderRadius.circular(8),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                final i = c.player.currentIndex ?? 0;
                Navigator.of(context, rootNavigator: true).push(MaterialPageRoute<void>(
                  fullscreenDialog: true,
                  builder: (_) => AudioPlayerScreen(queue: c.queue, startIndex: i),
                ));
              },
              child: SizedBox(
                height: 58,
                child: Column(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const SizedBox(width: 8),
                          SongCover(item: item, size: 42),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(item.author.isEmpty ? 'Ruaj' : item.author,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 12, color: RuajColors.mutedLight)),
                              ],
                            ),
                          ),
                          StreamBuilder<bool>(
                            stream: c.player.playingStream,
                            builder: (context, snap) {
                              final playing = snap.data ?? false;
                              return IconButton(
                                tooltip: playing ? 'Pauzë' : 'Luaj',
                                onPressed: () => playing ? c.player.pause() : c.player.play(),
                                icon: Icon(playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                                    size: 30, color: RuajColors.text),
                              );
                            },
                          ),
                          const SizedBox(width: 4),
                        ],
                      ),
                    ),
                    _MiniProgress(player: c.player),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _MiniProgress extends StatelessWidget {
  const _MiniProgress({required this.player});
  final AudioPlayer player;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Duration>(
      stream: player.positionStream,
      builder: (context, snap) {
        final total = player.duration?.inMilliseconds ?? 0;
        final pos = snap.data?.inMilliseconds ?? 0;
        final f = total == 0 ? 0.0 : (pos / total).clamp(0.0, 1.0);
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: SizedBox(
            height: 2,
            child: Stack(
              children: [
                Container(color: Colors.white24),
                FractionallySizedBox(widthFactor: f, child: Container(color: RuajColors.text)),
              ],
            ),
          ),
        );
      },
    );
  }
}
