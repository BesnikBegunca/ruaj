import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'screens/downloads_screen.dart';
import 'screens/files_screen.dart';
import 'screens/music_screen.dart';
import 'screens/search_screen.dart';
import 'services/download_manager.dart';
import 'theme.dart';
import 'widgets/mini_player.dart';

Future<void> main() async {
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

class RuajApp extends StatelessWidget {
  const RuajApp({super.key});

  @override
  Widget build(BuildContext context) {
    final platform = Theme.of(context).platform;
    return MaterialApp(
      title: 'Ruaj',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(platform),
      home: const AppShell(),
    );
  }
}

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  static AppShellState of(BuildContext context) => context.findAncestorStateOfType<AppShellState>()!;

  @override
  State<AppShell> createState() => AppShellState();
}

class AppShellState extends State<AppShell> {
  int index = 0;

  void goTo(int i) => setState(() => index = i);

  static const _tabs = [
    (label: 'Kërko', icon: Icons.search_rounded, active: Icons.manage_search_rounded),
    (label: 'Shkarkimet', icon: Icons.download_for_offline_outlined, active: Icons.download_for_offline),
    (label: 'Muzika', icon: Icons.library_music_outlined, active: Icons.library_music),
    (label: 'Skedarët', icon: Icons.folder_outlined, active: Icons.folder),
  ];

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final body = IndexedStack(
      index: index,
      children: const [
        SearchScreen(),
        DownloadsScreen(),
        MusicScreen(),
        FilesScreen(),
      ],
    );

    // Stil Spotify: luajtësi i vogël + menu e zezë me gradient, pa "pill".
    return Scaffold(
      body: body,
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
            ListenableBuilder(
              listenable: DownloadManager.instance,
              builder: (context, _) {
                final activeCount = DownloadManager.instance.active.length;
                return Padding(
                  padding: EdgeInsets.only(bottom: bottomInset),
                  child: SizedBox(
                    height: 60,
                    child: Row(
                      children: [
                        for (var i = 0; i < _tabs.length; i++)
                          Expanded(
                            child: InkWell(
                              onTap: () => goTo(i),
                              child: Semantics(
                                selected: index == i,
                                button: true,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Badge(
                                      isLabelVisible: i == 1 && activeCount > 0,
                                      label: Text('$activeCount'),
                                      backgroundColor: RuajColors.accent,
                                      textColor: RuajColors.onAccent,
                                      child: Icon(
                                        index == i ? _tabs[i].active : _tabs[i].icon,
                                        size: 26,
                                        color: index == i ? RuajColors.text : RuajColors.muted,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _tabs[i].label,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: index == i ? FontWeight.w700 : FontWeight.w500,
                                        color: index == i ? RuajColors.text : RuajColors.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
