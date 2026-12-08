import '../models/download_item.dart';

// Tipet e përbashkëta për burimet online të muzikës.
// Versioni për dyqane nuk regjistron asnjë burim (DownloadManager.source == null),
// kështu kodi i burimit nuk përfshihet fare në aplikacion.

/// Një mundësi shkarkimi që i shfaqet përdoruesit në panelin "Shkarko".
class DownloadOption {
  DownloadOption({
    required this.kind,
    required this.label,
    required this.container,
    required this.bytes,
    required this.open,
    required this.sortKey,
  });

  final MediaKind kind;
  final String label; // "720p" / "128 kbps"
  final String container; // mp4 / m4a / webm
  final int bytes;
  /// Hap transmetimin e skedarit (burimi e jep).
  final Stream<List<int>> Function() open;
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

/// Një burim online (vetëm në versionin personal).
abstract class OnlineSource {
  Future<VideoDetails> details(String id);
  VideoDetails? cached(String id);
  void invalidate(String id);

  /// Mesazh i qartë për gabimet e njohura të burimit, ose null.
  String? friendlyError(Object e);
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
