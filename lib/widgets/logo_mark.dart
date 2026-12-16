import 'package:flutter/material.dart';
import 'package:datamagic_lite/theme/app_style.dart';

/// App logo: three rising bars on a violet tile.
class LogoMark extends StatelessWidget {
  final double size;
  const LogoMark({super.key, this.size = 56});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: kPrimaryGradient,
        borderRadius: BorderRadius.circular(size * 0.3),
        boxShadow: [
          BoxShadow(
            color: kPrimaryColor.withValues(alpha: 0.45),
            blurRadius: size * 0.5,
            offset: Offset(0, size * 0.18),
          ),
        ],
      ),
      child: CustomPaint(painter: _LogoPainter()),
    );
  }
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width;
    final barW = s * 0.15;
    final baseline = s * 0.76;
    final heights = [s * 0.24, s * 0.38, s * 0.54];
    final xs = [s * 0.22, s * 0.43, s * 0.64];
    for (var i = 0; i < 3; i++) {
      final paint = Paint()
        ..color = i == 2 ? const Color(0xFF5EEAD4) : Colors.white;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(xs[i], baseline - heights[i], barW, heights[i]),
          Radius.circular(barW / 2.4),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Decorative rising bars, used as a faint background motif.
class BarsPattern extends StatelessWidget {
  final Color color;
  const BarsPattern({super.key, required this.color});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(painter: _BarsPainter(color), size: Size.infinite);
  }
}

class _BarsPainter extends CustomPainter {
  final Color color;
  _BarsPainter(this.color);

  static const _fractions = [0.35, 0.5, 0.42, 0.68, 0.6, 0.85, 1.0];

  @override
  void paint(Canvas canvas, Size size) {
    final n = _fractions.length;
    final step = size.width / n;
    final barW = step * 0.62;
    final paint = Paint()..color = color;
    for (var i = 0; i < n; i++) {
      final h = size.height * _fractions[i];
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromLTWH(i * step, size.height - h, barW, h),
          topLeft: Radius.circular(barW / 2),
          topRight: Radius.circular(barW / 2),
        ),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BarsPainter oldDelegate) =>
      oldDelegate.color != color;
}
