enum MediaKind { video, audio }

enum DownloadStatus { queued, downloading, done, failed, cancelled }

/// Një skedar i shkarkuar (ose në shkarkim).
/// Ruhet vetëm emri i skedarit (jo rruga e plotë), sepse në iOS
/// rruga e dosjes së aplikacionit ndryshon pas çdo përditësimi.
class DownloadItem {
  DownloadItem({
    required this.id,
    required this.videoId,
    required this.title,
    required this.author,
    required this.kind,
    required this.quality,
    required this.container,
    required this.fileName,
    required this.totalBytes,
    this.durationSeconds,
    this.thumbFileName,
    this.receivedBytes = 0,
    this.status = DownloadStatus.queued,
    this.error,
    this.sourceUrl,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  final String id;
  final String videoId;

  /// Lidhja direkte e skedarit (versioni për dyqane); null për skedarët e importuar.
  final String? sourceUrl;
  final String title;
  final String author;
  final MediaKind kind;
  final String quality; // p.sh. "720p" ose "128 kbps"
  final String container; // mp4, m4a, webm
  final String fileName;
  int totalBytes;
  final int? durationSeconds;
  String? thumbFileName;
  int receivedBytes;
  DownloadStatus status;
  String? error;
  final DateTime createdAt;

  /// Shpejtësia aktuale (bajt/sekondë); nuk ruhet.
  double speed = 0;

  /// Arsyeja teknike e dështimit (për diagnostikim); nuk ruhet.
  String? detail;

  double get progress => totalBytes > 0 ? (receivedBytes / totalBytes).clamp(0.0, 1.0) : 0;
  bool get isActive => status == DownloadStatus.queued || status == DownloadStatus.downloading;
  bool get isDone => status == DownloadStatus.done;
  Duration? get duration => durationSeconds == null ? null : Duration(seconds: durationSeconds!);

  Map<String, dynamic> toJson() => {
        'id': id,
        'videoId': videoId,
        'title': title,
        'author': author,
        'kind': kind.name,
        'quality': quality,
        'container': container,
        'fileName': fileName,
        'totalBytes': totalBytes,
        'durationSeconds': durationSeconds,
        'thumbFileName': thumbFileName,
        'receivedBytes': receivedBytes,
        'status': status.name,
        'error': error,
        'sourceUrl': sourceUrl,
        'createdAt': createdAt.toIso8601String(),
      };

  factory DownloadItem.fromJson(Map<String, dynamic> j) => DownloadItem(
        id: j['id'] as String,
        videoId: j['videoId'] as String? ?? '',
        title: j['title'] as String? ?? '',
        author: j['author'] as String? ?? '',
        kind: MediaKind.values.byName(j['kind'] as String? ?? 'video'),
        quality: j['quality'] as String? ?? '',
        container: j['container'] as String? ?? '',
        fileName: j['fileName'] as String,
        totalBytes: (j['totalBytes'] as num?)?.toInt() ?? 0,
        durationSeconds: (j['durationSeconds'] as num?)?.toInt(),
        thumbFileName: j['thumbFileName'] as String?,
        receivedBytes: (j['receivedBytes'] as num?)?.toInt() ?? 0,
        status: DownloadStatus.values.byName(j['status'] as String? ?? 'failed'),
        error: j['error'] as String?,
        sourceUrl: j['sourceUrl'] as String?,
        createdAt: DateTime.tryParse(j['createdAt'] as String? ?? ''),
      );
}
