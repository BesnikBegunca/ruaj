import 'config.dart';
import 'main.dart';
import 'screens/search_screen.dart';
import 'services/download_manager.dart';
import 'services/youtube_service.dart';

/// Hyrja e versionit PERSONAL me YouTube (nuk publikohet në dyqane):
///   flutter build apk --release -t lib/main_youtube.dart
Future<void> main() {
  kYoutube = true;
  DownloadManager.source = YoutubeService.instance;
  AppShell.searchScreen = () => const SearchScreen();
  return runRuaj();
}
