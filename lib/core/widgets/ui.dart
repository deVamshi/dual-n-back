import 'dart:math';

import 'package:material_ui/material_ui.dart';

/// A rounded progress ring with any content in the middle.
class ProgressRing extends StatelessWidget {
  const ProgressRing({
    super.key,
    required this.value,
    required this.size,
    required this.color,
    required this.animate,
    this.stroke = 10,
    this.child,
  });

  final double value;
  final double size;
  final double stroke;
  final Color color;
  final bool animate;
  final Widget? child;

  @override
  Widget build(BuildContext context) => SizedBox.square(
        dimension: size,
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
          duration: animate ? const Duration(milliseconds: 900) : Duration.zero,
          curve: Curves.easeOutCubic,
          builder: (context, v, _) => Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: CircularProgressIndicator(
                  value: v,
                  strokeWidth: stroke,
                  strokeCap: StrokeCap.round,
                  color: color,
                  backgroundColor:
                      Theme.of(context).colorScheme.surfaceContainerHighest,
                ),
              ),
              if (child != null) child!,
            ],
          ),
        ),
      );
}

/// A rounded horizontal bar that fills up.
class ProgressBar extends StatelessWidget {
  const ProgressBar({
    super.key,
    required this.value,
    required this.color,
    required this.animate,
    this.from = 0,
    this.height = 10,
  });

  final double value;
  final double from;
  final double height;
  final Color color;
  final bool animate;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
        tween: Tween(begin: from, end: value.clamp(0.0, 1.0)),
        duration: animate ? const Duration(milliseconds: 900) : Duration.zero,
        curve: Curves.easeOutCubic,
        builder: (context, v, _) => ClipRRect(
          borderRadius: BorderRadius.circular(height),
          child: LinearProgressIndicator(
            value: v,
            minHeight: height,
            color: color,
            backgroundColor:
                Theme.of(context).colorScheme.surfaceContainerHighest,
          ),
        ),
      );
}

/// A one-off confetti burst drawn over the screen. It never blocks touches.
class Confetti extends StatefulWidget {
  const Confetti({super.key});

  @override
  State<Confetti> createState() => _ConfettiState();
}

class _ConfettiState extends State<Confetti>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2800),
  )..forward();

  late final List<_Piece> _pieces = () {
    final r = Random();
    const colors = [
      Color(0xFF7C5CFF),
      Color(0xFF4EA8FF),
      Color(0xFF3DDC97),
      Color(0xFFFFC94D),
      Color(0xFFFF6B9D),
    ];
    return List.generate(
      90,
      (_) => _Piece(
        r.nextDouble(),
        r.nextDouble() * 0.35,
        0.7 + r.nextDouble() * 0.7,
        r.nextDouble() * pi * 2,
        colors[r.nextInt(colors.length)],
      ),
    );
  }();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(_controller, _pieces),
        ),
      );
}

class _Piece {
  const _Piece(this.x, this.delay, this.speed, this.phase, this.color);

  final double x;
  final double delay;
  final double speed;
  final double phase;
  final Color color;
}

class _ConfettiPainter extends CustomPainter {
  _ConfettiPainter(this.progress, this.pieces) : super(repaint: progress);

  final Animation<double> progress;
  final List<_Piece> pieces;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress.isCompleted) return;
    for (final p in pieces) {
      final t = (progress.value - p.delay) * p.speed * 1.8;
      if (t <= 0 || t >= 1.2) continue;
      final opacity = (1 - progress.value) * 3;
      canvas.save();
      canvas.translate(
        p.x * size.width + sin(p.phase + t * 8) * 18,
        t * size.height - 12,
      );
      canvas.rotate(p.phase + t * 10);
      canvas.drawRect(
        const Rect.fromLTWH(-4, -6, 8, 12),
        Paint()..color = p.color.withValues(alpha: opacity.clamp(0.0, 1.0)),
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.pieces != pieces;
}
