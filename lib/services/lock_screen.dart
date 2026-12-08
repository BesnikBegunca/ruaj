import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';
import '../screens/player_screen.dart';
import 'audio_controller.dart';

/// Android: luajtësi i Ruaj shfaqet në ekranin e kyçur sa herë që muzika luan,
/// edhe kur ke dalë nga aplikacioni.
class LockScreen {
  static const _ch = MethodChannel('ruaj/lockscreen');
  static GlobalKey<NavigatorState>? _nav;
  static bool _askedThisRun = false;

  static void init(GlobalKey<NavigatorState> nav) {
    if (!Platform.isAndroid) return;
    _nav = nav;
    _ch.setMethodCallHandler((call) async {
      if (call.method == 'openPlayer') {
        await _ch.invokeMethod<bool>('consumeOpenPlayer');
        _openPlayer();
      }
      return null;
    });
    _ch.invokeMethod<bool>('consumeOpenPlayer').then((v) {
      if (v == true) _openPlayer();
    }, onError: (Object _) {});
    AudioController.instance.player.playingStream.listen((playing) {
      _ch.invokeMethod<void>('setPlaying', playing).catchError((Object _) {});
      if (playing) _askPermissionsOnce();
    });
  }

  static void showWhenLocked(bool on) {
    if (!Platform.isAndroid) return;
    _ch.invokeMethod<void>('showWhenLocked', on).catchError((Object _) {});
  }

  static void _openPlayer() {
    final c = AudioController.instance;
    if (c.current == null || AudioPlayerScreen.openCount > 0) return;
    _nav?.currentState?.push(MaterialPageRoute<void>(
      fullscreenDialog: true,
      builder: (_) => AudioPlayerScreen(queue: c.queue, startIndex: c.player.currentIndex ?? 0),
    ));
  }

  static Future<void> _askPermissionsOnce() async {
    if (_askedThisRun) return;
    _askedThisRun = true;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool('ruaj.lockAsked') ?? false) return;
    await prefs.setBool('ruaj.lockAsked', true);
    try {
      await _ch.invokeMethod<void>('requestNotifications');
      // Versioni për dyqane nuk e kërkon lejen "Shfaq mbi aplikacionet e tjera".
      if (!kYoutube) return;
      final can = await _ch.invokeMethod<bool>('canDrawOverlays') ?? true;
      if (can) return;
    } catch (_) {
      return;
    }
    final ctx = _nav?.currentState?.overlay?.context;
    if (ctx == null || !ctx.mounted) return;
    final ok = await showDialog<bool>(
      context: ctx,
      builder: (c) => AlertDialog(
        title: const Text('Luajtësi në ekranin e kyçur'),
        content: const Text(
          'Që luajtësi i Ruaj të shfaqet në ekranin e kyçur sa herë luan muzika, '
          'lejo "Shfaq mbi aplikacionet e tjera" për Ruaj.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Më vonë')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Lejo')),
        ],
      ),
    );
    if (ok == true) {
      await _ch.invokeMethod<void>('openOverlaySettings').catchError((Object _) {});
    }
  }
}
