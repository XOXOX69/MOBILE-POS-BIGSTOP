class User {
  final int id;
  final String email;
  final String? name;
  final String role;
  final DateTime? createdAt;

  User({
    required this.id,
    required this.email,
    this.name,
    required this.role,
    this.createdAt,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int,
      email: json['email'] as String,
      name: json['name'] as String?,
      role: json['role'] as String? ?? 'CASHIER',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'role': role,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  bool get isAdmin => role == 'ADMIN';
  bool get isCashier => role == 'CASHIER';

  String get displayName => name ?? email.split('@').first;

  @override
  String toString() => 'User(id: $id, email: $email, role: $role)';
}


class AuthResponse {
  final String accessToken;
  final User user;

  AuthResponse({
    required this.accessToken,
    required this.user,
  });

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken: json['access_token'] as String,
      user: User.fromJson(json['user'] as Map<String, dynamic>),
    );
  }
}
