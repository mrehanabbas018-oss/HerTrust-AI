import 'package:flutter/material.dart';

import '../core/constants.dart';

/// A polished, accessible button component with tactile animations and hover states.
/// Features:
/// - Minimum 48px height touch target (per Roadmap A6)
/// - Interactive scale-down effect on press for physical-feeling feedback
/// - Smooth elevation lift and hover glow on desktop/web
/// - Seamless loading state spinner with fade transition
class BigButton extends StatefulWidget {
  final String label;
  final VoidCallback? onPressed;
  final bool isLoading;
  final IconData? icon;
  final bool isSecondary;
  final Color? customColor;
  final bool fullWidth;

  const BigButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.isLoading = false,
    this.icon,
    this.isSecondary = false,
    this.customColor,
    this.fullWidth = true,
  });

  @override
  State<BigButton> createState() => _BigButtonState();
}

class _BigButtonState extends State<BigButton>
    with SingleTickerProviderStateMixin {
  bool _isHovered = false;
  bool _isPressed = false;

  @override
  Widget build(BuildContext context) {
    final primaryColor = widget.customColor ?? AppConstants.primaryPurple;
    final isEnabled = widget.onPressed != null && !widget.isLoading;

    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      cursor: isEnabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      child: GestureDetector(
        onTapDown: (_) => isEnabled ? setState(() => _isPressed = true) : null,
        onTapUp: (_) => isEnabled ? setState(() => _isPressed = false) : null,
        onTapCancel: () =>
            isEnabled ? setState(() => _isPressed = false) : null,
        child: AnimatedScale(
          scale: _isPressed ? 0.97 : (_isHovered && isEnabled ? 1.015 : 1.0),
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: AppConstants.minTouchTargetSize,
            width: widget.fullWidth ? double.infinity : null,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(
                AppConstants.buttonBorderRadius,
              ),
              gradient:
                  (!widget.isSecondary &&
                      isEnabled &&
                      widget.customColor == null)
                  ? (_isHovered
                        ? const LinearGradient(
                            colors: [Color(0xFF6B2F9E), Color(0xFF8643C2)],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          )
                        : AppConstants.primaryGradient)
                  : null,
              color: widget.isSecondary
                  ? Colors.transparent
                  : (widget.customColor ??
                        (isEnabled ? null : AppConstants.dividerColor)),
              boxShadow: isEnabled && _isHovered && !widget.isSecondary
                  ? [
                      BoxShadow(
                        color: primaryColor.withValues(alpha: 0.35),
                        blurRadius: 14,
                        offset: const Offset(0, 5),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
            ),
            child: widget.isSecondary
                ? OutlinedButton(
                    onPressed: isEnabled ? widget.onPressed : null,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: primaryColor,
                      backgroundColor: _isHovered
                          ? primaryColor.withValues(alpha: 0.06)
                          : Colors.transparent,
                      side: BorderSide(
                        color: _isHovered
                            ? primaryColor
                            : primaryColor.withValues(alpha: 0.75),
                        width: 1.6,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.buttonBorderRadius,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: _buildChild(primaryColor),
                  )
                : ElevatedButton(
                    onPressed: isEnabled ? widget.onPressed : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      foregroundColor: Colors.white,
                      shadowColor: Colors.transparent,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppConstants.buttonBorderRadius,
                        ),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                    ),
                    child: _buildChild(Colors.white),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildChild(Color textColor) {
    if (widget.isLoading) {
      return const SizedBox(
        height: 22,
        width: 22,
        child: CircularProgressIndicator(
          strokeWidth: 2.4,
          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
        ),
      );
    }

    return Row(
      mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (widget.icon != null) ...[
          Icon(widget.icon, size: 20, color: textColor),
          const SizedBox(width: AppConstants.spacingSm),
        ],
        Text(
          widget.label,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: textColor,
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}
