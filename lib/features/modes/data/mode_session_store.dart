import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/modes/domain/active_mode_session.dart';

class ModeSessionStore {
  ModeSessionStore._();

  static final ModeSessionStore instance = ModeSessionStore._();

  static const String _prefsKey = 'active_mode_session';

  SharedPreferences? _prefs;

  Future<void> init() async {
    if (_prefs != null) {
      return;
    }
    _prefs = await SharedPreferences.getInstance();
  }

  Future<void> save(ActiveModeSession session) async {
    await init();
    await _prefs!.setString(_prefsKey, jsonEncode(session.toJson()));
  }

  Future<ActiveModeSession?> load() async {
    await init();
    final raw = _prefs!.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Map<String, dynamic> data =
          jsonDecode(raw) as Map<String, dynamic>;
      return ActiveModeSession.fromJson(data);
    } catch (_) {
      await clear();
      return null;
    }
  }

  Future<void> clear() async {
    await init();
    await _prefs!.remove(_prefsKey);
  }
}
