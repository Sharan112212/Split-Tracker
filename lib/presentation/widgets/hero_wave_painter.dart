import 'dart:ui';

import 'package:material_ui/material_ui.dart';

/// Decorative rose wave contour lines rendered inside Hero Balance cards.
class HeroWavePainter extends CustomPainter {
  const HeroWavePainter({required this.strokeColor});

  final Color strokeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    final p1 = Paint()
      ..color = strokeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    final path1 = Path()
      ..moveTo(-w * 0.06, h * 0.68)
      ..cubicTo(
        w * 0.12,
        h * 0.50,
        w * 0.29,
        h * 0.82,
        w * 0.49,
        h * 0.63,
      )
      ..cubicTo(
        w * 0.68,
        h * 0.45,
        w * 0.83,
        h * 0.71,
        w * 1.06,
        h * 0.50,
      );
    canvas.drawPath(path1, p1);

    final p2 = Paint()
      ..color = strokeColor.withValues(alpha: strokeColor.a * 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final path2 = Path()
      ..moveTo(-w * 0.06, h * 0.80)
      ..cubicTo(
        w * 0.15,
        h * 0.60,
        w * 0.33,
        h * 0.92,
        w * 0.53,
        h * 0.72,
      )
      ..cubicTo(
        w * 0.72,
        h * 0.54,
        w * 0.86,
        h * 0.80,
        w * 1.06,
        h * 0.61,
      );
    canvas.drawPath(path2, p2);
  }

  @override
  bool shouldRepaint(covariant HeroWavePainter oldDelegate) =>
      oldDelegate.strokeColor != strokeColor;
}

/// Thin dashed superellipse inner border reserved for Hero Balance cards.
class DashedSuperellipseBorderPainter extends CustomPainter {
  const DashedSuperellipseBorderPainter({
    required this.color,
    this.radius = 24,
    this.strokeWidth = 1.0,
    this.dashLength = 5.0,
    this.gapLength = 4.0,
  });

  final Color color;
  final double radius;
  final double strokeWidth;
  final double dashLength;
  final double gapLength;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(strokeWidth / 2),
      Radius.circular(radius),
    );
    final path = Path()..addRRect(rrect);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final next = (distance + dashLength).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, next), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant DashedSuperellipseBorderPainter oldDelegate) =>
      oldDelegate.color != color ||
      oldDelegate.radius != radius ||
      oldDelegate.strokeWidth != strokeWidth;
}

/// Miniature vertical tick barcode accent inside Hero Balance cards.
class TickBarcodePainter extends CustomPainter {
  const TickBarcodePainter({required this.color});

  final Color color;

  static const List<double> _heights = <double>[
    0.55,
    0.80,
    0.45,
    1.0,
    0.65,
    0.40,
    0.90,
    0.55,
    0.72,
    0.35,
    0.95,
    0.60,
    0.48,
    0.85,
    0.52,
    0.68,
    0.42,
    0.78,
    0.58,
    0.90,
    0.46,
    0.70,
    0.38,
    0.62,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final step = size.width / _heights.length;
    final barW = (step * 0.42).clamp(1.5, 2.4);

    for (var i = 0; i < _heights.length; i++) {
      final bh = size.height * _heights[i];
      final x = i * step;
      final rrect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, size.height - bh, barW, bh),
        const Radius.circular(1),
      );
      canvas.drawRRect(rrect, paint);
    }
  }

  @override
  bool shouldRepaint(covariant TickBarcodePainter oldDelegate) =>
      oldDelegate.color != color;
}

enum TripCardMotif { beachWave, mountain }

/// Subtle vector motif (beach sun-wave or mountain peaks) for My Trips cards.
class TripCardMotifPainter extends CustomPainter {
  const TripCardMotifPainter({
    required this.motif,
    required this.isDark,
  });

  final TripCardMotif motif;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    if (motif == TripCardMotif.beachWave) {
      final sunPaint = Paint()
        ..color = const Color(0xFFE08A9C).withValues(alpha: isDark ? 0.35 : 0.32);
      canvas.drawCircle(Offset(w * 0.76, h * 0.34), h * 0.19, sunPaint);

      final wave1 = Path()
        ..moveTo(0, h * 0.84)
        ..cubicTo(w * 0.17, h * 0.72, w * 0.33, h * 0.91, w * 0.50, h * 0.81)
        ..cubicTo(w * 0.67, h * 0.72, w * 0.83, h * 0.88, w, h * 0.78)
        ..lineTo(w, h)
        ..lineTo(0, h)
        ..close();
      canvas.drawPath(
        wave1,
        Paint()
          ..color = const Color(0xFFC4516A)
              .withValues(alpha: isDark ? 0.32 : 0.20),
      );

      final wave2 = Path()
        ..moveTo(w * 0.08, h * 0.91)
        ..cubicTo(w * 0.25, h * 0.81, w * 0.42, h * 0.96, w * 0.58, h * 0.87)
        ..cubicTo(w * 0.75, h * 0.79, w * 0.89, h * 0.93, w, h * 0.85)
        ..lineTo(w, h)
        ..lineTo(w * 0.08, h)
        ..close();
      canvas.drawPath(
        wave2,
        Paint()
          ..color = const Color(0xFF7FBFA8)
              .withValues(alpha: isDark ? 0.22 : 0.18),
      );
    } else {
      final peaks1 = Path()
        ..moveTo(w * 0.06, h)
        ..lineTo(w * 0.33, h * 0.40)
        ..lineTo(w * 0.55, h * 0.80)
        ..lineTo(w * 0.75, h * 0.30)
        ..lineTo(w, h * 0.85)
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        peaks1,
        Paint()
          ..color = const Color(0xFF7FBFA8)
              .withValues(alpha: isDark ? 0.22 : 0.24),
      );

      final peaks2 = Path()
        ..moveTo(w * 0.23, h)
        ..lineTo(w * 0.50, h * 0.52)
        ..lineTo(w * 0.73, h * 0.88)
        ..lineTo(w, h * 0.58)
        ..lineTo(w, h)
        ..close();
      canvas.drawPath(
        peaks2,
        Paint()
          ..color = const Color(0xFF7A94B3)
              .withValues(alpha: isDark ? 0.16 : 0.18),
      );
    }
  }

  @override
  bool shouldRepaint(covariant TripCardMotifPainter oldDelegate) =>
      oldDelegate.motif != motif || oldDelegate.isDark != isDark;
}

/// Keeps `dart:ui` referenced cleanly only when needed for path metrics.
// ignore: unused_element
PathMetrics? _unusedHint;
