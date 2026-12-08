import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' show VideoUnavailableException, VideoUnplayableException;

import '../config.dart';
import '../models/download_item.dart';
import 'youtube_service.dart';

/// Menaxhon shkarkimet: i nis, ruan progresin dhe listën e skedarëve.
class DownloadManager extends ChangeNotifier {
  DownloadManager._();
  static final DownloadManager instance = DownloadManager._();

  static const _prefsKey = 'ruaj.downloads.v1';

  final List<DownloadItem> _items = [];
  final Map<String, Future<void> Function()> _cancelers = {};

  /// Formatet rezervë për çdo shkarkim: nëse njëri ngec, provohet tjetri.
  final Map<String, List<DownloadOption>> _fallbacks = {};
  late Directory _dir;
  bool _ready = false;

  List<DownloadItem> get items => List.unmodifiable(_items);
  List<DownloadItem> get active => _items.where((e) => e.isActive).toList();
  List<DownloadItem> get done => _items.where((e) => e.isDone).toList();
  List<DownloadItem> get failed =>
      _items.where((e) => e.status == DownloadStatus.failed || e.status == DownloadStatus.cancelled).toList();
  int get totalStoredBytes => done.fold(0, (s, e) => s + e.totalBytes);

  Directory get dir => _dir;

  /// Çdo skedar i ruajtur shfaqet te Muzika.
  static bool isMusic(DownloadItem e) => true;
  List<DownloadItem> get music => done;

  File fileOf(DownloadItem item) => File('${_dir.path}/${item.fileName}');
  File? thumbOf(DownloadItem item) {
    final t = item.thumbFileName;
    if (t == null) return null;
    final f = File('${_dir.path}/$t');
    return f.existsSync() ? f : null;
  }

  Future<void> init() async {
    if (_ready) return;
    final docs = await getApplicationDocumentsDirectory();
    _dir = Directory('${docs.path}/Ruaj');
    if (!_dir.existsSync()) _dir.createSync(recursive: true);

    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null) {
      try {
        final list = (jsonDecode(raw) as List).cast<Map<String, dynamic>>();
        for (final j in list) {
          final item = DownloadItem.fromJson(j);
          // Shkarkimet që u ndërprenë kur u mbyll aplikacioni.
          if (item.isActive) {
            item.status = DownloadStatus.failed;
            item.error = 'U ndërpre';
          }
          if (item.isDone && !fileOf(item).existsSync()) continue;
          _items.add(item);
        }
      } catch (_) {/* listë e dëmtuar: fillo nga e para */}
    }
    _ready = true;
    notifyListeners();
    await _importDroppedFiles(docs);
  }

  /// iPhone: skedarët që hidhen nga kompjuteri/Files te dosja "Ruaj" (Documents) shtohen vetë.
  Future<void> _importDroppedFiles(Directory docs) async {
    try {
      final dropped = docs
          .listSync()
          .whereType<File>()
          .where((f) => kAudioExtensions.contains(_ext(f.path.split('/').last)))
          .toList();
      if (dropped.isEmpty) return;
      await importFiles([for (final f in dropped) (path: f.path, name: f.path.split('/').last)]);
      for (final f in dropped) {
        try {
          f.deleteSync();
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKey, jsonEncode(_items.map((e) => e.toJson()).toList()));
  }

  static String _safeName(String s) {
    final cleaned = s.replaceAll(RegExp(r'[\\/:*?"<>|\n\r\t]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
    return cleaned.length > 60 ? cleaned.substring(0, 60).trim() : cleaned;
  }

  /// Shkarkim me një klik: shfaqet menjëherë në listë dhe nis sapo merren formatet.
  Future<void> quickDownload(String videoId, {String? titleHint}) async {
    if (_items.any((e) => e.videoId == videoId && e.isActive)) return;
    final placeholder = DownloadItem(
      id: '$videoId-prep-${DateTime.now().millisecondsSinceEpoch}',
      videoId: videoId,
      title: (titleHint == null || titleHint.isEmpty) ? 'Video' : titleHint,
      author: '',
      kind: MediaKind.audio,
      quality: '',
      container: '',
      fileName: '',
      totalBytes: 0,
    );
    _items.insert(0, placeholder);
    notifyListeners();
    try {
      final d = await YoutubeService.instance.details(videoId);
      // Video+zë 360p: formati që YouTube e lejon pa kufizime (në telefon audio-vetëm ngec).
      // Nëse ngec, provohen vetë formatet e tjera.
      final muxed = [...d.video]..sort((a, b) => a.bytes.compareTo(b.bytes));
      final opt = muxed.isNotEmpty ? muxed.first : defaultOption(d, MediaKind.audio);
      if (opt == null) throw StateError('Nuk ka formate');
      if (!_items.contains(placeholder)) return; // u anulua ndërkohë
      _items.remove(placeholder);
      start(d, opt, titleHint: placeholder.title);
    } catch (e) {
      if (!_items.contains(placeholder)) return;
      placeholder.status = DownloadStatus.failed;
      placeholder.error = _friendlyError(e);
      placeholder.detail = e.toString();
      debugPrint('Ruaj: quickDownload failed: $e');
      notifyListeners();
      _save();
    }
  }

  static String _friendlyError(Object e) {
    if (e is VideoUnavailableException || e is VideoUnplayableException) {
      return 'Kjo këngë nuk lejohet. Provo një rezultat tjetër.';
    }
    if (e is TimeoutException || e is SocketException) return 'Interneti është i ngadaltë. Provo përsëri.';
    return 'Nuk u shkarkua. Provo përsëri.';
  }

  /// Nis shkarkimin e një mundësie të zgjedhur.
  DownloadItem start(VideoDetails details, DownloadOption opt, {String? titleHint}) {
    final id = '${details.id}-${DateTime.now().millisecondsSinceEpoch}';
    final title = details.title.isNotEmpty ? details.title : (titleHint ?? details.id);
    final base = _safeName(title).isEmpty ? details.id : _safeName(title);
    final suffix = opt.kind == MediaKind.audio ? 'audio' : opt.label;
    final item = DownloadItem(
      id: id,
      videoId: details.id,
      title: title,
      author: details.author,
      kind: opt.kind,
      quality: opt.label,
      container: opt.container,
      fileName: '$base [$suffix] ${details.id}.${opt.container}',
      totalBytes: opt.bytes,
      durationSeconds: details.duration?.inSeconds,
    );
    _items.insert(0, item);
    notifyListeners();
    _save();
    _saveThumb(item, details.thumbnailUrl);
    // Rendi rezervë: video+zë (360p, gjithmonë i lejuar nga YouTube), pastaj audio të tjera.
    final muxed = [...details.video]..sort((a, b) => a.bytes.compareTo(b.bytes));
    _fallbacks[item.id] = [
      ...muxed.where((o) => !identical(o, opt)),
      ...details.audio.where((o) => !identical(o, opt)),
    ];
    _run(item, opt);
    return item;
  }

  Future<void> _run(DownloadItem item, DownloadOption opt, {bool retried = false}) async {
    final file = fileOf(item);
    IOSink? sink;
    try {
      final out = file.openWrite();
      sink = out;
      item.status = DownloadStatus.downloading;
      item.receivedBytes = 0;
      if (opt.bytes > 0) item.totalBytes = opt.bytes;
      notifyListeners();

      final completer = Completer<void>();
      var lastNotify = DateTime.now();
      var lastBytes = 0;
      var lastSpeedAt = DateTime.now();

      final sub = YoutubeService.instance.open(opt.stream).timeout(const Duration(seconds: 12)).listen(
        (chunk) {
          out.add(chunk);
          item.receivedBytes += chunk.length;
          final now = DateTime.now();
          final dt = now.difference(lastSpeedAt).inMilliseconds;
          if (dt >= 1000) {
            item.speed = (item.receivedBytes - lastBytes) * 1000 / dt;
            lastBytes = item.receivedBytes;
            lastSpeedAt = now;
          }
          if (now.difference(lastNotify).inMilliseconds > 250) {
            lastNotify = now;
            notifyListeners();
          }
        },
        onError: (Object e, StackTrace st) {
          if (!completer.isCompleted) completer.completeError(e, st);
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete();
        },
        cancelOnError: true,
      );
      _cancelers[item.id] = () async {
        await sub.cancel();
        if (!completer.isCompleted) completer.complete();
      };
      await completer.future;
      await out.flush();
      await out.close();
      sink = null;

      if (item.status == DownloadStatus.cancelled) {
        if (file.existsSync()) file.deleteSync();
      } else {
        item.status = DownloadStatus.done;
        item.receivedBytes = file.lengthSync();
      }
    } catch (e) {
      try {
        await sink?.close();
      } catch (_) {}
      if (file.existsSync()) file.deleteSync();
      if (item.status != DownloadStatus.cancelled) {
        debugPrint('Ruaj: download failed (${opt.container} ${opt.label}): $e');
        // 1) Provo formatin tjetër (p.sh. video+zë kur audio ngec).
        final alts = _fallbacks[item.id];
        if (alts != null && alts.isNotEmpty) {
          final next = alts.removeAt(0);
          _cancelers.remove(item.id);
          await _run(item, next, retried: retried);
          return;
        }
        // 2) Lidhjet mund të kenë skaduar: merr të reja dhe provo edhe një herë.
        if (!retried) {
          // Lidhjet mund të kenë skaduar: merr të reja dhe provo edhe një herë.
          try {
            _cancelers.remove(item.id);
            YoutubeService.instance.invalidate(item.videoId);
            final d = await YoutubeService.instance.details(item.videoId);
            final muxed = [...d.video]..sort((a, b) => a.bytes.compareTo(b.bytes));
            final fresh = muxed.isNotEmpty ? muxed.first : defaultOption(d, MediaKind.audio);
            if (fresh != null && item.status != DownloadStatus.cancelled) {
              _fallbacks[item.id] = [...d.audio];
              await _run(item, fresh, retried: true);
              return;
            }
          } catch (_) {}
        }
        item.status = DownloadStatus.failed;
        item.error = _friendlyError(e);
        item.detail = e.toString();
      }
    } finally {
      _cancelers.remove(item.id);
      if (item.status != DownloadStatus.downloading) _fallbacks.remove(item.id);
      item.speed = 0;
      notifyListeners();
      _save();
    }
  }

  Future<void> _saveThumb(DownloadItem item, String url) async {
    try {
      final client = HttpClient();
      final req = await client.getUrl(Uri.parse(url));
      final res = await req.close();
      if (res.statusCode != 200) return;
      final name = '${item.id}.jpg';
      final f = File('${_dir.path}/$name');
      await res.pipe(f.openWrite());
      client.close();
      item.thumbFileName = name;
      notifyListeners();
      _save();
    } catch (_) {/* fotoja nuk është e domosdoshme */}
  }

  /// Anulon shkarkimin në progres.
  Future<void> cancel(DownloadItem item) async {
    item.status = DownloadStatus.cancelled;
    final cancelFn = _cancelers.remove(item.id);
    // _run() mbyll skedarin dhe e fshin pasi të ndalet.
    if (cancelFn != null) await cancelFn();
    _items.remove(item);
    notifyListeners();
    _save();
  }

  /// Provon përsëri një shkarkim që dështoi.
  Future<void> retry(DownloadItem item) async {
    _items.remove(item);
    notifyListeners();
    if (item.sourceUrl != null) {
      await downloadFromUrl(Uri.parse(item.sourceUrl!));
      return;
    }
    if (item.fileName.isEmpty) {
      await quickDownload(item.videoId, titleHint: item.title);
      return;
    }
    try {
      final details = await YoutubeService.instance.details(item.videoId);
      final all = [...details.video, ...details.audio];
      DownloadOption? opt;
      for (final o in all) {
        if (o.kind == item.kind && o.label == item.quality && o.container == item.container) opt = o;
      }
      opt ??= defaultOption(details, item.kind) ?? defaultOption(details, MediaKind.video);
      if (opt != null) start(details, opt);
    } catch (_) {
      item.status = DownloadStatus.failed;
      item.error = 'Nuk u lexua videoja. Provo përsëri.';
      _items.insert(0, item);
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // Versioni për dyqane: import nga Files dhe shkarkim nga lidhje direkte.
  // ---------------------------------------------------------------------------

  static String _ext(String name) {
    final i = name.lastIndexOf('.');
    return i < 0 ? '' : name.substring(i + 1).toLowerCase();
  }

  static String _titleFromName(String name) {
    final i = name.lastIndexOf('.');
    final base = i > 0 ? name.substring(0, i) : name;
    return base.replaceAll(RegExp(r'[_]+'), ' ').trim();
  }

  String _uniqueName(String base, String ext) {
    var name = '$base.$ext';
    var n = 2;
    while (File('${_dir.path}/$name').existsSync()) {
      name = '$base ($n).$ext';
      n++;
    }
    return name;
  }

  /// Kopjon skedarët e zgjedhur (nga Files/iCloud/Drive) te Muzika.
  Future<int> importFiles(List<({String path, String name})> files) async {
    var added = 0;
    for (final f in files) {
      final ext = _ext(f.name);
      if (!kAudioExtensions.contains(ext)) continue;
      try {
        final title = _titleFromName(f.name);
        final fileName = _uniqueName(_safeName(title).isEmpty ? 'kenge' : _safeName(title), ext);
        final dest = File('${_dir.path}/$fileName');
        await File(f.path).copy(dest.path);
        _items.insert(
          0,
          DownloadItem(
            id: 'local-${DateTime.now().microsecondsSinceEpoch}-$added',
            videoId: '',
            title: title,
            author: '',
            kind: MediaKind.audio,
            quality: '',
            container: ext,
            fileName: fileName,
            totalBytes: dest.lengthSync(),
            receivedBytes: dest.lengthSync(),
            status: DownloadStatus.done,
          ),
        );
        added++;
      } catch (e) {
        debugPrint('Ruaj: import failed for ${f.name}: $e');
      }
    }
    if (added > 0) {
      notifyListeners();
      await _save();
    }
    return added;
  }

  /// Shkarkon një skedar audio nga një lidhje direkte (p.sh. https://.../kenga.mp3).
  Future<void> downloadFromUrl(Uri uri) async {
    final rawName = uri.pathSegments.isNotEmpty ? Uri.decodeComponent(uri.pathSegments.last) : 'kenge.mp3';
    var ext = _ext(rawName);
    if (!kAudioExtensions.contains(ext)) ext = 'mp3';
    final title = _titleFromName(rawName).isEmpty ? uri.host : _titleFromName(rawName);
    final item = DownloadItem(
      id: 'url-${DateTime.now().microsecondsSinceEpoch}',
      videoId: '',
      title: title,
      author: uri.host,
      kind: MediaKind.audio,
      quality: '',
      container: ext,
      fileName: _uniqueName(_safeName(title).isEmpty ? 'kenge' : _safeName(title), ext),
      totalBytes: 0,
      sourceUrl: uri.toString(),
    );
    _items.insert(0, item);
    notifyListeners();
    _save();

    final file = fileOf(item);
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 15);
    IOSink? sink;
    try {
      final req = await client.getUrl(uri);
      final res = await req.close().timeout(const Duration(seconds: 20));
      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw HttpException('HTTP ${res.statusCode}', uri: uri);
      }
      final type = res.headers.contentType?.primaryType ?? '';
      if (type == 'text') throw const FormatException('Lidhja nuk është skedar audio');
      if (res.contentLength > 0) item.totalBytes = res.contentLength;
      item.status = DownloadStatus.downloading;
      notifyListeners();

      final out = file.openWrite();
      sink = out;
      final completer = Completer<void>();
      var lastNotify = DateTime.now();
      var lastBytes = 0;
      var lastSpeedAt = DateTime.now();
      final sub = res.timeout(const Duration(seconds: 20)).listen(
        (chunk) {
          out.add(chunk);
          item.receivedBytes += chunk.length;
          final now = DateTime.now();
          final dt = now.difference(lastSpeedAt).inMilliseconds;
          if (dt >= 1000) {
            item.speed = (item.receivedBytes - lastBytes) * 1000 / dt;
            lastBytes = item.receivedBytes;
            lastSpeedAt = now;
          }
          if (now.difference(lastNotify).inMilliseconds > 250) {
            lastNotify = now;
            notifyListeners();
          }
        },
        onError: (Object e, StackTrace st) {
          if (!completer.isCompleted) completer.completeError(e, st);
        },
        onDone: () {
          if (!completer.isCompleted) completer.complete();
        },
        cancelOnError: true,
      );
      _cancelers[item.id] = () async {
        await sub.cancel();
        if (!completer.isCompleted) completer.complete();
      };
      await completer.future;
      await out.flush();
      await out.close();
      sink = null;
      if (item.status == DownloadStatus.cancelled) {
        if (file.existsSync()) file.deleteSync();
      } else {
        item.status = DownloadStatus.done;
        item.receivedBytes = file.lengthSync();
        if (item.totalBytes == 0) item.totalBytes = item.receivedBytes;
      }
    } catch (e) {
      try {
        await sink?.close();
      } catch (_) {}
      if (file.existsSync()) file.deleteSync();
      if (item.status != DownloadStatus.cancelled) {
        item.status = DownloadStatus.failed;
        item.error = e is FormatException ? 'Lidhja nuk është skedar audio.' : _friendlyError(e);
        item.detail = e.toString();
      }
    } finally {
      client.close();
      _cancelers.remove(item.id);
      item.speed = 0;
      notifyListeners();
      _save();
    }
  }

  /// Fshin skedarin nga telefoni.
  Future<void> delete(DownloadItem item) async {
    final f = fileOf(item);
    if (f.existsSync()) f.deleteSync();
    final t = thumbOf(item);
    if (t != null) t.deleteSync();
    _items.remove(item);
    notifyListeners();
    _save();
  }

  void removeFromList(DownloadItem item) {
    _items.remove(item);
    notifyListeners();
    _save();
  }
}
