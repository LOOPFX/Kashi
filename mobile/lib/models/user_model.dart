class User {
  final String id;
  final String username;
  final String phoneNumber;
  final bool phoneVerified;
  final bool biometricEnabled;
  final bool voiceAuthEnabled;
  final bool accessibilityEnabled;

  User({
    required this.id,
    required this.username,
    required this.phoneNumber,
    this.phoneVerified = false,
    this.biometricEnabled = false,
    this.voiceAuthEnabled = false,
    this.accessibilityEnabled = true,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'],
      username: json['username'],
      phoneNumber: json['phoneNumber'],
      phoneVerified: json['phoneVerified'] ?? false,
      biometricEnabled: json['biometricEnabled'] ?? false,
      voiceAuthEnabled: json['voiceAuthEnabled'] ?? false,
      accessibilityEnabled: json['accessibilityEnabled'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'phoneNumber': phoneNumber,
      'phoneVerified': phoneVerified,
      'biometricEnabled': biometricEnabled,
      'voiceAuthEnabled': voiceAuthEnabled,
      'accessibilityEnabled': accessibilityEnabled,
    };
  }
}
