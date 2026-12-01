import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../models/pjsk_data.dart';

class AnimatedGroupBackground extends StatefulWidget {
  final PjskGroup group;
  final Widget child;

  const AnimatedGroupBackground({
    super.key,
    required this.group,
    required this.child,
  });

  @override
  State<AnimatedGroupBackground> createState() => _AnimatedGroupBackgroundState();
}

class _AnimatedGroupBackgroundState extends State<AnimatedGroupBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        RepaintBoundary(
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, _) {
              return CustomPaint(
                painter: _GroupBackgroundPainter(
                  group: widget.group,
                  progress: _controller.value,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

class _GroupBackgroundPainter extends CustomPainter {
  final PjskGroup group;
  final double progress;

  _GroupBackgroundPainter({required this.group, required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          group.bgTopColor,
          const Color(0xFF07070F),
          group.bgBottomColor,
        ],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    final phase = progress * 2 * math.pi;

    if (group.id == PjskGroupId.n25) {
      // Empty SEKAI inspired dark aura + drifting crystalline shards + faint stardust
      final auraCenter1 = Offset(
        size.width * (0.28 + 0.08 * math.sin(phase)),
        size.height * (0.25 + 0.06 * math.cos(phase)),
      );
      final aura1 = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFF884499).withValues(alpha: 0.24),
            const Color(0xFF4A256D).withValues(alpha: 0.08),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: auraCenter1, radius: size.longestSide * 0.55));
      canvas.drawCircle(auraCenter1, size.longestSide * 0.55, aura1);

      final auraCenter2 = Offset(
        size.width * (0.76 + 0.06 * math.cos(phase * 1.2)),
        size.height * (0.72 + 0.07 * math.sin(phase * 0.9)),
      );
      final aura2 = Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFDDAACC).withValues(alpha: 0.12),
            const Color(0xFF8888CC).withValues(alpha: 0.05),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: auraCenter2, radius: size.longestSide * 0.45));
      canvas.drawCircle(auraCenter2, size.longestSide * 0.45, aura2);

      // Floating dark-violet crystalline shards
      final shardFill = Paint()..style = PaintingStyle.fill;
      final shardStroke = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0;

      for (int i = 0; i < 16; i++) {
        final seed = i * 1.37;
        final xBase = ((i * 0.173) % 1.0) * size.width;
        final yOffset = ((progress + (i * 0.091)) % 1.0);
        final y = size.height * (1.1 - yOffset * 1.25);
        final x = xBase + math.sin(phase + seed) * 26;
        final r = 10.0 + (i % 4) * 7.5;
        final rot = phase * (i.isEven ? 0.5 : -0.4) + seed;

        final color = i % 3 == 0
            ? const Color(0xFF8888CC)
            : (i % 3 == 1 ? const Color(0xFFDDAACC) : const Color(0xFF884499));

        shardFill.color = color.withValues(alpha: 0.06 + (i % 3) * 0.025);
        shardStroke.color = color.withValues(alpha: 0.22);

        final path = Path();
        for (int k = 0; k < 3; k++) {
          final a = rot + k * (2 * math.pi / 3) + (k == 1 ? 0.35 : 0.0);
          final px = x + math.cos(a) * r;
          final py = y + math.sin(a) * r * 1.25;
          if (k == 0) {
            path.moveTo(px, py);
          } else {
            path.lineTo(px, py);
          }
        }
        path.close();
        canvas.drawPath(path, shardFill);
        canvas.drawPath(path, shardStroke);
      }

      // Soft luminous particles
      final dotPaint = Paint();
      for (int i = 0; i < 28; i++) {
        final px = ((i * 0.317) % 1.0) * size.width + math.cos(phase + i) * 14;
        final py = ((1.0 - ((progress * 0.6 + i * 0.073) % 1.0))) * size.height;
        final alpha = 0.15 + 0.2 * (0.5 + 0.5 * math.sin(phase * 2 + i));
        dotPaint.color = (i.isEven ? const Color(0xFFDDAACC) : const Color(0xFF8888CC))
            .withValues(alpha: alpha);
        canvas.drawCircle(Offset(px, py), 1.4 + (i % 3) * 0.7, dotPaint);
      }
    } else {
      // Subtle animated glow & particles for other units
      final center = Offset(
        size.width * (0.5 + 0.15 * math.sin(phase)),
        size.height * (0.28 + 0.08 * math.cos(phase)),
      );
      final glow = Paint()
        ..shader = RadialGradient(
          colors: [
            group.accentColor.withValues(alpha: 0.20),
            group.accentColor.withValues(alpha: 0.04),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: size.longestSide * 0.55));
      canvas.drawCircle(center, size.longestSide * 0.55, glow);

      final dotPaint = Paint();
      for (int i = 0; i < 18; i++) {
        final px = ((i * 0.29) % 1.0) * size.width + math.sin(phase + i) * 16;
        final py = ((1.0 - ((progress * 0.5 + i * 0.08) % 1.0))) * size.height;
        dotPaint.color = group.accentColor.withValues(alpha: 0.18);
        canvas.drawCircle(Offset(px, py), 2.0 + (i % 3), dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _GroupBackgroundPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.group.id != group.id;
  }
}
