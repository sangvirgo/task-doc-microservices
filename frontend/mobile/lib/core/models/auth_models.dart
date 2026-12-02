// lib/core/models/auth_models.dart

// Authentication domain models — typed, null-safe, no raw Map in business logic.

class LoginRequest {
  const LoginRequest({required this.email, required this.password});

  final String email;
  final String password;

  Map<String, dynamic> toJson() => {'email': email, 'password': password};
}

class RegisterRequest {
  const RegisterRequest({
    required this.email,
    required this.password,
    this.role = 'EMPLOYEE',
  });

  final String email;
  final String password;
  final String role;

  Map<String, dynamic> toJson() => {
        'email': email,
        'password': password,
        'role': role,
      };
}

class AuthTokenPair {
  const AuthTokenPair({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresInSeconds,
  });

  final String accessToken;
  final String refreshToken;
  final int expiresInSeconds;

  factory AuthTokenPair.fromJson(Map<String, dynamic> json) => AuthTokenPair(
        accessToken: json['access_token'] as String,
        refreshToken: json['refresh_token'] as String,
        expiresInSeconds: (json['expires_in_seconds'] as num).toInt(),
      );
}

class RegisterResponse {
  const RegisterResponse({
    required this.id,
    required this.email,
    required this.role,
    this.emailVerified = false,
  });

  final String id;
  final String email;
  final String role;
  final bool emailVerified;

  factory RegisterResponse.fromJson(Map<String, dynamic> json) =>
      RegisterResponse(
        id: json['id'] as String,
        email: json['email'] as String,
        role: json['role'] as String,
        emailVerified: (json['email_verified'] as bool?) ?? false,
      );
}

class VerifyEmailRequest {
  const VerifyEmailRequest({
    required this.email,
    required this.code,
  });

  final String email;
  final String code;

  Map<String, dynamic> toJson() => {
        'email': email,
        'code': code,
      };
}

class VerifyEmailResponse {
  const VerifyEmailResponse({required this.verified});

  final bool verified;

  factory VerifyEmailResponse.fromJson(Map<String, dynamic> json) =>
      VerifyEmailResponse(
        verified: (json['verified'] as bool?) ?? false,
      );
}

class ResendOtpRequest {
  const ResendOtpRequest({required this.email});

  final String email;

  Map<String, dynamic> toJson() => {'email': email};
}

class ResendOtpResponse {
  const ResendOtpResponse({required this.sent});

  final bool sent;

  factory ResendOtpResponse.fromJson(Map<String, dynamic> json) =>
      ResendOtpResponse(
        sent: (json['sent'] as bool?) ?? false,
      );
}

class LogoutRequest {
  const LogoutRequest({required this.refreshToken});

  final String refreshToken;

  Map<String, dynamic> toJson() => {'refresh_token': refreshToken};
}
