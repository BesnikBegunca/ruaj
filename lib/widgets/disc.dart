import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../theme.dart';

/// Disk si CD me logon e aplikacionit në mes; sillet kur luan muzika.
class SpinningDisc extends StatefulWidget {
  const SpinningDisc({super.key, required this.size, required this.spinning, this.selected = false});

  final double size;
  final bool spinning;
  final bool selected;

  @override
  State<SpinningDisc> createState() => _SpinningDiscState();
}

class _SpinningDiscState extends State<SpinningDisc> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl =
      AnimationController(vsync: this, duration: const Duration(seconds: 5));

  @override
  void initState() {
    super.initState();
    if (widget.spinning) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(SpinningDisc old) {
    super.didUpdateWidget(old);
    if (widget.spinning && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.spinning && _ctrl.isAnimating) {
      _ctrl.stop(); // ndalet aty ku është, si një CD
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: widget.selected ? RuajColors.accent : Colors.white24, width: s > 120 ? 3 : 2),
        boxShadow: [
          BoxShadow(
            color: (widget.spinning ? RuajColors.accent : Colors.black).withValues(alpha: widget.spinning ? 0.35 : 0.5),
            blurRadius: (widget.spinning ? 16 : 10) * (s > 120 ? 2.5 : 1),
          ),
        ],
      ),
      child: RotationTransition(
        turns: _ctrl,
        child: ClipOval(
          child: CustomPaint(
            painter: _DiscPainter(),
            child: Center(
              child: Container(
                width: s * 0.5,
                height: s * 0.5,
                decoration: const BoxDecoration(color: RuajColors.bg, shape: BoxShape.circle),
                padding: EdgeInsets.all(s * 0.035),
                child: Image.asset('assets/images/logo.png', fit: BoxFit.contain),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DiscPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final r = size.width / 2;
    final rect = Rect.fromCircle(center: c, radius: r);
    // Trupi i diskut
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = const RadialGradient(colors: [Color(0xFF2B2B2B), Color(0xFF0B0B0B)]).createShader(rect),
    );
    // Vijat (brazdat) e CD-së
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.6
      ..color = Colors.white.withValues(alpha: 0.07);
    for (var f = 0.56; f < 0.97; f += 0.07) {
      canvas.drawCircle(c, r * f, groove);
    }
    // Shkëlqimi që e bën rrotullimin të dukshëm
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = SweepGradient(
          colors: [
            Colors.transparent,
            RuajColors.accent.withValues(alpha: 0.28),
            Colors.transparent,
            Colors.transparent,
            Colors.white.withValues(alpha: 0.16),
            Colors.transparent,
          ],
          stops: const [0.0, 0.08, 0.18, 0.5, 0.58, 0.68],
          transform: const GradientRotation(-math.pi / 3),
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
