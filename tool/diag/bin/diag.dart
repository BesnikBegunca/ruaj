import 'dart:async';

import 'package:youtube_explode_dart/youtube_explode_dart.dart';

Future<bool> works(YoutubeExplode yt, String id) async {
  for (final c in <List<YoutubeApiClient>?>[null, [YoutubeApiClient.android], [YoutubeApiClient.androidVr], [YoutubeApiClient.ios]]) {
    try {
      final m = c == null
          ? await yt.videos.streamsClient.getManifest(id)
          : await yt.videos.streamsClient.getManifest(id, ytClients: c);
      final a = m.audioOnly.where((x) => x.container.name == 'mp4').toList();
      if (a.isEmpty) continue;
      var got = 0;
      await for (final ch in yt.videos.streamsClient.get(a.first).timeout(const Duration(seconds: 20))) {
        got += ch.length;
        if (got > 256 * 1024) break;
      }
      return true;
    } catch (_) {}
  }
  return false;
}

Future<void> main() async {
  final yt = YoutubeExplode();
  for (final q in ['dua lipa houdini', 'tayna kalle', 'noizy', 'eminem lose yourself', 'dafina zeqiri']) {
    final r = await yt.search.search(q);
    print('### "$q": ${r.length} results');
    var ok = 0;
    for (final v in r.take(6)) {
      final w = await works(yt, v.id.value);
      if (w) ok++;
      print('  ${w ? "OK  " : "FAIL"} ${v.id} ${v.author} | ${v.title} | ${v.duration}');
    }
    print('  -> $ok/6 shkarkohen');
    for (final suffix in ['audio', 'lyrics', 'topic']) {
      final first = r.first;
      final alt = await yt.search.search('${first.title} $suffix');
      final cands = alt.where((v) => v.duration != null && first.duration != null && (v.duration! - first.duration!).inSeconds.abs() <= 20).take(3);
      for (final v in cands) {
        final w = await works(yt, v.id.value);
        print('  alt[$suffix] ${w ? "OK  " : "FAIL"} ${v.id} ${v.author} | ${v.title} | ${v.duration}');
        if (w) break;
      }
    }
  }
  yt.close();
}
