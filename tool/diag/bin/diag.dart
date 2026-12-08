import 'package:youtube_explode_dart/youtube_explode_dart.dart';

Future<void> main() async {
  final yt = YoutubeExplode();
  try {
    final r = await yt.search.search('eminem lose yourself');
    print('search v3: ${r.length} results ${r.runtimeType}');
    for (final v in r.take(3)) {
      print('  ${v.id} ${v.title}');
    }
  } catch (e, st) {
    print('search v3 FAIL: $e\n$st');
  }
  for (final id in ['xFYQQPAOz7Y', 'tR1ECf4sEpw', 'dQw4w9WgXcQ']) {
    try {
      final m = await yt.videos.streamsClient.getManifest(id).timeout(const Duration(seconds: 20));
      print('manifest $id OK audio=${m.audioOnly.length}');
    } catch (e) {
      print('manifest $id FAIL ${e.toString().split('\n').first}');
    }
  }
  yt.close();
}
