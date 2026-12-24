import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StorageService {
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(resetOnError: true),
  );
  static String? _cachedAccessToken;
  static int _sessionVersion = 0;
  static String? _cachedLanguage;

  static const _keyAccessToken = 'auth_access_token';
  static const _keyRefreshToken = 'auth_refresh_token';
  static const _keyUserId = 'auth_user_id';
  static const _keyUserName = 'auth_user_name';
  static const _keyUserEmail = 'auth_user_email';
  static const _keyUserRole = 'auth_user_role';
  static const _keyBusinessId = 'auth_business_id';
  static const _keyBusinessName = 'auth_business_name';
  static const _keyApiBaseUrl = 'config_api_base_url';
  static const _keyLanguage = 'config_language';

  // Secure Token methods
  static Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    final version = ++_sessionVersion;
    _cachedAccessToken = null;
    await _storage.write(key: _keyAccessToken, value: accessToken);
    await _storage.write(key: _keyRefreshToken, value: refreshToken);
    if (_sessionVersion == version) _cachedAccessToken = accessToken;
  }

  static Future<String?> getAccessToken() async {
    final cached = _cachedAccessToken;
    if (cached != null) return cached;
    final version = _sessionVersion;
    final stored = await _storage.read(key: _keyAccessToken);
    if (version != _sessionVersion) return _cachedAccessToken;
    _cachedAccessToken = stored;
    return stored;
  }

  static Future<String?> getRefreshToken() async {
    return await _storage.read(key: _keyRefreshToken);
  }

  static Future<void> saveUserProfile({
    required String id,
    required String name,
    required String email,
    required String role,
    required String businessId,
    required String businessName,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUserId, id);
    await prefs.setString(_keyUserName, name);
    await prefs.setString(_keyUserEmail, email);
    await prefs.setString(_keyUserRole, role);
    await prefs.setString(_keyBusinessId, businessId);
    await prefs.setString(_keyBusinessName, businessName);
  }

  static Future<void> updateBusinessName(String businessId, String name) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_keyBusinessId) == businessId) {
      await prefs.setString(_keyBusinessName, name);
    }
  }

  static Future<Map<String, String?>> getUserProfile() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'id': prefs.getString(_keyUserId),
      'name': prefs.getString(_keyUserName),
      'email': prefs.getString(_keyUserEmail),
      'role': prefs.getString(_keyUserRole),
      'businessId': prefs.getString(_keyBusinessId),
      'businessName': prefs.getString(_keyBusinessName),
    };
  }

  static Future<String?> getUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyUserRole);
  }

  static Future<String?> getLanguage() async {
    final cached = _cachedLanguage;
    if (cached != null) return cached;
    final prefs = await SharedPreferences.getInstance();
    final lang = prefs.getString(_keyLanguage) ?? 'en';
    return _cachedLanguage ??= lang;
  }

  static Future<void> setLanguage(String lang) async {
    _cachedLanguage = lang;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyLanguage, lang);
  }

  static Future<String?> getCustomBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyApiBaseUrl);
  }

  static Future<void> setCustomBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyApiBaseUrl, url);
  }

  static Future<void> clearSession() async {
    _sessionVersion++;
    _cachedAccessToken = null;
    await _storage.delete(key: _keyAccessToken);
    await _storage.delete(key: _keyRefreshToken);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_keyUserId);
    await prefs.remove(_keyUserName);
    await prefs.remove(_keyUserEmail);
    await prefs.remove(_keyUserRole);
    await prefs.remove(_keyBusinessId);
    await prefs.remove(_keyBusinessName);
  }
}
