enum AppRole {
  student,
  instructor,
  admin;

  static AppRole parse(Object? value) => values.firstWhere(
    (role) => role.name == value,
    orElse: () => throw const FormatException('Unknown account role'),
  );
}

final class AuthUser {
  const AuthUser({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
  });
  final String id, name, email;
  final AppRole role;
  final bool isActive;

  factory AuthUser.fromJson(Map<String, dynamic> json) => AuthUser(
    id: json['id'] as String,
    name: json['name'] as String,
    email: json['email'] as String,
    role: AppRole.parse(json['role']),
    isActive: json['isActive'] as bool,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'email': email,
    'role': role.name,
    'isActive': isActive,
  };
}

final class AuthSession {
  const AuthSession({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresAt,
    required this.sessionId,
  });
  final AuthUser user;
  final String accessToken, refreshToken, sessionId;
  final DateTime accessTokenExpiresAt;

  factory AuthSession.fromJson(Map<String, dynamic> json) => AuthSession(
    user: AuthUser.fromJson(Map<String, dynamic>.from(json['user'] as Map)),
    accessToken: json['accessToken'] as String,
    refreshToken: json['refreshToken'] as String,
    sessionId: json['sessionId'] as String,
    accessTokenExpiresAt: DateTime.parse(
      json['accessTokenExpiresAt'] as String,
    ),
  );

  AuthSession withUser(AuthUser value) => AuthSession(
    user: value,
    accessToken: accessToken,
    refreshToken: refreshToken,
    accessTokenExpiresAt: accessTokenExpiresAt,
    sessionId: sessionId,
  );

  AuthSession withTokenPair(Map<String, dynamic> json) =>
      AuthSession.fromJson({'user': user.toJson(), ...json});

  Map<String, dynamic> toJson() => {
    'user': user.toJson(),
    'accessToken': accessToken,
    'refreshToken': refreshToken,
    'sessionId': sessionId,
    'accessTokenExpiresAt': accessTokenExpiresAt.toIso8601String(),
  };
}
