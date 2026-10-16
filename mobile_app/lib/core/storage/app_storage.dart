import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../constants/app_constants.dart';

class AppStorage {
  static const _secureStorage = FlutterSecureStorage();

  static Future<String?> readToken() async {
    return _secureStorage.read(key: kAuthTokenStorageKey);
  }

  static Future<void> writeToken(String token) async {
    await _secureStorage.write(key: kAuthTokenStorageKey, value: token);
  }

  static Future<void> clearToken() async {
    await _secureStorage.delete(key: kAuthTokenStorageKey);
  }

  static Future<String> readOrCreateGuestCartId() async {
    final prefs = await SharedPreferences.getInstance();
    String? guestId = prefs.getString(kGuestCartStorageKey);
    if (guestId == null || guestId.isEmpty) {
      guestId = const Uuid().v4();
      await prefs.setString(kGuestCartStorageKey, guestId);
    }
    return guestId;
  }

  static Future<void> clearGuestCartId() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(kGuestCartStorageKey);
  }

  static Future<void> clearSession() async {
    await clearToken();
  }
}
