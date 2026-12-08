import 'dart:io';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import '../models/download_item.dart';

/// Një mundësi shkarkimi që i shfaqet përdoruesit në panelin "Shkarko".
class DownloadOption {
  DownloadOption({
    required this.kind,
    required this.label,
    required this.container,
    required this.bytes,
    required this.stream,
    required this.sortKey,
  });

  final MediaKind kind;
  final String label; // "720p" / "128 kbps"
  final String container; // mp4 / m4a / webm
  final int bytes;
  final StreamInfo stream;
  final num sortKey;
}

class VideoDetails {
  VideoDetails({
    required this.id,
    required this.title,
    required this.author,
    required this.duration,
    required this.thumbnailUrl,
    required this.video,
    required this.audio,
  });

  final String id;
  final String title;
  final String author;
  final Duration? duration;
  final String thumbnailUrl;
  final List<DownloadOption> video;
  final List<DownloadOption> audio;
}

/// Një rezultat kërkimi, i pavarur nga burimi.
class SearchResult {
  SearchResult({required this.id, required this.title, required this.author, required this.duration, required this.thumb});

  final String id;
  final String title;
  final String author;
  final Duration? duration;
  final String thumb;
}

class SearchPage {
  SearchPage(this.items, this._next);

  final List<SearchResult> items;
  final Future<SearchPage?> Function() _next;

  Future<SearchPage?> next() => _next();
}

class YoutubeService {
  YoutubeService._();
  static final YoutubeService instance = YoutubeService._();

  final YoutubeExplode _yt = YoutubeExplode();

  static final RegExp _idRe = RegExp(r'(?:v=|/shorts/|youtu\.be/|/embed/|/live/)([A-Za-z0-9_-]{11})');

  /// Kthen ID-në e videos nëse URL-ja është faqe videoje, përndryshe null.
  static String? videoIdFromUrl(String? url) {
    if (url == null || url.isEmpty) return null;
    final uri = Uri.tryParse(url);
    if (uri == null) return null;
    final host = uri.host.toLowerCase();
    if (!(host.endsWith('youtube.com') || host == 'youtu.be' || host.endsWith('youtube-nocookie.com'))) {
      return null;
    }
    final m = _idRe.firstMatch(url);
    return m?.group(1);
  }

  final Map<String, Future<VideoDetails>> _pending = {};
  final Map<String, VideoDetails> _ready = {};

  /// Të dhënat e gatshme (pa pritur), nëse janë marrë më parë.
  VideoDetails? cached(String videoId) => _ready[videoId];

  /// Merr të dhënat një herë dhe i mban në memorie; thirret sapo hapet videoja,
  /// që paneli "Shkarko si" të hapet menjëherë.
  Future<VideoDetails> details(String videoId) {
    final ready = _ready[videoId];
    if (ready != null) return Future.value(ready);
    final pending = _pending[videoId];
    if (pending != null) return pending;
    final f = fetch(videoId);
    _pending[videoId] = f;
    f.then((d) {
      _pending.remove(videoId);
      if (_ready.length > 20) _ready.remove(_ready.keys.first);
      _ready[videoId] = d;
    }, onError: (Object _) {
      _pending.remove(videoId);
    });
    return f;
  }

  /// Hiq nga memoria (p.sh. kur lidhjet e shkarkimit kanë skaduar).
  void invalidate(String videoId) {
    _ready.remove(videoId);
    _pending.remove(videoId);
  }

  Future<VideoDetails> fetch(String videoId) async {
    // Të dhënat e videos dhe formatet merren njëkohësisht, me kufi kohe.
    final videoF = _yt.videos.get(videoId).timeout(const Duration(seconds: 12));
    final manifestF = _manifest(videoId);
    videoF.ignore();
    manifestF.ignore();
    Video? video;
    try {
      video = await videoF;
    } catch (_) {
      // Titulli mund të mungojë; formatet janë ato që duhen për shkarkim.
    }
    StreamManifest manifest;
    try {
      manifest = await manifestF;
    } catch (e) {
      // Videot zyrtare (VEVO/labelet) shpesh bllokohen: gjej një version tjetër të së njëjtës këngë.
      final alt = video == null ? null : await _alternativeManifest(video);
      if (alt == null) rethrow;
      manifest = alt;
    }
    // Video: streamet "muxed" kanë figurë + zë në një skedar (zakonisht deri 360p/720p).
    final seen = <String>{};
    final videoOpts = <DownloadOption>[];
    final muxed = manifest.muxed.toList()
      ..sort((a, b) => b.videoResolution.height.compareTo(a.videoResolution.height));
    for (final s in muxed) {
      final key = '${s.qualityLabel}-${s.container.name}';
      if (!seen.add(key)) continue;
      if (Platform.isIOS && s.container.name != 'mp4') continue; // iOS luan vetëm mp4
      videoOpts.add(DownloadOption(
        kind: MediaKind.video,
        label: s.qualityLabel,
        container: s.container.name,
        bytes: s.size.totalBytes,
        stream: s,
        sortKey: s.videoResolution.height,
      ));
    }

    // Audio: preferojmë mp4/m4a (AAC) sepse luhet kudo, edhe në iPhone.
    final audioOpts = <DownloadOption>[];
    final audio = manifest.audioOnly.toList()
      ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
    final seenA = <String>{};
    for (final s in audio) {
      final isMp4 = s.container.name == 'mp4';
      if (Platform.isIOS && !isMp4) continue;
      final kbps = s.bitrate.kiloBitsPerSecond.round();
      final ext = isMp4 ? 'm4a' : s.container.name;
      final key = '$ext-${(kbps / 32).round()}';
      if (!seenA.add(key)) continue;
      audioOpts.add(DownloadOption(
        kind: MediaKind.audio,
        label: '$kbps kbps',
        container: ext,
        bytes: s.size.totalBytes,
        stream: s,
        sortKey: kbps,
      ));
    }
    audioOpts.sort((a, b) {
      final am = a.container == 'm4a' ? 1 : 0;
      final bm = b.container == 'm4a' ? 1 : 0;
      if (am != bm) return bm - am;
      return b.sortKey.compareTo(a.sortKey);
    });

    return VideoDetails(
      id: videoId,
      title: video?.title ?? '',
      author: video?.author ?? '',
      duration: video?.duration,
      thumbnailUrl: video?.thumbnails.mediumResUrl ?? 'https://i.ytimg.com/vi/$videoId/mqdefault.jpg',
      video: videoOpts,
      audio: audioOpts.take(4).toList(),
    );
  }

  /// Kërkon këngë/video. Kthen faqen e parë; [SearchPage.next] sjell të tjerat.
  Future<SearchPage> search(String query) async {
    final list = await _yt.search.search(query);
    return _wrap(list);
  }

  SearchPage _wrap(VideoSearchList list) {
    final items = <SearchResult>[
      for (final v in list)
        if (v.duration != null && v.duration! > Duration.zero) // pa transmetime live
          SearchResult(
            id: v.id.value,
            title: v.title,
            author: v.author,
            duration: v.duration,
            thumb: v.thumbnails.highResUrl,
          ),
    ];
    return SearchPage(items, () async {
      final n = await list.nextPage();
      return n == null ? null : _wrap(n);
    });
  }

  static final _clientSets = <List<YoutubeApiClient>?>[
    null,
    [YoutubeApiClient.android],
    [YoutubeApiClient.androidVr],
    [YoutubeApiClient.ios],
  ];

  /// Provon klientë të ndryshëm të YouTube me radhë, secilin me kufi kohe.
  Future<StreamManifest> _manifest(String videoId, {Duration timeout = const Duration(seconds: 12)}) async {
    Object? lastError;
    for (final clients in _clientSets) {
      try {
        final f = clients == null
            ? _yt.videos.streamsClient.getManifest(videoId)
            : _yt.videos.streamsClient.getManifest(videoId, ytClients: clients);
        final m = await f.timeout(timeout);
        if (m.audioOnly.isNotEmpty || m.muxed.isNotEmpty) return m;
      } catch (e) {
        lastError = e;
      }
    }
    throw lastError ?? StateError('Nuk ka formate');
  }

  static final _noise = RegExp(
    r'\s*[\(\[][^\)\]]*(official|video|audio|lyric|visuali[sz]er|4k|hd|clip|music)[^\)\]]*[\)\]]',
    caseSensitive: false,
  );

  /// Kërkon "titull audio" / "titull lyrics" dhe merr variantin e parë me kohëzgjatje
  /// të ngjashme (±20 s) që lejon shkarkimin.
  Future<StreamManifest?> _alternativeManifest(Video original) async {
    final title = original.title.replaceAll(_noise, '').trim();
    final tried = <String>{original.id.value};
    for (final suffix in ['audio', 'lyrics', 'topic']) {
      List<Video> results;
      try {
        results = await _yt.search.search('$title $suffix').timeout(const Duration(seconds: 10));
      } catch (_) {
        continue;
      }
      var checked = 0;
      for (final v in results) {
        if (checked >= 3) break;
        if (!tried.add(v.id.value)) continue;
        final d0 = original.duration;
        final d1 = v.duration;
        if (d0 != null && d1 != null && (d0 - d1).inSeconds.abs() > 20) continue;
        checked++;
        try {
          return await _manifest(v.id.value, timeout: const Duration(seconds: 8));
        } catch (_) {}
      }
    }
    return null;
  }

  Stream<List<int>> open(StreamInfo info) => _yt.videos.streamsClient.get(info);
}

/// Formati që shkarkohet me një klik: 720p (ose më i miri) për video,
/// cilësia më e lartë për audio.
DownloadOption? defaultOption(VideoDetails d, MediaKind k) {
  final list = k == MediaKind.video ? d.video : d.audio;
  if (list.isEmpty) return null;
  if (k == MediaKind.video) {
    return list.firstWhere((o) => o.label.startsWith('720'), orElse: () => list.first);
  }
  return list.first;
}
