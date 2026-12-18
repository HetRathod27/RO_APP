import '../../../core/constants/api_endpoints.dart';
import '../../../core/network/api_client.dart';
import '../../../core/storage/secure_storage_service.dart';
import '../models/token_response.dart';
import '../models/user_model.dart';
import '../models/business_model.dart';

class AuthRepository {
  final ApiClient apiClient;

  AuthRepository({required this.apiClient});

  Future<TokenResponse> login({
    required String email,
    required String password,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.login,
      data: {'email': email.trim().toLowerCase(), 'password': password},
    );
    final tokenResponse = TokenResponse.fromJson(response);
    await _persistSession(tokenResponse);
    return tokenResponse;
  }

  Future<TokenResponse> register({
    required String name,
    required String email,
    required String password,
    required String businessName,
  }) async {
    final response = await apiClient.post(
      ApiEndpoints.register,
      data: {
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': password,
        'businessName': businessName.trim(),
      },
    );
    final tokenResponse = TokenResponse.fromJson(response);
    await _persistSession(tokenResponse);
    return tokenResponse;
  }

  Future<void> logout() async {
    try {
      final refreshToken = await StorageService.getRefreshToken();
      if (refreshToken != null) {
        await apiClient.post(
          ApiEndpoints.logout,
          data: {'refreshToken': refreshToken},
        );
      }
    } finally {
      apiClient.resetSession();
      await StorageService.clearSession();
    }
  }

  Future<UserModel> getProfile() async {
    final response = await apiClient.get(ApiEndpoints.me);
    return UserModel.fromJson(response);
  }

  Future<UserModel> updateProfile({
    String? name,
    String? currentPassword,
    String? newPassword,
  }) async {
    final response = await apiClient.patch(
      ApiEndpoints.me,
      data: {
        if (name != null) 'name': name.trim(),
        if (currentPassword != null) 'currentPassword': currentPassword,
        if (newPassword != null) 'newPassword': newPassword,
      },
    );
    return UserModel.fromJson(response);
  }

  Future<BusinessModel> getCurrentBusiness() async {
    final response = await apiClient.get(ApiEndpoints.currentBusiness);
    return BusinessModel.fromJson(response);
  }

  Future<BusinessModel> updateBusiness({String? name, String? phone}) async {
    final response = await apiClient.patch(
      ApiEndpoints.currentBusiness,
      data: {
        if (name != null) 'name': name.trim(),
        if (phone != null) 'phone': phone.trim(),
      },
    );
    return BusinessModel.fromJson(response);
  }

  Future<void> _persistSession(TokenResponse tokenResponse) async {
    apiClient.resetSession();
    await StorageService.saveTokens(
      accessToken: tokenResponse.accessToken,
      refreshToken: tokenResponse.refreshToken,
    );
    await StorageService.saveUserProfile(
      id: tokenResponse.user.id,
      name: tokenResponse.user.name,
      email: tokenResponse.user.email,
      role: tokenResponse.user.role,
      businessId: tokenResponse.user.businessId,
      businessName: tokenResponse.user.businessName,
    );
  }
}
