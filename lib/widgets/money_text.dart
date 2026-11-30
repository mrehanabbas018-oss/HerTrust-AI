import 'package:flutter/material.dart';

import '../core/constants.dart';
import '../core/utils/money.dart';

/// A polished, accessible money typography widget.
/// Strictly presents whole rupees with 'Rs.' prefix and clean thousands commas.
/// Supports profit/loss color indicator and optional badge styling.
class MoneyText extends StatelessWidget {
  final int amount;
  final double fontSize;
  final FontWeight fontWeight;
  final Color? color;
  final bool isProfitIndicator;
  final bool showBadge;

  const MoneyText({
    super.key,
    required this.amount,
    this.fontSize = 16.0,
    this.fontWeight = FontWeight.w700,
    this.color,
    this.isProfitIndicator = false,
    this.showBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    Color textColor;
    Color? badgeBg;

    if (color != null) {
      textColor = color!;
    } else if (isProfitIndicator) {
      if (amount > 0) {
        textColor = AppConstants.statusDelivered;
        badgeBg = AppConstants.statusDelivered.withValues(alpha: 0.12);
      } else if (amount < 0) {
        textColor = AppConstants.paymentUnpaid;
        badgeBg = AppConstants.paymentUnpaid.withValues(alpha: 0.12);
      } else {
        textColor = AppConstants.textDark;
      }
    } else {
      textColor = AppConstants.textDark;
    }

    final formatted = formatRs(amount);

    final textWidget = Text(
      formatted,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: textColor,
        letterSpacing: -0.2,
      ),
    );

    if (!showBadge || badgeBg == null) {
      return textWidget;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: textWidget,
    );
  }
}
