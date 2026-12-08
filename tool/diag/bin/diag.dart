import 'dart:async';

import 'package:diag/models/download_item.dart';
import 'package:diag/services/youtube_service.dart';

Future<void> main() async {
  final svc = YoutubeService.instance;
  for (final q in ['dua lipa houdini', 'tayna', 'noizy', 'eminem lose yourself', 'dafina zeqiri']) {
    final page = await svc.search(q).timeout(const Duration(seconds: 20));
    print('### "$q": ${page.items.length} rezultate');
    var ok = 0;
    for (final r in page.items.take(4)) {
      final sw = Stopwatch()..start();
      try {
        final d = await svc.fetch(r.id).timeout(const Duration(seconds: 90));
        final opt = defaultOption(d, MediaKind.audio) ?? defaultOption(d, MediaKind.video);
        if (opt == null) throw StateError('pa formate');
        var got = 0;
        await for (final ch in svc.open(opt.stream).timeout(const Duration(seconds: 30))) {
          got += ch.length;
          if (got > 256 * 1024) break;
        }
        ok++;
        print('  OK   ${sw.elapsedMilliseconds} ms  ${opt.container} ${opt.label} ${opt.bytes ~/ 1024} KB | ${r.author} | ${r.title}');
      } catch (e) {
        print('  FAIL ${sw.elapsedMilliseconds} ms  ${e.toString().split('\n').first} | ${r.author} | ${r.title}');
      }
    }
    print('  -> $ok/4');
  }
}
