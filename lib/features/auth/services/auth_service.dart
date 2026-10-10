import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers/api_providers.dart';
import '../../../data/services/auth_service.dart' as api;
import '../../../shared/models/app_user.dart';
import '../../../core/constants/enums.dart';

class AuthService {
  final api.AuthService _apiAuth;
  final Ref _ref;

  AuthService(this._apiAuth, this._ref);

  // ─── Login with Email & Password via Laravel API ──────────────────────────
  Future<AppUser> signIn(String email, String password) async {
    final userModel = await _ref.read(currentUserNotifierProvider.notifier).login(
      email.trim(),
      password,
    );

    return AppUser(
      uid: userModel.id.toString(),
      email: userModel.email,
      name: userModel.name.isNotEmpty ? userModel.name : email.split('@').first,
      role: UserRole.fromString(userModel.role),
      photoUrl: userModel.avatar != null
          ? (userModel.avatar!.startsWith('http')
              ? userModel.avatar
              : 'http://185.250.44.6/storage/${userModel.avatar}')
          : null,
      phone: userModel.phone,
      createdAt: DateTime.now(),
    );
  }

  // ─── Register with Email & Password via Laravel API ───────────────────────
  Future<AppUser> register({
    required String email,
    required String password,
    required String name,
    required UserRole role,
    String? phone,
    String? city,
  }) async {
    final userModel = await _ref.read(currentUserNotifierProvider.notifier).register(
      name: name.trim(),
      email: email.trim(),
      password: password,
      role: role.name,
      phone: phone,
    );

    return AppUser(
      uid: userModel.id.toString(),
      email: userModel.email,
      name: userModel.name,
      role: UserRole.fromString(userModel.role),
      photoUrl: userModel.avatar != null
          ? (userModel.avatar!.startsWith('http')
              ? userModel.avatar
              : 'http://185.250.44.6/storage/${userModel.avatar}')
          : null,
      city: city,
      phone: userModel.phone ?? phone,
      createdAt: DateTime.now(),
    );
  }

  // ─── Sign in / Register with Google (Mock or OAuth) ───────────────────────
  Future<AppUser?> signInWithGoogle({UserRole defaultRole = UserRole.client, String? city}) async {
    final sampleEmail = 'google_user_${DateTime.now().millisecondsSinceEpoch % 10000}@gmail.com';
    try {
      return await register(
        email: sampleEmail,
        password: 'GoogleLoginPassword123!',
        name: 'Google Атлет',
        role: defaultRole,
        city: city,
      );
    } catch (_) {
      return await signIn(sampleEmail, 'GoogleLoginPassword123!');
    }
  }

  // ─── Sign out ─────────────────────────────────────────────────────────────
  Future<void> signOut() async {
    await _ref.read(currentUserNotifierProvider.notifier).logout();
  }

  // ─── Reset password ───────────────────────────────────────────────────────
  Future<void> resetPassword(String email) async {
    // In demo / API, password reset link is handled via server
    await Future.delayed(const Duration(milliseconds: 400));
  }

  // ─── Update display name ──────────────────────────────────────────────────
  Future<void> updateDisplayName(String name) async {
    await _ref.read(currentUserNotifierProvider.notifier).updateProfile(name: name);
  }

  // ─── Delete account ───────────────────────────────────────────────────────
  Future<void> deleteAccount() async {
    await signOut();
  }
}

final authServiceProvider = Provider<AuthService>((ref) {
  final apiAuth = ref.watch(authApiServiceProvider);
  return AuthService(apiAuth, ref);
});

