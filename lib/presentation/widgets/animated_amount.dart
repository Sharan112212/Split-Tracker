import 'package:material_ui/material_ui.dart';

import '../../core/money/currency.dart';
import '../../core/theme/app_shapes.dart';

/// Smoothly animates integer minor-unit amounts using Oswald tabular numerals.
class AnimatedAmount extends StatelessWidget {
  const AnimatedAmount({
    super.key,
    required this.amountPaise,
    required this.currency,
    required this.style,
    this.showSign = false,
    this.showZeroDecimals = false,
  });

  final int amountPaise;
  final AppCurrency currency;
  final TextStyle style;
  final bool showSign;
  final bool showZeroDecimals;

  @override
  Widget build(BuildContext context) {
    final duration = AppMotion.effective(context, AppMotion.amountChange);
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: amountPaise.toDouble()),
      duration: duration,
      curve: AppMotion.enterCurve,
      builder: (context, value, _) {
        final formatted = currency.format(
          value.round(),
          showSign: showSign,
          showZeroDecimals: showZeroDecimals,
        );
        return Text(
          formatted,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: style,
        );
      },
    );
  }
}
