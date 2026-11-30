import 'auth_repository.dart';

/// One guard for every app route, including deep links to business data.
String? guardedLocation(AuthState auth, String path) {
  if (auth.isLoading) return path == '/loading' ? null : '/loading';
  if (!auth.hasCompletedOnboarding) {
    return path == '/onboarding' ? null : '/onboarding';
  }
  if (!auth.isAuthenticated) return path == '/login' ? null : '/login';
  if (!auth.hasPinSet) return path == '/pin-setup' ? null : '/pin-setup';
  if (auth.isLocked || auth.isLockedOut) {
    return path == '/pin-entry' ? null : '/pin-entry';
  }
  if ([
    '/loading',
    '/login',
    '/onboarding',
    '/pin-entry',
    '/pin-setup',
  ].contains(path)) {
    return '/home';
  }
  return null;
}
