final class AccountSession {
  const AccountSession({
    required this.id,
    required this.deviceName,
    required this.createdAt,
    required this.lastUsedAt,
    required this.expiresAt,
    required this.isCurrent,
  });

  final String id, deviceName;
  final DateTime createdAt, lastUsedAt, expiresAt;
  final bool isCurrent;

  String get displayName => deviceName.isEmpty ? 'Unknown device' : deviceName;

  factory AccountSession.fromJson(Map<String, dynamic> json) => AccountSession(
    id: json['id'] as String,
    deviceName: (json['deviceName'] as String?)?.trim() ?? '',
    createdAt: DateTime.parse(json['createdAt'] as String),
    lastUsedAt: DateTime.parse(json['lastUsedAt'] as String),
    expiresAt: DateTime.parse(json['expiresAt'] as String),
    isCurrent: json['isCurrent'] as bool,
  );
}
