import 'package:flutter/material.dart';

import '../../core/constants.dart';
import 'risk_service.dart';

/// Interactive visual Risk Banner for Section 5 (Risk and Trust).
///
/// Features:
/// - Visual color-coded severity: Low (Green), Medium (Amber), High (Red).
/// - Score indicator (0 to 100) with a linear progress meter.
/// - Plain-sentence list of detected risk factors.
/// - Actionable safety recommendations for COD protection.
class RiskBanner extends StatelessWidget {
  final RiskAssessmentResult risk;
  final bool showHeader;
  final bool compact;

  const RiskBanner({
    super.key,
    required this.risk,
    this.showHeader = true,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    // Severity color mapping
    final Color primaryColor;
    final Color bgColor;
    final Color borderColor;
    final IconData shieldIcon;
    final String adviceText;

    switch (risk.riskLevel) {
      case RiskLevel.high:
        primaryColor = const Color(0xFFC62828); // Crimson Red
        bgColor = const Color(0xFFFFF5F5);
        borderColor = const Color(0xFFFEB2B2);
        shieldIcon = Icons.warning_rounded;
        adviceText = 'High COD Risk: Strongly advise requiring at least 50% advance payment before dispatching parcel.';
        break;
      case RiskLevel.medium:
        primaryColor = const Color(0xFFE65100); // Warm Amber
        bgColor = const Color(0xFFFFF9ED);
        borderColor = const Color(0xFFFED7AA);
        shieldIcon = Icons.shield_outlined;
        adviceText = 'Moderate COD Risk: Recommended to request 30% advance or courier fee to protect against cancellation.';
        break;
      case RiskLevel.low:
        primaryColor = const Color(0xFF2E7D32); // Forest Green
        bgColor = const Color(0xFFF0FDF4);
        borderColor = const Color(0xFFBBF7D0);
        shieldIcon = Icons.verified_user_rounded;
        adviceText = 'Safe Order Profile: Normal transaction pattern. Safe to fulfill via standard Cash on Delivery.';
        break;
    }

    return Container(
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: primaryColor.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Header: Shield, Level, Score Badge
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(6),
                    decoration: BoxDecoration(
                      color: primaryColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(shieldIcon, size: 18, color: primaryColor),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        risk.riskLevel.label,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: primaryColor,
                        ),
                      ),
                      if (showHeader)
                        const Text(
                          'Section 5 AI Risk & Trust Engine',
                          style: TextStyle(
                            fontSize: 10,
                            color: AppConstants.textMuted,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: borderColor),
                ),
                child: Text(
                  'Score: ${risk.score}/100',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: primaryColor,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // Visual Progress Meter
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: (risk.score / 100.0).clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: borderColor.withValues(alpha: 0.5),
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            ),
          ),

          const SizedBox(height: 12),

          // Trigger Reasons List
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: risk.reasons.map((reason) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '• ',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: primaryColor,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF334155),
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),

          if (!compact) ...[
            const SizedBox(height: 10),
            // Safety Recommendation Advice Banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor.withValues(alpha: 0.6)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    size: 14,
                    color: primaryColor,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      adviceText,
                      style: TextStyle(
                        fontSize: 11,
                        color: primaryColor,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
