import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../widgets/big_button.dart';
import 'auth_repository.dart';

enum PinScreenMode {
  create, // First time entering 4 digits
  confirm, // Re-entering to confirm match
  unlock, // Unlocking the app on start or resume
}

/// 4-Digit Security PIN screen.
/// Supports PIN creation (enter twice to confirm) and lock screen entry.
/// Features:
/// - 4 visual progress dots
/// - Tactile numeric keypad with large touch targets (min 48px)
/// - Physical shake animation upon incorrect PIN entry
/// - 5-attempt limit with account password reset dialog
/// - Biometric fingerprint unlock option
class PinScreen extends ConsumerStatefulWidget {
  final bool isSettingUp;

  const PinScreen({super.key, this.isSettingUp = false});

  @override
  ConsumerState<PinScreen> createState() => _PinScreenState();
}

class _PinScreenState extends ConsumerState<PinScreen>
    with SingleTickerProviderStateMixin {
  PinScreenMode _mode = PinScreenMode.unlock;
  String _enteredPin = '';
  String _firstPin = ''; // Kept during PIN creation for comparison

  late final AnimationController _shakeController;
  late final Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _mode = widget.isSettingUp ? PinScreenMode.create : PinScreenMode.unlock;

    // Shake animation configuration for wrong attempts
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _shakeAnimation = Tween<double>(begin: 0.0, end: 10.0).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );

    // If in unlock mode, prompt biometrics automatically if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_mode == PinScreenMode.unlock) {
        final authState = ref.read(authRepositoryProvider);
        if (!authState.isLockedOut) {
          _tryBiometrics();
        }
      }
    });
  }

  @override
  void dispose() {
    _shakeController.dispose();
    super.dispose();
  }

  Future<void> _tryBiometrics() async {
    final success = await ref
        .read(authRepositoryProvider.notifier)
        .unlockWithBiometrics();
    if (success && mounted) {
      context.go('/home');
    }
  }

  void _triggerShake() {
    _shakeController.forward(from: 0.0);
  }

  void _onDigitPressed(String digit) {
    if (_enteredPin.length >= 4) return;

    setState(() {
      _enteredPin += digit;
    });

    if (_enteredPin.length == 4) {
      _processCompletePin();
    }
  }

  void _onDeletePressed() {
    if (_enteredPin.isNotEmpty) {
      setState(() {
        _enteredPin = _enteredPin.substring(0, _enteredPin.length - 1);
      });
    }
  }

  Future<void> _processCompletePin() async {
    final currentPin = _enteredPin;

    switch (_mode) {
      case PinScreenMode.create:
        setState(() {
          _firstPin = currentPin;
          _enteredPin = '';
          _mode = PinScreenMode.confirm;
        });
        break;

      case PinScreenMode.confirm:
        if (currentPin == _firstPin) {
          // PINs match, store salted hash securely
          final success = await ref
              .read(authRepositoryProvider.notifier)
              .setPin(currentPin);
          if (success && mounted) {
            // Check if trusted contact is already added, otherwise take them there
            context.go('/trusted-contact');
          }
        } else {
          _triggerShake();
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('PINs do not match. Please try again.'),
              backgroundColor: AppConstants.paymentUnpaid,
              behavior: SnackBarBehavior.floating,
            ),
          );
          setState(() {
            _firstPin = '';
            _enteredPin = '';
            _mode = PinScreenMode.create;
          });
        }
        break;

      case PinScreenMode.unlock:
        final authNotifier = ref.read(authRepositoryProvider.notifier);
        final isValid = await authNotifier.verifyPin(currentPin);

        if (isValid && mounted) {
          context.go('/home');
        } else {
          _triggerShake();
          setState(() {
            _enteredPin = '';
          });
        }
        break;
    }
  }

  void _showPasswordResetDialog() {
    final passwordController = TextEditingController();
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppConstants.cardBorderRadius),
        ),
        title: const Text(
          'Reset Security PIN',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter your account password to verify your identity and set a new 4-digit PIN.',
              style: TextStyle(fontSize: 14, color: AppConstants.textMuted),
            ),
            const SizedBox(height: AppConstants.spacingMd),
            TextField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Account Password',
                prefixIcon: Icon(Icons.lock_outline),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final authNotifier = ref.read(authRepositoryProvider.notifier);
              final ok = await authNotifier.resetPinWithPassword(
                passwordController.text,
              );
              if (ok && mounted && dialogContext.mounted) {
                Navigator.pop(dialogContext);
                setState(() {
                  _mode = PinScreenMode.create;
                  _enteredPin = '';
                  _firstPin = '';
                });
              }
            },
            child: const Text('Verify & Reset'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authRepositoryProvider);

    String title;
    String subtitle;

    switch (_mode) {
      case PinScreenMode.create:
        title = 'Create a 4-Digit Security PIN';
        subtitle =
            'Choose a memorable PIN to keep your business records private.';
        break;
      case PinScreenMode.confirm:
        title = 'Confirm Your 4-Digit PIN';
        subtitle = 'Enter the same 4 digits again to confirm.';
        break;
      case PinScreenMode.unlock:
        title = 'Enter Your PIN';
        subtitle = 'Welcome back. Unlock HerTrust AI to continue.';
        break;
    }

    return PopScope(
      canPop: false, // Prevent bypassing the PIN lock using Android back button
      child: Scaffold(
        backgroundColor: Colors.white,
        body: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 24),
              // Padlock / Shield Header Icon
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: AppConstants.primaryPurple.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.lock_rounded,
                  size: 32,
                  color: AppConstants.primaryPurple,
                ),
              ),
              const SizedBox(height: AppConstants.spacingMd),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppConstants.textDark,
                ),
              ),
              const SizedBox(height: AppConstants.spacingSm),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: AppConstants.textMuted,
                  ),
                ),
              ),
              const SizedBox(height: AppConstants.spacingLg),

              // Progress Dots with Shake Animation
              AnimatedBuilder(
                animation: _shakeController,
                builder: (context, child) {
                  final offset =
                      math.sin(_shakeController.value * math.pi * 4) *
                      _shakeAnimation.value;
                  return Transform.translate(
                    offset: Offset(offset, 0),
                    child: child,
                  );
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(4, (index) {
                    final isFilled = index < _enteredPin.length;
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 10),
                      width: 18,
                      height: 18,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isFilled
                            ? AppConstants.primaryPurple
                            : Colors.transparent,
                        border: Border.all(
                          color: isFilled
                              ? AppConstants.primaryPurple
                              : AppConstants.dividerColor,
                          width: 2,
                        ),
                        boxShadow: isFilled
                            ? [
                                BoxShadow(
                                  color: AppConstants.primaryPurple.withValues(
                                    alpha: 0.35,
                                  ),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : null,
                      ),
                    );
                  }),
                ),
              ),

              const SizedBox(height: AppConstants.spacingMd),

              // Locked out warning or remaining attempts notice
              if (authState.errorMessage != null &&
                  _mode == PinScreenMode.unlock) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Text(
                    authState.errorMessage!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppConstants.paymentUnpaid,
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],

              if (authState.isLockedOut) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: BigButton(
                    label: 'Reset PIN with Password',
                    onPressed: _showPasswordResetDialog,
                    icon: Icons.key_rounded,
                  ),
                ),
                const Spacer(),
              ] else ...[
                const Spacer(),
                // Numeric Keypad
                _buildKeypad(),
                const SizedBox(height: 12),
                if (_mode == PinScreenMode.unlock) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      TextButton.icon(
                        icon: const Icon(Icons.fingerprint_rounded, size: 22),
                        label: const Text('Biometrics'),
                        onPressed: _tryBiometrics,
                      ),
                      const SizedBox(width: 16),
                      TextButton.icon(
                        icon: const Icon(Icons.help_outline_rounded, size: 18),
                        label: const Text('Forgot PIN?'),
                        onPressed: _showPasswordResetDialog,
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                ],
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildKeypad() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 36),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [_buildKey('1'), _buildKey('2'), _buildKey('3')],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [_buildKey('4'), _buildKey('5'), _buildKey('6')],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [_buildKey('7'), _buildKey('8'), _buildKey('9')],
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              const SizedBox(width: 68, height: 68), // Spacer for balance
              _buildKey('0'),
              _buildDeleteKey(),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKey(String value) {
    return Container(
      width: 68,
      height: 68,
      decoration: BoxDecoration(
        color: AppConstants.surfaceLight,
        shape: BoxShape.circle,
        border: Border.all(color: AppConstants.dividerColor, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(34),
          onTap: () => _onDigitPressed(value),
          child: Center(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppConstants.textDark,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeleteKey() {
    return Container(
      width: 68,
      height: 68,
      decoration: const BoxDecoration(
        color: Colors.transparent,
        shape: BoxShape.circle,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(34),
          onTap: _onDeletePressed,
          child: const Center(
            child: Icon(
              Icons.backspace_outlined,
              size: 26,
              color: AppConstants.textDark,
            ),
          ),
        ),
      ),
    );
  }
}
