import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart' hide AuthState;
import 'package:splitz/core/services/push_notification_service.dart';
import 'package:splitz/core/services/supabase_service.dart';
import 'package:splitz/features/auth/presentation/controllers/auth_state.dart';

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState.unauthenticated();

  Future<void> initializeSession() async {
    final session = SupabaseService.client.auth.currentSession;
    if (session != null) {
      final user = session.user;

      // Fetch username
      try {
        final profile = await SupabaseService.client
            .from('profiles')
            .select('username, splitz_id')
            .eq('id', user.id)
            .maybeSingle();

        state = state.copyWith(
          isInitializing: false,
          isAuthenticated: true,
          email: user.email,
          userId: user.id,
          username: profile?['username'] as String?,
          splitzId: profile?['splitz_id'] as String?,
        );
        await _syncPushToken();
      } catch (e) {
        state = state.copyWith(
          isInitializing: false,
          isAuthenticated: true,
          email: user.email,
          userId: user.id,
        );
        await _syncPushToken();
      }
    } else {
      state = state.copyWith(isInitializing: false);
    }
  }

  Future<void> login({required String email, required String password}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      final response = await SupabaseService.client.auth.signInWithPassword(
        email: email.trim(),
        password: password.trim(),
      );

      final user = response.user;
      if (user != null) {
        final profile = await SupabaseService.client
            .from('profiles')
            .select('username, splitz_id')
            .eq('id', user.id)
            .maybeSingle();

        state = state.copyWith(
          isLoading: false,
          isAuthenticated: true,
          email: user.email,
          userId: user.id,
          username: profile?['username'] as String?,
          splitzId: profile?['splitz_id'] as String?,
        );
        await _syncPushToken();
      }
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Terjadi kesalahan saat login: $e',
      );
    }
  }

  Future<void> register({
    required String email,
    required String password,
    required String username,
  }) async {
    state = state.copyWith(isLoading: true, clearError: true);

    // Validate username (only alphanumeric and underscore)
    final usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
    if (!usernameRegex.hasMatch(username)) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Username hanya boleh huruf, angka, dan underscore (_).',
      );
      return;
    }

    if (username.length < 3) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Username minimal 3 karakter.',
      );
      return;
    }

    try {
      final response = await SupabaseService.client.auth.signUp(
        email: email.trim(),
        password: password.trim(),
        data: {'username': username},
      );

      final user = response.user;
      if (user != null) {
        // Profil sekarang ditangani oleh Database Trigger di Supabase.

        state = state.copyWith(
          isLoading: false,
          isAuthenticated: response.session != null,
          email: user.email,
          userId: user.id,
          username: username,
          errorMessage: response.session == null
              ? 'Silakan periksa email Anda untuk verifikasi akun.'
              : null,
        );
        if (response.session != null) {
          await _syncPushToken();
        }
      }
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Terjadi kesalahan saat registrasi: $e',
      );
    }
  }

  Future<void> logout() async {
    await _removePushToken();
    await SupabaseService.client.auth.signOut();
    state = const AuthState.unauthenticated().copyWith(isInitializing: false);
  }

  Future<void> sendPasswordResetOtp(String email) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await SupabaseService.client.auth.resetPasswordForEmail(email.trim());
      state = state.copyWith(isLoading: false);
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      throw Exception(e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Terjadi kesalahan saat mengirim OTP',
      );
      throw Exception('Terjadi kesalahan saat mengirim OTP');
    }
  }

  Future<void> verifyOtpAndResetPassword(
    String email,
    String token,
    String newPassword,
  ) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final response = await SupabaseService.client.auth.verifyOTP(
        email: email.trim(),
        token: token.trim(),
        type: OtpType.recovery,
      );

      if (response.session != null) {
        await SupabaseService.client.auth.updateUser(
          UserAttributes(password: newPassword),
        );
        state = state.copyWith(isLoading: false);
      } else {
        throw const AuthException(
          'Gagal memverifikasi OTP atau sesi tidak valid.',
        );
      }
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      throw Exception(e.message);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Terjadi kesalahan saat mereset password',
      );
      throw Exception('Terjadi kesalahan saat mereset password');
    }
  }

  Future<void> updateProfile(String? newUsername, String? newEmail) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final userId = state.userId;
      if (userId == null) throw Exception("User tidak terautentikasi.");

      // Update email if changed
      if (newEmail != null && newEmail.isNotEmpty && newEmail != state.email) {
        await SupabaseService.client.auth.updateUser(
          UserAttributes(email: newEmail.trim()),
        );
      }

      // Update username if changed
      if (newUsername != null &&
          newUsername.isNotEmpty &&
          newUsername != state.username) {
        final usernameRegex = RegExp(r'^[a-zA-Z0-9_]+$');
        if (!usernameRegex.hasMatch(newUsername)) {
          throw Exception(
            "Username hanya boleh berisi huruf, angka, dan underscore.",
          );
        }

        await SupabaseService.client
            .from('profiles')
            .update({'username': newUsername})
            .eq('id', userId);

        state = state.copyWith(username: newUsername);
      }

      state = state.copyWith(isLoading: false);
    } on AuthException catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.message);
      throw Exception(e.message);
    } catch (e) {
      state = state.copyWith(isLoading: false, errorMessage: e.toString());
      throw Exception(e.toString());
    }
  }

  Future<void> deleteAccount() async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await _removePushToken();
      await SupabaseService.client.rpc('delete_user');
      await SupabaseService.client.auth.signOut();
      state = const AuthState.unauthenticated().copyWith(isInitializing: false);
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Gagal menghapus akun: $e',
      );
      throw Exception('Gagal menghapus akun: $e');
    }
  }

  Future<void> _syncPushToken() async {
    if (!kIsWeb) {
      await PushNotificationService().saveTokenForCurrentUser();
    }
  }

  Future<void> _removePushToken() async {
    if (!kIsWeb) {
      await PushNotificationService().removeToken();
    }
  }
}
