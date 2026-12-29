import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppStorage {
  AppStorage._();

  static final AppStorage instance = AppStorage._();
  final FlutterSecureStorage _secure = const FlutterSecureStorage();

  static const _tokenKey = 'auth_access_token';
  static const _customerKey = 'customer_profile';
  static const _locationKey = 'selected_location';
  static const _onboardingKey = 'onboarding_completed';
  static const _preferredViewKey = 'preferred_app_view';

  Future<void> saveSession({
    required String token,
    required String customerJson,
  }) async {
    await _secure.write(key: _tokenKey, value: token);
    await _secure.write(key: _customerKey, value: customerJson);
  }

  Future<String?> getToken() => _secure.read(key: _tokenKey);

  Future<String?> getCustomerJson() => _secure.read(key: _customerKey);

  Future<void> saveLocation(String json) async {
    await _secure.write(key: _locationKey, value: json);
  }

  Future<String?> getLocation() => _secure.read(key: _locationKey);

  Future<void> clearSession() async {
    await _secure.delete(key: _tokenKey);
    await _secure.delete(key: _customerKey);
  }

  Future<void> setOnboardingCompleted(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_onboardingKey, value);
  }

  Future<bool> isOnboardingCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_onboardingKey) ?? false;
  }

  Future<void> setPreferredAppView(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_preferredViewKey, value);
  }

  Future<String> getPreferredAppView() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_preferredViewKey) ?? 'customer';
  }
}
