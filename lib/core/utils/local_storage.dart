import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

final storage = FlutterSecureStorage();

const accessTokenKey = 'ACCESS_TOKEN';
const refreshTokenKey = 'REFRESH_TOKEN';
const onboardingCompleteKey = 'ONBOARDING_COMPLETE';
const recentSearchesKey = 'STAYLY_RECENT_SEARCHES';

Future<void> saveData(String key, String value) async {
  await storage.write(key: key, value: value);
}

Future<dynamic> readData(String key) async {
  return await storage.read(key: key);
}

Future<void> deleteData(String key) async {
  await storage.delete(key: key);
}

Future<void> saveAuthTokens({
  required String accessToken,
  required String refreshToken,
}) async {
  try {
    await saveData(accessTokenKey, accessToken);
    await saveData(refreshTokenKey, refreshToken);
  } catch (_) {
    await deleteData(accessTokenKey);
    await deleteData(refreshTokenKey);
    rethrow;
  }
}

Future<({String? accessToken, String? refreshToken})> readAuthTokens() async {
  final accessToken = await readData(accessTokenKey) as String?;
  final refreshToken = await readData(refreshTokenKey) as String?;
  return (accessToken: accessToken, refreshToken: refreshToken);
}

Future<void> deleteAuthTokens() async {
  await deleteData(accessTokenKey);
  await deleteData(refreshTokenKey);
}

Future<bool> readOnboardingComplete() async {
  final value = await readData(onboardingCompleteKey) as String?;
  return value == 'true';
}

Future<void> saveOnboardingComplete() async {
  await saveData(onboardingCompleteKey, 'true');
}

Future<List<Map<String, dynamic>>> readRecentSearches() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(recentSearchesKey);
    if (raw == null || raw.trim().isEmpty) return const [];
    final decoded = jsonDecode(raw);
    if (decoded is! List) return const [];
    return decoded
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList(growable: false);
  } catch (_) {
    return const [];
  }
}

Future<void> saveRecentSearches(List<Map<String, dynamic>> items) async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(recentSearchesKey, jsonEncode(items));
  } catch (_) {
    // Bỏ qua lỗi bộ nhớ cục bộ để không gián đoạn luồng tìm kiếm.
  }
}

Future<void> clearRecentSearchesStorage() async {
  try {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(recentSearchesKey);
  } catch (_) {
    // Bỏ qua lỗi bộ nhớ cục bộ.
  }
}
