import 'dart:async';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

Future<void> tryDownload(YoutubeExplode yt, String label, StreamInfo s) async {
  var got = 0;
  final sw = Stopwatch()..start();
  try {
    await for (final chunk in yt.videos.streamsClient.get(s).timeout(const Duration(seconds: 25))) {
      got += chunk.length;
      if (got > 512 * 1024) break;
    }
    print('  [$label] DOWNLOAD OK ${got} bytes in ${sw.elapsedMilliseconds} ms (${s.container.name} ${s.bitrate.kiloBitsPerSecond.round()}kbps total=${s.size.totalBytes})');
  } catch (e) {
    print('  [$label] DOWNLOAD FAIL after $got bytes: ${e.toString().split('\n').first}');
  }
}

Future<void> testManifest(YoutubeExplode yt, String id, String label, List<YoutubeApiClient>? clients) async {
  final sw = Stopwatch()..start();
  try {
    final m = clients == null
        ? await yt.videos.streamsClient.getManifest(id)
        : await yt.videos.streamsClient.getManifest(id, ytClients: clients);
    print('[$label] manifest ${sw.elapsedMilliseconds} ms: muxed=${m.muxed.length} audio=${m.audioOnly.length} video=${m.videoOnly.length}');
    final audio = m.audioOnly.where((a) => a.container.name == 'mp4').toList()
      ..sort((a, b) => b.bitrate.bitsPerSecond.compareTo(a.bitrate.bitsPerSecond));
    if (audio.isNotEmpty) await tryDownload(yt, '$label audio-mp4', audio.first);
    if (m.muxed.isNotEmpty) await tryDownload(yt, '$label muxed', m.muxed.first);
  } catch (e) {
    print('[$label] manifest FAIL ${sw.elapsedMilliseconds} ms: ${e.toString().split('\n').first}');
  }
}

Future<void> main() async {
  final yt = YoutubeExplode();
  final sw = Stopwatch()..start();
  String id = 'dQw4w9WgXcQ';
  try {
    final r = await yt.search.search('dua lipa houdini');
    print('search ${sw.elapsedMilliseconds} ms: ${r.length} results; first=${r.first.id} ${r.first.title}');
    id = r.first.id.value;
  } catch (e) {
    print('search FAIL: $e');
  }
  final clients = <String, YoutubeApiClient>{
    'android': YoutubeApiClient.android,
    'androidMusic': YoutubeApiClient.androidMusic,
    'androidVr': YoutubeApiClient.androidVr,
    'ios': YoutubeApiClient.ios,
    'safari': YoutubeApiClient.safari,
    'tv': YoutubeApiClient.tv,
    'mediaConnect': YoutubeApiClient.mediaConnect,
    'mweb': YoutubeApiClient.mweb,
    'tvSimplyEmbedded': YoutubeApiClient.tvSimplyEmbedded,
  };
  for (final vid in [id, 'kTJczUoc26U', 'dQw4w9WgXcQ']) {
    print('=== video $vid ===');
    await testManifest(yt, vid, 'default', null);
    for (final e in clients.entries) {
      await testManifest(yt, vid, e.key, [e.value]);
    }
  }
  yt.close();
}
