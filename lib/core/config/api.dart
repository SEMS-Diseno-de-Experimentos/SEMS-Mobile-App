import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// URL base del backend de SEMS.
///
/// Se fija al compilar con `--dart-define=API_URL=...` (o
/// `--dart-define-from-file=.env` en desarrollo). Por defecto apunta a
/// produccion: antes caia en localhost, y un APK instalado en un telefono real
/// no tenia a que conectarse.
const String kApiBaseUrl = String.fromEnvironment(
  'API_URL',
  defaultValue: 'https://sems-backend-diseno.onrender.com',
);

// ─── Token Storage ────────────────────────────────────────────────────────────
const _storage = FlutterSecureStorage();
const _tokenKey = 'sems-token';

class TokenStore {
  static String? _cachedToken;

  static Future<String?> get() async {
    if (_cachedToken != null && _cachedToken!.isNotEmpty) return _cachedToken;
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedToken = prefs.getString(_tokenKey);
      if (_cachedToken != null && _cachedToken!.isNotEmpty) return _cachedToken;
    } catch (_) {}
    try {
      _cachedToken = await _storage.read(key: _tokenKey);
      return _cachedToken;
    } catch (_) {
      return _cachedToken;
    }
  }

  static Future<void> set(String token) async {
    _cachedToken = token;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_tokenKey, token);
    } catch (_) {}
    try {
      await _storage.write(key: _tokenKey, value: token);
    } catch (_) {}
  }

  static Future<void> clear() async {
    _cachedToken = null;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_tokenKey);
    } catch (_) {}
    try {
      await _storage.delete(key: _tokenKey);
    } catch (_) {}
  }
}

// ─── Dio Instance ─────────────────────────────────────────────────────────────
final Dio api = _createDio();

Dio _createDio() {
  final dio = Dio(BaseOptions(
    baseUrl: kApiBaseUrl,
    contentType: 'application/json',
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 10),
  ));

  // Attach JWT token and ensure fresh baseUrl to every request.
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: (options, handler) async {
      options.baseUrl = kApiBaseUrl;
      final token = await TokenStore.get();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
      // El backend responde los errores en el idioma que pide el cliente; se
      // usa el mismo que eligio la persona en la app (espanol por defecto).
      final prefs = await SharedPreferences.getInstance();
      options.headers['Accept-Language'] = prefs.getString('sems-lang') == 'en' ? 'en-US' : 'es-419';
      handler.next(options);
    },
    onError: (error, handler) {
      if (error.response?.statusCode == 401) {
        TokenStore.clear();
      }
      handler.next(error);
    },
  ));

  return dio;
}
