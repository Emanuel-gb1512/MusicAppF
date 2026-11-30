// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'cover_art.dart';

/// Un disco de vinilo con la portada como etiqueta central.
/// Gira mientras [spinning] sea verdadero; al pararse, conserva su ángulo y reanuda desde ahí.
class VinylDisc extends StatefulWidget {
  const VinylDisc({super.key, required this.coverUrl, required this.spinning});

  final String? coverUrl;
  final bool spinning;

  @override
  State<VinylDisc> createState() => _VinylDiscState();
}

class _VinylDiscState extends State<VinylDisc> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  );

  @override
  void initState() {
    super.initState();

    if (widget.spinning) _controller.repeat();
  }

  @override
  void didUpdateWidget(VinylDisc oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.spinning && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.spinning && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: RotationTransition(
        turns: _controller,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final label = constraints.maxWidth * 0.38;

            return Stack(
              alignment: Alignment.center,
              children: [
                const SizedBox.expand(child: CustomPaint(painter: _VinylPainter())),
                ClipOval(
                  child: SizedBox(
                    width: label,
                    height: label,
                    child: CoverArt(url: widget.coverUrl, borderRadius: 0),
                  ),
                ),
                Container(
                  width: label * 0.12,
                  height: label * 0.12,
                  decoration: const BoxDecoration(
                    color: Colors.black,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _VinylPainter extends CustomPainter {
  const _VinylPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;

    canvas.drawCircle(center, radius, Paint()..color = const Color(0xFF0A0A0A));

    // Los surcos: anillos finos entre el borde y la etiqueta.
    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1
      ..color = Colors.white.withValues(alpha: 0.06);

    for (var r = radius * 0.42; r < radius * 0.97; r += radius * 0.035) {
      canvas.drawCircle(center, r, groove);
    }

    // Un reflejo suave para que se note que gira.
    canvas.drawCircle(
      center,
      radius * 0.97,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.5
        ..shader = SweepGradient(
          colors: [
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.07),
            Colors.white.withValues(alpha: 0),
            Colors.white.withValues(alpha: 0.07),
            Colors.white.withValues(alpha: 0),
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.white.withValues(alpha: 0.18),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}