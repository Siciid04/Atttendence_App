import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseService {
  static SupabaseClient? _client;
  static const _keyUrl = 'supabase_url';
  static const _keyAnonKey = 'supabase_anon_key';

  static String? _effectiveUrl;
  static String? _effectiveAnonKey;

  /// Your real Supabase config (default fallback)
  static const String _defaultUrl = 'https://xiyoygcgvqajqdunckmi.supabase.co';

  static const String _defaultAnonKey =
      'sb_publishable_CfulJkxc0Zq4N7Gf60_DvA_2Ov70Oy1';

  static Future<void> initialize() async {
    try {
      await dotenv.load(fileName: ".env");
    } catch (_) {
      // .env missing or invalid - ignore
    }

    try {
      // Prefer in-app saved config, then .env, then hardcoded defaults
      final prefs = await SharedPreferences.getInstance();

      String? url = prefs.getString(_keyUrl)?.trim();
      String? anonKey = prefs.getString(_keyAnonKey)?.trim();

      if (url == null || url.isEmpty || anonKey == null || anonKey.isEmpty) {
        url = dotenv.env['SUPABASE_URL']?.trim();
        anonKey = dotenv.env['SUPABASE_ANON_KEY']?.trim();
      }

      url ??= _defaultUrl;
      anonKey ??= _defaultAnonKey;

      _effectiveUrl = url;
      _effectiveAnonKey = anonKey;

      await Supabase.initialize(url: url, anonKey: anonKey);

      _client = Supabase.instance.client;
    } catch (_) {
      // Init failed (e.g. invalid config, network); app can still show setup screen
      _effectiveUrl = null;
      _effectiveAnonKey = null;
      _client = null;
    }
  }

  /// True if real Supabase URL and key are set
  static bool get isConfigured {
    return _effectiveUrl != null &&
        _effectiveUrl!.isNotEmpty &&
        _effectiveAnonKey != null &&
        _effectiveAnonKey!.isNotEmpty;
  }

  /// Save Supabase URL and anon key (from in-app config). Restart app to apply.
  static Future<bool> saveSupabaseConfig(String url, String anonKey) async {
    final u = url.trim();
    final k = anonKey.trim();

    if (u.isEmpty || k.isEmpty) {
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyUrl, u);
    await prefs.setString(_keyAnonKey, k);
    return true;
  }

  /// Return saved config for the config dialog (url, anonKey).
  static Future<({String url, String anonKey})> getSavedConfig() async {
    final prefs = await SharedPreferences.getInstance();
    return (
      url: prefs.getString(_keyUrl) ?? _defaultUrl,
      anonKey: prefs.getString(_keyAnonKey) ?? _defaultAnonKey,
    );
  }

  static SupabaseClient get client {
    if (_client == null) {
      throw Exception('Supabase not initialized. Call initialize() first.');
    }
    return _client!;
  }

  static User? get currentUser => client.auth.currentUser;

  static String? get currentUserId => currentUser?.id;

  static Stream<AuthState> get authStateChanges =>
      client.auth.onAuthStateChange;
}
