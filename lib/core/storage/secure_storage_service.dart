// lib/core/storage/secure_storage_service.dart

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import '../constants/app_constants.dart';

class SecureStorageService {
  SecureStorageService._();
  static final SecureStorageService instance = SecureStorageService._();

  // Android: uses EncryptedSharedPreferences, NOT plain SharedPreferences
  static const _storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(accessibility: KeychainAccessibility.first_unlock),
  );

  Future<void> saveToken(String token) =>
      _storage.write(key: AppConstants.tokenKey, value: token);

  Future<String?> getToken() =>
      _storage.read(key: AppConstants.tokenKey);

  Future<void> saveTokenExpiry(DateTime expiry) =>
      _storage.write(key: AppConstants.tokenExpiryKey, value: expiry.toIso8601String());

  Future<DateTime?> getTokenExpiry() async {
    final val = await _storage.read(key: AppConstants.tokenExpiryKey);
    if (val == null) return null;
    return DateTime.tryParse(val);
  }

  Future<void> saveUser(String userJson) =>
      _storage.write(key: AppConstants.userKey, value: userJson);

  Future<String?> getUser() =>
      _storage.read(key: AppConstants.userKey);

  Future<void> clearAll() => _storage.deleteAll();
}
