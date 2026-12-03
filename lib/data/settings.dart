// Preferencias guardadas en el teléfono: tema (claro/oscuro), dirección del
// servidor y si se usa el modo demo.
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppSettings extends ChangeNotifier {
  AppSettings._();
  static final instance = AppSettings._();

  static const _themeKey = 'theme_mode';
  static const _serverKey = 'server_url';
  static const _demoKey = 'demo_mode';

  // Se puede fijar al compilar:
  //   flutter run --dart-define=PB_URL=http://192.168.1.50:8090
  static const _defaultFromBuild = String.fromEnvironment('PB_URL');

  ThemeMode themeMode = ThemeMode.system;
  String serverUrl = defaultServerUrl;
  bool demoMode = false;

  // El emulador de Android ve la computadora en 10.0.2.2.
  static String get defaultServerUrl {
    if (_defaultFromBuild.isNotEmpty) return _defaultFromBuild;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2:8090';
    }
    return 'http://127.0.0.1:8090';
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    themeMode = ThemeMode.values.firstWhere(
      (m) => m.name == prefs.getString(_themeKey),
      orElse: () => ThemeMode.system,
    );
    serverUrl = prefs.getString(_serverKey) ?? defaultServerUrl;
    demoMode = prefs.getBool(_demoKey) ?? false;
    notifyListeners();
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
  }

  Future<void> setServerUrl(String url) async {
    var clean = url.trim();
    if (clean.endsWith('/')) clean = clean.substring(0, clean.length - 1);
    if (!clean.startsWith('http')) clean = 'http://$clean';
    serverUrl = clean;
    notifyListeners();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_serverKey, clean);
  }

  Future<void> setDemoMode(bool value) async {
    demoMode = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_demoKey, value);
  }
}
