import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/constants.dart';
import '../../widgets/big_button.dart';
import 'auth_repository.dart';

/// Trusted Contact configuration screen.
/// Allows a home-based woman seller to store a trusted contact person
/// (e.g., husband, brother, sister, mother, or close friend).
/// This contact is used in Section 9 (Delivery Safety) to share live delivery details.
class TrustedContactScreen extends ConsumerStatefulWidget {
  const TrustedContactScreen({super.key});

  @override
  ConsumerState<TrustedContactScreen> createState() =>
      _TrustedContactScreenState();
}

class _TrustedContactScreenState extends ConsumerState<TrustedContactScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _saveContact() async {
    if (!_formKey.currentState!.validate()) return;

    final success = await ref
        .read(authRepositoryProvider.notifier)
        .saveTrustedContact(
          contactName: _nameController.text,
          contactPhone: _phoneController.text,
        );

    if (success && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Trusted contact saved successfully!'),
          backgroundColor: AppConstants.statusDelivered,
          behavior: SnackBarBehavior.floating,
        ),
      );
      context.go('/home');
    }
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authRepositoryProvider);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Safety Setup'),
        actions: [
          TextButton(
            onPressed: () => context.go('/home'),
            child: const Text(
              'Skip',
              style: TextStyle(
                color: AppConstants.textMuted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppConstants.spacingLg),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Friendly Safety Icon Card
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          AppConstants.accentTeal.withValues(alpha: 0.12),
                          AppConstants.surfaceLight,
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(
                        AppConstants.cardBorderRadius,
                      ),
                      border: Border.all(
                        color: AppConstants.accentTeal.withValues(alpha: 0.25),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: const BoxDecoration(
                            color: AppConstants.accentTeal,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.contact_phone_rounded,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Personal Safety First',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: AppConstants.textDark,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'We use this to share delivery details and customer address for your safety whenever you fulfill orders.',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: AppConstants.textMuted,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: AppConstants.spacingXl),

                  // Contact Name
                  const Text(
                    'Trusted Contact Name',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppConstants.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _nameController,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Brother (Bilal) or Husband',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter the contact person name';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppConstants.spacingLg),

                  // Contact Phone Number
                  const Text(
                    'Contact Phone Number (WhatsApp / Calls)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppConstants.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _phoneController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '0300 1234567',
                      prefixIcon: Icon(Icons.phone_outlined),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter their phone number';
                      }
                      final digits = value.replaceAll(RegExp(r'\D'), '');
                      if (digits.length < 10 || digits.length > 13) {
                        return 'Please enter a valid phone number (10 to 13 digits)';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: AppConstants.spacingXl),

                  // Save & Continue Button
                  BigButton(
                    label: 'Save & Continue',
                    isLoading: authState.isLoading,
                    onPressed: _saveContact,
                    icon: Icons.shield_outlined,
                  ),

                  const SizedBox(height: AppConstants.spacingMd),

                  // Skip option
                  TextButton(
                    onPressed: () => context.go('/home'),
                    child: const Text(
                      'I will add this later in Settings',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppConstants.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
