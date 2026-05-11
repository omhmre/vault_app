import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'settings_provider.g.dart';

class AppSettings {
  final String apiUrl;
  final String wsUrl;

  AppSettings({
    required this.apiUrl,
    required this.wsUrl,
  });

  AppSettings copyWith({
    String? apiUrl,
    String? wsUrl,
  }) {
    return AppSettings(
      apiUrl: apiUrl ?? this.apiUrl,
      wsUrl: wsUrl ?? this.wsUrl,
    );
  }
}

@riverpod
class Settings extends _$Settings {
  static const _apiUrlKey = 'api_url';
  static const _defaultApiUrl = 'https://vault-app-5hex.onrender.com/api';

  @override
  AppSettings build() {
    // Valor inicial por defecto mientras se carga SharedPreferences
    _loadSettings();
    return AppSettings(
      apiUrl: _defaultApiUrl,
      wsUrl: _deriveWsUrl(_defaultApiUrl),
    );
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final apiUrl = prefs.getString(_apiUrlKey) ?? _defaultApiUrl;
    state = AppSettings(
      apiUrl: apiUrl,
      wsUrl: _deriveWsUrl(apiUrl),
    );
  }

  Future<void> updateApiUrl(String newUrl) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_apiUrlKey, newUrl);
    state = state.copyWith(
      apiUrl: newUrl,
      wsUrl: _deriveWsUrl(newUrl),
    );
  }

  Future<void> resetToDefault() async {
    await updateApiUrl(_defaultApiUrl);
  }

  String _deriveWsUrl(String apiUrl) {
    // Si la API es http://.../api -> ws://.../ws
    // Si es https://.../api -> wss://.../ws
    String ws = apiUrl.replaceAll('/api', '/ws');
    if (ws.startsWith('https')) {
      ws = ws.replaceFirst('https', 'wss');
    } else if (ws.startsWith('http')) {
      ws = ws.replaceFirst('http', 'ws');
    }
    return ws;
  }
}
