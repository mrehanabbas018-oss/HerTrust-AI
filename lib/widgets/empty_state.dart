import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/constants.dart';
import 'big_button.dart';

/// A friendly, beautifully animated empty state widget.
/// Features a soothing, subtle floating animation on the illustration icon
/// to make empty screens feel lively, warm, and inviting for sellers.
class EmptyState extends StatefulWidget {
  final IconData icon;
  final String title;
  final String message;
  final String? buttonLabel;
  final VoidCallback? onButtonPressed;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.buttonLabel,
    this.onButtonPressed,
  });

  @override
  State<EmptyState> createState() => _EmptyStateState();
}

class _EmptyStateState extends State<EmptyState>
    with SingleTickerProviderStateMixin {
  late final AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _floatController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppConstants.spacingXl,
          vertical: AppConstants.spacingLg,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Smooth floating animated icon container
            AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                final offset = math.sin(_floatController.value * math.pi) * 6.0;
                return Transform.translate(
                  offset: Offset(0, -offset),
                  child: child,
                );
              },
              child: Container(
                padding: const EdgeInsets.all(26),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppConstants.primaryPurple.withValues(alpha: 0.12),
                      AppConstants.accentTeal.withValues(alpha: 0.08),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppConstants.primaryPurple.withValues(alpha: 0.15),
                    width: 1.5,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppConstants.primaryPurple.withValues(alpha: 0.08),
                      blurRadius: 20,
                      spreadRadius: 2,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Icon(
                  widget.icon,
                  size: 52,
                  color: AppConstants.primaryPurple,
                ),
              ),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            Text(
              widget.title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppConstants.textDark,
                letterSpacing: -0.3,
              ),
            ),
            const SizedBox(height: AppConstants.spacingSm),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                widget.message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: AppConstants.textMuted,
                  height: 1.45,
                ),
              ),
            ),
            if (widget.buttonLabel != null &&
                widget.onButtonPressed != null) ...[
              const SizedBox(height: AppConstants.spacingLg),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 260),
                child: BigButton(
                  label: widget.buttonLabel!,
                  onPressed: widget.onButtonPressed,
                  icon: Icons.add_circle_outline,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
