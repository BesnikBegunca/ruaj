import 'package:flutter/material.dart';

import '../theme.dart';

/// Titull i madh i faqes (stil Spotify).
class PageHeader extends StatelessWidget {
  const PageHeader(this.text, {super.key, this.trailing});

  final String text;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            margin: const EdgeInsets.only(right: 12),
            decoration: const BoxDecoration(color: RuajColors.accent, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: const Text('R', style: TextStyle(color: RuajColors.onAccent, fontWeight: FontWeight.w800, fontSize: 15)),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Çip në formë pilule (stil Spotify): i zgjedhuri i gjelbër.
class PillChip extends StatelessWidget {
  const PillChip({super.key, required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? RuajColors.accent : RuajColors.surface3,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          height: 32,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: selected ? RuajColors.onAccent : RuajColors.text,
            ),
          ),
        ),
      ),
    );
  }
}

/// Kopertina e aplikacionit: katror i gjelbër i errët me rrathë koncentrikë.
class RingArt extends StatelessWidget {
  const RingArt({super.key, required this.size, this.radius = 4});

  final double size;
  final double radius;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: RuajColors.audioTile, borderRadius: BorderRadius.circular(radius)),
      alignment: Alignment.center,
      child: SizedBox(
        width: size * 180 / 326,
        height: size * 180 / 326,
        child: const CustomPaint(painter: RingsPainter()),
      ),
    );
  }
}

class RingsPainter extends CustomPainter {
  const RingsPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final u = size.width / 100;
    void ring(double r, double w, double opacity) {
      canvas.drawCircle(
        c,
        r * u,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (w * u).clamp(0.6, 100)
          ..color = RuajColors.accent.withValues(alpha: opacity),
      );
    }

    ring(46, 1, 0.35);
    ring(36, 1, 0.5);
    ring(26, 1.2, 0.7);
    canvas.drawCircle(c, 8 * u, Paint()..color = RuajColors.accent);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Butoni i madh i rrumbullakët i gjelbër "Luaj" (stil Spotify).
class BigPlayButton extends StatelessWidget {
  const BigPlayButton({super.key, required this.playing, required this.onPressed, this.size = 56});

  final bool playing;
  final VoidCallback onPressed;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: playing ? 'Pauzë' : 'Luaj',
      child: Material(
        color: RuajColors.accent,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
          child: SizedBox(
            width: size,
            height: size,
            child: Icon(
              playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
              size: size * 0.55,
              color: Colors.black,
            ),
          ),
        ),
      ),
    );
  }
}
