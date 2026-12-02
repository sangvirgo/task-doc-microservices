// lib/core/models/user_model.dart

/// User domain model. Mirrors UserDto from the backend.
class UserDto {
  const UserDto({
    required this.id,
    required this.email,
    required this.role,
    required this.isLocked,
    required this.capabilities,
    required this.createdAt,
  });

  final String id;
  final String email;
  final String role; // 'ADMIN' | 'EMPLOYEE'
  final bool isLocked;
  final List<String> capabilities;
  final DateTime createdAt;

  bool get isAdmin => role == 'ADMIN';
  bool get isEmployee => role == 'EMPLOYEE';

  factory UserDto.fromJson(Map<String, dynamic> json) => UserDto(
        id: json['id'] as String,
        email: json['email'] as String,
        role: json['role'] as String,
        isLocked: (json['is_locked'] as bool?) ??
            ((json['locked_at'] as String?) != null),
        capabilities: (json['capabilities'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        createdAt: DateTime.parse(json['created_at'] as String),
      );

  factory UserDto.fromDirectoryJson(Map<String, dynamic> json) => UserDto(
        id: json['id'] as String,
        email: json['email'] as String,
        role: 'EMPLOYEE',
        isLocked: false,
        capabilities: const [],
        createdAt: DateTime.now(),
      );

  String get displayName => email.split('@').first;

  String get initials {
    if (displayName.isEmpty) return '?';
    final parts = displayName.split('.');
    if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return displayName
        .substring(0, displayName.length.clamp(0, 2))
        .toUpperCase();
  }
}
