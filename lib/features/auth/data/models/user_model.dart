import 'dart:convert';

class UserModel {
  final String id;
  final String email;
  final String token;
  final DateTime tokenExpiry;

  const UserModel({
    required this.id,
    required this.email,
    required this.token,
    required this.tokenExpiry,
  });

  // Returns true when the stored token has passed its expiry time.
  bool get isTokenExpired => DateTime.now().isAfter(tokenExpiry);

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      email: json['email'] as String? ?? '',
      token: json['token'] as String? ?? '',
      tokenExpiry: json['tokenExpiry'] != null
          ? DateTime.parse(json['tokenExpiry'] as String)
          : DateTime.now().add(const Duration(hours: 24)),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'email': email,
        'token': token,
        'tokenExpiry': tokenExpiry.toIso8601String(),
      };

  String toJsonString() => jsonEncode(toJson());

  factory UserModel.fromJsonString(String jsonStr) =>
      UserModel.fromJson(jsonDecode(jsonStr) as Map<String, dynamic>);

  UserModel copyWith({
    String? id,
    String? email,
    String? token,
    DateTime? tokenExpiry,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      token: token ?? this.token,
      tokenExpiry: tokenExpiry ?? this.tokenExpiry,
    );
  }
}
