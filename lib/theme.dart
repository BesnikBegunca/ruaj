import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

/// Ngjyrat e dizajnit "Ruaj" (tema e errët me të gjelbër).
class RuajColors {
  static const bg = Color(0xFF0F1115);
  static const surface = Color(0xFF191C22);
  static const surface2 = Color(0xFF232730);
  static const surface3 = Color(0xFF2A2F39);
  static const navBar = Color(0xFF15171C);
  static const navBarAndroid = Color(0xFF171A20);
  static const divider = Color(0xFF262A33);
  static const text = Color(0xFFF2F4F7);
  static const muted = Color(0xFF9AA3B2);
  static const mutedLight = Color(0xFFC3CAD6);
  static const track = Color(0xFF2C313B);
  static const accent = Color(0xFF3BE08A);
  static const onAccent = Color(0xFF06210F);
  static const accentContainer = Color(0xFF1F4A33);
  static const onAccentContainer = Color(0xFFB8F5D3);
  static const accentSoft = Color(0xFF173A28);
  static const audioTile = Color(0xFF1F3A2D);
  static const danger = Color(0xFFFF6B6B);
}

bool isCupertino(BuildContext context) {
  final p = Theme.of(context).platform;
  return p == TargetPlatform.iOS || p == TargetPlatform.macOS;
}

ThemeData buildTheme(TargetPlatform platform) {
  final ios = platform == TargetPlatform.iOS || platform == TargetPlatform.macOS;
  final scheme = const ColorScheme.dark(
    primary: RuajColors.accent,
    onPrimary: RuajColors.onAccent,
    primaryContainer: RuajColors.accentContainer,
    onPrimaryContainer: RuajColors.onAccentContainer,
    secondaryContainer: RuajColors.accentContainer,
    onSecondaryContainer: RuajColors.onAccentContainer,
    surface: RuajColors.bg,
    onSurface: RuajColors.text,
    surfaceContainerLowest: RuajColors.bg,
    surfaceContainerLow: RuajColors.surface,
    surfaceContainer: RuajColors.surface,
    surfaceContainerHigh: RuajColors.surface2,
    surfaceContainerHighest: RuajColors.surface3,
    onSurfaceVariant: RuajColors.muted,
    outline: Color(0xFF5A6170),
    error: RuajColors.danger,
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    platform: platform,
    scaffoldBackgroundColor: RuajColors.bg,
    fontFamily: ios ? null : 'Roboto',
    appBarTheme: const AppBarTheme(
      backgroundColor: RuajColors.bg,
      surfaceTintColor: Colors.transparent,
      foregroundColor: RuajColors.text,
      elevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: RuajColors.navBarAndroid,
      indicatorColor: RuajColors.accentContainer,
      surfaceTintColor: Colors.transparent,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? RuajColors.onAccentContainer : RuajColors.mutedLight,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
            color: s.contains(WidgetState.selected) ? RuajColors.text : RuajColors.mutedLight,
          )),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: ios ? RuajColors.surface : const Color(0xFF1B1F25),
      surfaceTintColor: Colors.transparent,
      showDragHandle: false,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(ios ? 16 : 28)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Color(0xFFE4E7EC),
      contentTextStyle: TextStyle(color: Color(0xFF1A1D23), fontSize: 14),
      actionTextColor: Color(0xFF0B6B3A),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: RuajColors.accent,
      inactiveTrackColor: RuajColors.track,
      thumbColor: RuajColors.accent,
      trackHeight: 4,
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: RuajColors.accent,
      linearTrackColor: RuajColors.track,
    ),
    cupertinoOverrideTheme: const CupertinoThemeData(
      brightness: Brightness.dark,
      primaryColor: RuajColors.accent,
    ),
  );
}

String formatBytes(int bytes) {
  if (bytes <= 0) return '0 MB';
  final mb = bytes / (1024 * 1024);
  if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(1)} GB';
  if (mb >= 100) return '${mb.toStringAsFixed(0)} MB';
  return '${mb.toStringAsFixed(1)} MB';
}

String formatDuration(Duration? d) {
  if (d == null) return '';
  final h = d.inHours;
  final m = d.inMinutes.remainder(60);
  final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
  return h > 0 ? '$h:${m.toString().padLeft(2, '0')}:$s' : '$m:$s';
}
