import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'screens/browser_screen.dart';
import 'screens/downloads_screen.dart';
import 'screens/files_screen.dart';
import 'screens/music_screen.dart';
import 'services/download_manager.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.light.copyWith(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: RuajColors.navBarAndroid,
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

  static const _labels = ['Shfletuesi', 'Shkarkimet', 'Muzika', 'Skedarët'];

  @override
  Widget build(BuildContext context) {
    final ios = isCupertino(context);
    final body = IndexedStack(
      index: index,
      children: const [
        BrowserScreen(),
        DownloadsScreen(),
        MusicScreen(),
        FilesScreen(),
      ],
    );

    return Scaffold(
      body: body,
      bottomNavigationBar: ListenableBuilder(
        listenable: DownloadManager.instance,
        builder: (context, _) {
          final activeCount = DownloadManager.instance.active.length;
          Widget dlIcon(IconData icon) => Badge(
                isLabelVisible: activeCount > 0,
                label: Text('$activeCount'),
                backgroundColor: RuajColors.accent,
                textColor: RuajColors.onAccent,
                child: Icon(icon),
              );

          if (ios) {
            return CupertinoTabBar(
              currentIndex: index,
              onTap: goTo,
              backgroundColor: RuajColors.navBar,
              activeColor: RuajColors.accent,
              inactiveColor: RuajColors.muted,
              border: const Border(top: BorderSide(color: RuajColors.divider)),
              items: [
                BottomNavigationBarItem(icon: const Icon(CupertinoIcons.globe), label: _labels[0]),
                BottomNavigationBarItem(icon: dlIcon(CupertinoIcons.arrow_down_to_line), label: _labels[1]),
                BottomNavigationBarItem(icon: const Icon(CupertinoIcons.music_note_2), label: _labels[2]),
                BottomNavigationBarItem(icon: const Icon(CupertinoIcons.folder), label: _labels[3]),
              ],
            );
          }
          return NavigationBar(
            selectedIndex: index,
            onDestinationSelected: goTo,
            destinations: [
              NavigationDestination(icon: const Icon(Icons.public), label: _labels[0]),
              NavigationDestination(icon: dlIcon(Icons.download_outlined), selectedIcon: dlIcon(Icons.download), label: _labels[1]),
              NavigationDestination(icon: const Icon(Icons.music_note_outlined), selectedIcon: const Icon(Icons.music_note), label: _labels[2]),
              NavigationDestination(icon: const Icon(Icons.folder_outlined), selectedIcon: const Icon(Icons.folder), label: _labels[3]),
            ],
          );
        },
      ),
    );
  }
}
