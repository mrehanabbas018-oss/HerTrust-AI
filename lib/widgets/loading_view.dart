import 'package:flutter/material.dart';

import '../core/constants.dart';
import 'big_button.dart';

/// Standard loading indicator widget for HerTrust AI.
/// Provides a consistent, centered spinner with an optional message.
class LoadingView extends StatelessWidget {
  final String? message;

  const LoadingView({super.key, this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(
              AppConstants.primaryPurple,
            ),
          ),
          if (message != null) ...[
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              message!,
              style: const TextStyle(
                fontSize: 15,
                color: AppConstants.textMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Standard error display widget as required by Roadmap A6:
/// "Errors show a short plain sentence plus a Retry button".
class ErrorStateView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const ErrorStateView({
    super.key,
    required this.message,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppConstants.spacingXl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppConstants.paymentUnpaid.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                size: 48,
                color: AppConstants.paymentUnpaid,
              ),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 15,
                color: AppConstants.textDark,
                height: 1.4,
              ),
            ),
            const SizedBox(height: AppConstants.spacingLg),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 200),
              child: BigButton(
                label: 'Retry',
                onPressed: onRetry,
                icon: Icons.refresh,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
