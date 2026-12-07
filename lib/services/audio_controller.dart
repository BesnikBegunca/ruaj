import 'dart:io';

import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import '../models/download_item.dart';
import 'download_manager.dart';

/// Një luajtës i vetëm për gjithë aplikacionin. Muzika vazhdon kur fiket ekrani,
/// kur del nga luajtësi dhe kontrollohet nga njoftimi / ekrani i kyçur.
class AudioController {
  AudioController._();
  static final AudioController instance = AudioController._();

  final AudioPlayer player = AudioPlayer();
  List<DownloadItem> _queue = const [];

  List<DownloadItem> get queue => _queue;

  DownloadItem? get current {
    final i = player.currentIndex;
    if (i == null || i < 0 || i >= _queue.length) return null;
    return _queue[i];
  }

  /// A po luhet tashmë kjo radhë (që të mos rinisim këngën kur rihapet luajtësi).
  bool isPlayingQueue(List<DownloadItem> items, DownloadItem item) {
    if (current?.id != item.id || _queue.length != items.length) return false;
    for (var i = 0; i < items.length; i++) {
      if (items[i].id != _queue[i].id) return false;
    }
    return true;
  }

  Uri? _artUri;

  /// Kopertina e luajtësit (e njëjta si në dizajn) për njoftimin dhe ekranin e kyçur.
  Future<Uri?> _artwork() async {
    if (_artUri != null) return _artUri;
    try {
      final f = File('${DownloadManager.instance.dir.path}/.artwork.png');
      if (!f.existsSync()) {
        final data = await rootBundle.load('assets/images/artwork.png');
        await f.writeAsBytes(data.buffer.asUint8List(), flush: true);
      }
      _artUri = f.uri;
    } catch (_) {}
    return _artUri;
  }

  Future<void> playQueue(List<DownloadItem> items, int startIndex) async {
    _queue = List.of(items);
    final dm = DownloadManager.instance;
    final art = await _artwork();
    final sources = <AudioSource>[
      for (final e in _queue)
        AudioSource.file(
          dm.fileOf(e).path,
          tag: MediaItem(
            id: e.id,
            title: e.title,
            artist: e.author.isEmpty ? 'Ruaj' : e.author,
            album: 'Ruaj',
            duration: e.duration,
            artUri: art ?? dm.thumbOf(e)?.uri,
          ),
        ),
    ];
    // ignore: deprecated_member_use
    await player.setAudioSource(ConcatenatingAudioSource(children: sources), initialIndex: startIndex);
    player.play();
  }

  Future<void> next() async {
    if (player.hasNext) {
      await player.seekToNext();
    } else if (_queue.isNotEmpty) {
      await player.seek(Duration.zero, index: 0);
    }
    player.play();
  }

  Future<void> previous() async {
    if (player.position > const Duration(seconds: 3) || !player.hasPrevious) {
      await player.seek(Duration.zero);
    } else {
      await player.seekToPrevious();
    }
    player.play();
  }

  Future<void> toggleShuffle() async {
    final on = !player.shuffleModeEnabled;
    if (on) await player.shuffle();
    await player.setShuffleModeEnabled(on);
  }

  Future<void> toggleRepeatOne() =>
      player.setLoopMode(player.loopMode == LoopMode.one ? LoopMode.off : LoopMode.one);

  /// Ndalon dhe zbraz radhën (p.sh. para fshirjes së një skedari).
  Future<void> stop() async {
    await player.stop();
    _queue = const [];
  }
}
