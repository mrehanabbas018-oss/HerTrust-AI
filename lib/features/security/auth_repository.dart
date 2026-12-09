import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/supabase_client.dart';

/// State representation of the user authentication and PIN lock status.
class AuthState {
  final User? user;
  final bool isLoading;
  final bool hasCompletedOnboarding;
  final bool hasPinSet;
  final bool isLocked;
  final int failedPinAttempts;
  final bool isLockedOut; // True after 5 wrong attempts; requires password
  final String? errorMessage;

  const AuthState({
    this.user,
    this.isLoading = false,
    this.hasCompletedOnboarding = false,
    this.hasPinSet = false,
    this.isLocked = true,
    this.failedPinAttempts = 0,
    this.isLockedOut = false,
    this.errorMessage,
  });

  bool get isAuthenticated => user != null;

  AuthState copyWith({
    User? user,
    bool? isLoading,
    bool? hasCompletedOnboarding,
    bool? hasPinSet,
    bool? isLocked,
    int? failedPinAttempts,
    bool? isLockedOut,
    String? errorMessage,
    bool clearError = false,
    bool clearUser = false,
  }) {
    return AuthState(
      user: clearUser ? null : (user ?? this.user),
      isLoading: isLoading ?? this.isLoading,
      hasCompletedOnboarding:
          hasCompletedOnboarding ?? this.hasCompletedOnboarding,
      hasPinSet: hasPinSet ?? this.hasPinSet,
      isLocked: isLocked ?? this.isLocked,
      failedPinAttempts: failedPinAttempts ?? this.failedPinAttempts,
      isLockedOut: isLockedOut ?? this.isLockedOut,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Riverpod provider for the AuthRepository.
final authRepositoryProvider = StateNotifierProvider<AuthRepository, AuthState>(
  (ref) {
    final supabase = ref.watch(supabaseClientProvider);
    return AuthRepository(supabase);
  },
);

/// AuthRepository manages Supabase Authentication, Row-Level Security profile creation,
/// salted SHA-256 PIN management via flutter_secure_storage, and lock-on-resume timeouts.
class AuthRepository extends StateNotifier<AuthState> {
  AuthState get currentState => state;
  final SupabaseClient _supabase;
  final FlutterSecureStorage _storage;
  final LocalAuthentication _localAuth;

  StreamSubscription<dynamic>? _authSubscription;
  bool _verifyingPin = false;
  DateTime? _backgroundTimestamp;
  static const int maxPinAttempts = 5;
  static const int lockTimeoutSeconds = 60; // 60 seconds in background rule

  AuthRepository(
    this._supabase, {
    FlutterSecureStorage? storage,
    LocalAuthentication? localAuth,
  }) : _storage =
           storage ??
           const FlutterSecureStorage(
             aOptions: AndroidOptions(resetOnError: false),
           ),
       _localAuth = localAuth ?? LocalAuthentication(),
       super(const AuthState(isLoading: true)) {
    _init();
  }

  /// Initialize auth state from Supabase session and local secure storage.
  Future<void> _init() async {
    try {
      final session = _supabase.auth.currentSession;
      final user = session?.user;

      final onboardingDone =
          await _storage.read(key: 'has_completed_onboarding') == 'true';

      bool hasPin = false;
      int failedAttempts = 0;
      bool isLockedOut = false;

      if (user != null) {
        final pinHash = await _storage.read(key: 'pin_hash_${user.id}');
        hasPin = pinHash != null && pinHash.isNotEmpty;

        final attemptsStr = await _storage.read(key: 'pin_attempts_${user.id}');
        failedAttempts = int.tryParse(attemptsStr ?? '0') ?? 0;
        isLockedOut = failedAttempts >= maxPinAttempts;
      }

      state = state.copyWith(
        user: user,
        clearUser: user == null,
        isLoading: false,
        hasCompletedOnboarding: onboardingDone,
        hasPinSet: hasPin,
        isLocked: hasPin, // Cold start always locks if PIN is set
        failedPinAttempts: failedAttempts,
        isLockedOut: isLockedOut,
      );

      // Listen for Supabase auth state changes (e.g. token refresh, logout)
      _authSubscription = _supabase.auth.onAuthStateChange.listen((data) {
        final currentUser = data.session?.user;
        if (currentUser?.id != state.user?.id) {
          _onUserChanged(currentUser);
        }
      });
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Initialization error: $e',
      );
    }
  }

  Future<void> _onUserChanged(User? newUser) async {
    if (newUser == null) {
      state = state.copyWith(
        clearUser: true,
        hasPinSet: false,
        isLocked: false,
        failedPinAttempts: 0,
        isLockedOut: false,
      );
      return;
    }

    final pinHash = await _storage.read(key: 'pin_hash_${newUser.id}');
    if (_supabase.auth.currentUser?.id != newUser.id) return;
    final hasPin = pinHash != null && pinHash.isNotEmpty;
    state = state.copyWith(
      user: newUser,
      hasPinSet: hasPin,
      isLocked: hasPin,
      failedPinAttempts: 0,
      isLockedOut: false,
    );
  }

  /// Marks onboarding as completed in local storage.
  Future<void> completeOnboarding() async {
    await _storage.write(key: 'has_completed_onboarding', value: 'true');
    state = state.copyWith(hasCompletedOnboarding: true);
  }

  // ---------------------------------------------------------------------------
  // AUTHENTICATION (Sign Up, Log In, Log Out)
  // ---------------------------------------------------------------------------

  /// Sign up with email and password, inserting the initial seller row.
  /// As required by Section 1: "On sign up, insert a row into sellers with id = auth user id and the name."
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _supabase.auth.signUp(
        email: email.trim(),
        password: password,
        data: {'name': name.trim()},
      );

      final user = response.user;
      if (user == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Sign up failed. Please check your credentials.',
        );
        return false;
      }

      if (response.session == null) {
        state = state.copyWith(
          isLoading: false,
          clearUser: true,
          errorMessage: 'Please confirm your email, then log in.',
        );
        return false;
      }
      // Insert seller profile only after an authenticated session exists.
      try {
        await _supabase.from('sellers').upsert({
          'id': user.id,
          'name': name.trim(),
          'created_at': DateTime.now().toIso8601String(),
        });
      } catch (dbError) {
        // Profile can be completed in the existing Settings screen. Never log
        // backend response details or replace an existing seller's other fields.
      }

      state = state.copyWith(
        user: user,
        isLoading: false,
        hasPinSet: false,
        isLocked: false,
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Could not connect. Please check your internet connection.',
      );
      return false;
    }
  }

  /// Log in with email and password.
  Future<bool> logIn({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );

      final user = response.user;
      if (user == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Invalid email or password.',
        );
        return false;
      }

      // Check if user has already configured a PIN
      final profile = await _supabase
          .from('sellers')
          .select('id')
          .eq('id', user.id)
          .maybeSingle();
      if (profile == null) {
        await _supabase.from('sellers').insert({
          'id': user.id,
          'name': user.userMetadata?['name'] as String? ?? 'Seller',
        });
      }
      final pinHash = await _storage.read(key: 'pin_hash_${user.id}');
      final hasPin = pinHash != null && pinHash.isNotEmpty;

      state = state.copyWith(
        user: user,
        isLoading: false,
        hasPinSet: hasPin,
        isLocked: hasPin, // Lock behind PIN if set
        failedPinAttempts: 0,
        isLockedOut: false,
      );
      return true;
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage:
            'Could not connect. Please check your internet and try again.',
      );
      return false;
    }
  }

  /// Log out action: Clears active Supabase session and locks state.
  Future<void> logOut() async {
    state = state.copyWith(isLoading: true);
    try {
      await _supabase.auth.signOut();
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        isLocked: true,
        errorMessage: 'Sign out failed. Please retry.',
      );
      return;
    }
    state = state.copyWith(
      clearUser: true,
      isLoading: false,
      hasPinSet: false,
      isLocked: false,
      failedPinAttempts: 0,
      isLockedOut: false,
      clearError: true,
    );
  }

  // ---------------------------------------------------------------------------
  // PIN MANAGEMENT & SECURITY (Salted SHA-256 Hashing)
  // ---------------------------------------------------------------------------

  /// Generates a cryptographically strong random salt.
  String _generateSalt() {
    final random = Random.secure();
    final values = List<int>.generate(16, (i) => random.nextInt(256));
    return base64Url.encode(values);
  }

  /// Hashes a 4-digit PIN with a salt using SHA-256.
  /// Never stores the PIN in plain text.
  String _hashPin(String pin, String salt) {
    final bytes = utf8.encode('$salt:$pin');
    return sha256.convert(bytes).toString();
  }

  /// Sets up a new 4-digit security PIN for the current logged-in seller.
  Future<bool> setPin(String pin) async {
    if (!RegExp(r'^\d{4}$').hasMatch(pin)) return false;
    final user = state.user;
    if (user == null) return false;

    state = state.copyWith(isLoading: true);
    try {
      final salt = _generateSalt();
      final hash = _hashPin(pin, salt);

      await _storage.write(key: 'pin_salt_${user.id}', value: salt);
      await _storage.write(key: 'pin_hash_${user.id}', value: hash);
      await _storage.write(key: 'pin_attempts_${user.id}', value: '0');

      if (state.user?.id != user.id) return false;

      state = state.copyWith(
        isLoading: false,
        hasPinSet: true,
        isLocked: false,
        failedPinAttempts: 0,
        isLockedOut: false,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Could not save PIN securely. Please try again.',
      );
      return false;
    }
  }

  /// Verifies entered PIN against stored salted hash.
  /// Enforces: 5-attempt limit before forcing account password.
  Future<bool> verifyPin(String enteredPin) async {
    final user = state.user;
    if (user == null) return false;

    if (state.isLockedOut || _verifyingPin) {
      return false;
    }

    _verifyingPin = true;
    try {
      final salt = await _storage.read(key: 'pin_salt_${user.id}');
      final storedHash = await _storage.read(key: 'pin_hash_${user.id}');
      if (state.user?.id != user.id) return false;

      if (salt == null || storedHash == null) {
        state = state.copyWith(
          isLocked: true,
          errorMessage:
              'PIN storage unavailable. Use your account password to reset it.',
        );
        return false;
      }

      final computedHash = _hashPin(enteredPin, salt);

      if (computedHash == storedHash) {
        // Successful PIN entry
        await _storage.write(key: 'pin_attempts_${user.id}', value: '0');
        if (state.user?.id != user.id) return false;
        state = state.copyWith(
          isLocked: false,
          failedPinAttempts: 0,
          isLockedOut: false,
          clearError: true,
        );
        return true;
      } else {
        // Failed attempt
        final newAttempts = state.failedPinAttempts + 1;
        await _storage.write(
          key: 'pin_attempts_${user.id}',
          value: newAttempts.toString(),
        );

        final isNowLockedOut = newAttempts >= maxPinAttempts;
        state = state.copyWith(
          failedPinAttempts: newAttempts,
          isLockedOut: isNowLockedOut,
          errorMessage: isNowLockedOut
              ? 'Too many failed attempts. Enter your account password to reset your PIN.'
              : 'Incorrect PIN. ${maxPinAttempts - newAttempts} attempt(s) remaining.',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(
        errorMessage: 'PIN verification unavailable. Please retry.',
      );
      return false;
    } finally {
      _verifyingPin = false;
    }
  }

  /// Unlocks with biometrics if supported and configured.
  Future<bool> unlockWithBiometrics() async {
    if (state.user == null || !state.hasPinSet || state.isLockedOut) {
      return false;
    }
    final sellerId = state.user!.id;
    try {
      final canAuthenticate =
          await _localAuth.canCheckBiometrics ||
          await _localAuth.isDeviceSupported();
      if (!canAuthenticate) return false;

      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: 'Scan fingerprint to unlock HerTrust AI',
        persistAcrossBackgrounding: true,
        biometricOnly: true,
      );

      if (didAuthenticate && state.user?.id == sellerId && !state.isLockedOut) {
        final user = state.user;
        if (user != null) {
          await _storage.write(key: 'pin_attempts_${user.id}', value: '0');
        }
        state = state.copyWith(
          isLocked: false,
          failedPinAttempts: 0,
          isLockedOut: false,
        );
        return true;
      }
      return false;
    } catch (e) {
      return false;
    }
  }

  /// Resets the PIN by re-verifying the account password.
  Future<bool> resetPinWithPassword(String password) async {
    final user = state.user;
    if (user == null || user.email == null) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await _supabase.auth.signInWithPassword(
        email: user.email!,
        password: password,
      );

      if (response.user != null) {
        // Password verified successfully: clear failed attempts and unlock PIN setup
        await _storage.write(key: 'pin_attempts_${user.id}', value: '0');
        await _storage.delete(key: 'pin_hash_${user.id}');
        await _storage.delete(key: 'pin_salt_${user.id}');

        state = state.copyWith(
          isLoading: false,
          hasPinSet: false,
          isLocked: false,
          failedPinAttempts: 0,
          isLockedOut: false,
        );
        return true;
      }
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Incorrect password.',
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Incorrect password. Please try again.',
      );
      return false;
    }
  }

  // ---------------------------------------------------------------------------
  // APP LIFECYCLE & BACKGROUND TIMEOUT (60 Seconds Rule)
  // ---------------------------------------------------------------------------

  @override
  void dispose() {
    _authSubscription?.cancel();
    super.dispose();
  }

  /// Called when the app moves to background.
  void onAppPaused() {
    _backgroundTimestamp = DateTime.now();
  }

  /// Called when the app resumes from background.
  /// If elapsed time > 60 seconds and a PIN is set, the app locks automatically.
  void onAppResumed() {
    if (_backgroundTimestamp != null && state.hasPinSet) {
      final elapsed = DateTime.now()
          .difference(_backgroundTimestamp!)
          .inSeconds;
      if (elapsed >= lockTimeoutSeconds) {
        state = state.copyWith(isLocked: true);
      }
    }
    _backgroundTimestamp = null;
  }

  // ---------------------------------------------------------------------------
  // TRUSTED CONTACT UPDATE
  // ---------------------------------------------------------------------------

  /// Saves the trusted contact details to sellers table in Supabase.
  Future<bool> saveTrustedContact({
    required String contactName,
    required String contactPhone,
  }) async {
    final user = state.user;
    if (user == null) return false;

    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _supabase
          .from('sellers')
          .update({
            'trusted_contact_name': contactName.trim(),
            'trusted_contact_phone': contactPhone.trim(),
          })
          .eq('id', user.id);

      state = state.copyWith(isLoading: false);
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Could not save contact. Please try again.',
      );
      return false;
    }
  }
}
