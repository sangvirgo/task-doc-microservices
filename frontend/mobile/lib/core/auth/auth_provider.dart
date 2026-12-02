import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/auth_models.dart';
import '../models/user_model.dart';
import 'task_submission_storage.dart';
import 'token_storage.dart';

/// Authentication state
sealed class AuthState {
  const AuthState();
}

final class AuthLoading extends AuthState {
  const AuthLoading();
}

final class AuthAuthenticated extends AuthState {
  const AuthAuthenticated({required this.user, required this.accessToken});
  final UserDto user;
  final String accessToken;
}

final class AuthUnauthenticated extends AuthState {
  const AuthUnauthenticated();
}

/// Manages authentication state throughout the app.
/// On 401: clear tokens and set unauthenticated state.
/// On logout: clear tokens, redirect to login.
class AuthNotifier extends AsyncNotifier<AuthState> {
  @override
  Future<AuthState> build() async {
    final storage = ref.read(tokenStorageProvider);
    final token = await storage.getAccessToken();
    if (token == null || token.isEmpty) {
      return const AuthUnauthenticated();
    }
    // Decode user claims from token (sub, role, capabilities)
    final userOrNull = _decodeUserFromToken(token);
    if (userOrNull == null) {
      await storage.clearTokens();
      return const AuthUnauthenticated();
    }
    return AuthAuthenticated(user: userOrNull, accessToken: token);
  }

  Future<void> login(AuthTokenPair tokens, UserDto user) async {
    final storage = ref.read(tokenStorageProvider);
    await storage.saveTokens(
      accessToken: tokens.accessToken,
      refreshToken: tokens.refreshToken,
    );
    state = AsyncData(
      AuthAuthenticated(user: user, accessToken: tokens.accessToken),
    );
  }

  Future<void> logout() async {
    final storage = ref.read(tokenStorageProvider);
    final submissionStorage = ref.read(taskSubmissionStorageProvider);
    await storage.clearTokens();
    await submissionStorage.clearAll();
    state = const AsyncData(AuthUnauthenticated());
  }

  Future<void> onSessionExpired() async {
    final storage = ref.read(tokenStorageProvider);
    final submissionStorage = ref.read(taskSubmissionStorageProvider);
    await storage.clearTokens();
    await submissionStorage.clearAll();
    state = const AsyncData(AuthUnauthenticated());
  }

  /// Decodes user info from JWT payload (without signature verification).
  /// Signature is verified server-side on every request.
  UserDto? _decodeUserFromToken(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return null;
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final decoded = utf8.decode(base64Url.decode(normalized));
      final map = jsonDecode(decoded) as Map<String, dynamic>;

      final id = (map['sub'] ?? map['id'] ?? map['userId']) as String?;
      if (id == null) return null;
      final shortId = id.length > 8 ? id.substring(0, 8) : id;
      final email = map['email'] as String? ?? 'member-$shortId@c17.local';
      final role = (map['role'] ?? 'EMPLOYEE') as String;

      final capabilities = (map['capabilities'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          <String>[];

      return UserDto(
        id: id,
        email: email,
        role: role,
        isLocked: false,
        capabilities: capabilities,
        createdAt: DateTime.now(),
      );
    } catch (_) {
      return null;
    }
  }
}

final authProvider =
    AsyncNotifierProvider<AuthNotifier, AuthState>(AuthNotifier.new);

/// Convenience provider: the authenticated user or null.
final currentUserProvider = Provider<UserDto?>((ref) {
  final authState = ref.watch(authProvider).valueOrNull;
  if (authState is AuthAuthenticated) return authState.user;
  return null;
});
