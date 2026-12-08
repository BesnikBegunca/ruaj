import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'screens/files_screen.dart';
import 'screens/library_search_screen.dart';
import 'screens/music_screen.dart';
import 'services/audio_controller.dart';
import 'services/download_manager.dart';
import 'services/lock_screen.dart';
import 'theme.dart';
import 'widgets/disc.dart';
import 'widgets/mini_player.dart';

/// Hyrja e versionit për App Store / Google Play.
Future<void> main() => runRuaj();

Future<void> runRuaj() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.black,
  ));
  // Muzika në sfond (njoftim + ekrani i kyçur), që të mos ndalet kur fiket ekrani.
  await JustAudioBackground.init(
    androidNotificationChannelId: 'com.besnikbegunca.ruaj.audio',
    androidNotificationChannelName: 'Muzika',
    androidNotificationOngoing: true,
  );
  await DownloadManager.instance.init();
  runApp(const RuajApp());
}

final navigatorKey = GlobalKey<NavigatorState>();

class RuajApp extends StatelessWidget {
  const RuajApp({super.key});

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    return MaterialApp(
      title: 'Ruaj',
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(platform),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  static AppShellState of(BuildContext context) => context.findAncestorStateOfType<AppShellState>()!;

  /// Ekrani "Kërko" i versionit personal (vendoset nga main_youtube.dart).
  static Widget Function()? searchScreen;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  /// 0 = Kërko, 1 = Muzika (disku në mes), 2 = Skedarët. Hapet te Muzika.
  int index = 1;

  void goTo(int i) => setState(() => index = i);

  @override
  void initState() {
    super.initState();
    LockScreen.init(navigatorKey);
  }

  Widget _tab(int i, String label, IconData icon, IconData activeIcon) {
    final on = index == i;
    return Expanded(
      child: InkWell(
        onTap: () => goTo(i),
        child: Semantics(
          selected: on,
          button: true,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(on ? activeIcon : icon, size: 27, color: on ? RuajColors.text : RuajColors.muted),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: on ? FontWeight.w700 : FontWeight.w500,
                  color: on ? RuajColors.text : RuajColors.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final player = AudioController.instance.player;

    return Scaffold(
      body: IndexedStack(
        index: index,
        children: [
          // Versioni për dyqane: "Kërko" në muzikën tënde + import/lidhje.
          AppShell.searchScreen?.call() ?? const LibrarySearchScreen(),
          const MusicScreen(),
          const FilesScreen(),
        ],
      ),
      // Stil Spotify: luajtësi i vogël + menu e zezë; në mes disku (CD) me logon që sillet kur luan muzika.
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xE6121212), Colors.black],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const MiniPlayer(),
            Padding(
              padding: EdgeInsets.only(bottom: bottomInset),
              child: SizedBox(
                height: 64,
                child: Row(
                  children: [
                    _tab(0, 'Kërko', Icons.search_rounded, Icons.manage_search_rounded),
                    SizedBox(
                      width: 104,
                      child: Center(
                        child: Transform.translate(
                          offset: const Offset(0, -12),
                          child: Semantics(
                            label: 'Muzika',
                            button: true,
                            selected: index == 1,
                            child: GestureDetector(
                              onTap: () => goTo(1),
                              child: ListenableBuilder(
                                listenable: DownloadManager.instance,
                                builder: (context, _) {
                                  final activeCount = DownloadManager.instance.active.length;
                                  return Badge(
                                    isLabelVisible: activeCount > 0,
                                    label: Text('$activeCount'),
                                    backgroundColor: RuajColors.accent,
                                    textColor: RuajColors.onAccent,
                                    offset: const Offset(-2, 2),
                                    child: StreamBuilder<bool>(
                                      stream: player.playingStream,
                                      builder: (context, snap) => SpinningDisc(
                                        size: 62,
                                        spinning: snap.data ?? false,
                                        selected: index == 1,
                                      ),
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    _tab(2, 'Skedarët', Icons.folder_outlined, Icons.folder),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
