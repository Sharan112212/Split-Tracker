import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/money/currency.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_shapes.dart';
import '../../core/theme/app_typography.dart';
import '../../domain/models/enums.dart';

class CategoryChartSlice {
  const CategoryChartSlice({
    required this.category,
    required this.amountPaise,
  });

  final ExpenseCategory category;
  final int amountPaise;
}

/// Animated donut ring chart matching the Trip Summary screen design.
class CategoryDonutChart extends StatelessWidget {
  const CategoryDonutChart({
    super.key,
    required this.slices,
    required this.totalPaise,
    required this.currency,
    this.size = 128,
    this.strokeWidth = 18,
  });

  final List<CategoryChartSlice> slices;
  final int totalPaise;
  final AppCurrency currency;
  final double size;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final duration = AppMotion.effective(context, const Duration(milliseconds: 520));

    return SizedBox(
      width: size,
      height: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: 1),
        duration: duration,
        curve: AppMotion.enterCurve,
        builder: (context, progress, child) {
          return CustomPaint(
            painter: _DonutPainter(
              slices: slices,
              totalPaise: totalPaise,
              trackColor: c.donutTrack,
              colors: c,
              strokeWidth: strokeWidth,
              progress: progress,
            ),
            child: child,
          );
        },
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                'Total',
                style: TextStyle(
                  fontFamily: AppTypography.bodyFamily,
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: c.onSurfaceMuted,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                currency.format(totalPaise),
                style: AppTypography.amountSm(c.onSurface).copyWith(fontSize: 17),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  const _DonutPainter({
    required this.slices,
    required this.totalPaise,
    required this.trackColor,
    required this.colors,
    required this.strokeWidth,
    required this.progress,
  });

  final List<CategoryChartSlice> slices;
  final int totalPaise;
  final Color trackColor;
  final TripSplitColors colors;
  final double strokeWidth;
  final double progress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    if (totalPaise <= 0) return;

    var startAngle = -math.pi / 2;
    final totalSweep = 2 * math.pi * progress;
    for (final slice in slices) {
      if (slice.amountPaise <= 0) continue;
      final fraction = slice.amountPaise / totalPaise;
      final sweep = totalSweep * fraction;
      final segPaint = Paint()
        ..color = slice.category.chartColor(colors)
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.butt;
      canvas.drawArc(rect, startAngle, sweep, false, segPaint);
      startAngle += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.totalPaise != totalPaise ||
      oldDelegate.trackColor != trackColor ||
      oldDelegate.slices != slices;
}

/// Thin animated progress bar used in My Trips, Hero, Balances, and Daily Spend.
class AppProgressBar extends StatelessWidget {
  const AppProgressBar({
    super.key,
    required this.value,
    required this.color,
    this.trackColor,
    this.height = 6,
  });

  /// Value clamped between `0.0` and `1.0`.
  final double value;
  final Color color;
  final Color? trackColor;
  final double height;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final clamped = value.clamp(0.0, 1.0);
    final duration = AppMotion.effective(context, const Duration(milliseconds: 380));

    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: Container(
        height: height,
        width: double.infinity,
        color: trackColor ??
            (c.isDark
                ? Colors.white.withValues(alpha: 0.08)
                : c.outlineVariant.withValues(alpha: 0.55)),
        alignment: Alignment.centerLeft,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: clamped),
          duration: duration,
          curve: AppMotion.enterCurve,
          builder: (context, animated, _) {
            return FractionallySizedBox(
              widthFactor: animated,
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(height),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
