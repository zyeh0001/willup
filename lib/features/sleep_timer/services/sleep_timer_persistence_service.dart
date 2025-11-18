import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/features/sleep_timer/domain/sleep_timer.dart';

/// Service for persisting and restoring active sleep timer state
class SleepTimerPersistenceService {
  SleepTimerPersistenceService._();

  static final SleepTimerPersistenceService instance =
      SleepTimerPersistenceService._();

  static const String _prefsKey = 'active_sleep_timer';

  SharedPreferences? _prefs;

  Future<void> init() async {
    if (_prefs != null) {
      return;
    }
    _prefs = await SharedPreferences.getInstance();
  }

  /// Saves the active sleep timer state to persistent storage
  Future<void> save(SleepTimer timer) async {
    await init();
    await _prefs!.setString(_prefsKey, jsonEncode(timer.toJson()));
  }

  /// Loads the active sleep timer state from persistent storage
  Future<SleepTimer?> load() async {
    await init();
    final raw = _prefs!.getString(_prefsKey);
    if (raw == null || raw.isEmpty) {
      return null;
    }
    try {
      final Map<String, dynamic> data =
          jsonDecode(raw) as Map<String, dynamic>;
      return SleepTimer.fromJson(data);
    } catch (_) {
      await clear();
      return null;
    }
  }

  /// Clears the persisted sleep timer state
  Future<void> clear() async {
    await init();
    await _prefs!.remove(_prefsKey);
  }
}
