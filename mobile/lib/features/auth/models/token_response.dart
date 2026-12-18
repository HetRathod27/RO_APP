import 'user_model.dart';

class TokenResponse {
  final String accessToken;
  final String refreshToken;
  final int expiresIn;
  final UserModel user;

  TokenResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.expiresIn,
    required this.user,
  });

  factory TokenResponse.fromJson(Map<String, dynamic> json) {
    return TokenResponse(
      accessToken: json['accessToken']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString() ?? '',
      expiresIn: json['expiresIn'] is int ? json['expiresIn'] : 900,
      user: UserModel.fromJson(json['user'] ?? {}),
    );
  }
}

