import 'package:flutter_test/flutter_test.dart';
import 'package:ruaj/services/youtube_service.dart';
import 'package:ruaj/theme.dart';

void main() {
  test('gjen ID-në e videos nga lidhjet e YouTube', () {
    expect(YoutubeService.videoIdFromUrl('https://m.youtube.com/watch?v=dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(YoutubeService.videoIdFromUrl('https://youtu.be/dQw4w9WgXcQ?t=10'), 'dQw4w9WgXcQ');
    expect(YoutubeService.videoIdFromUrl('https://www.youtube.com/shorts/dQw4w9WgXcQ'), 'dQw4w9WgXcQ');
    expect(YoutubeService.videoIdFromUrl('https://m.youtube.com/'), isNull);
    expect(YoutubeService.videoIdFromUrl('https://example.com/watch?v=dQw4w9WgXcQ'), isNull);
  });

  test('formaton madhësinë dhe kohëzgjatjen', () {
    expect(formatBytes(42 * 1024 * 1024), '42.0 MB');
    expect(formatDuration(const Duration(minutes: 4, seconds: 12)), '4:12');
    expect(formatDuration(const Duration(hours: 1, minutes: 2, seconds: 15)), '1:02:15');
  });
}
