import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:willup/app/theme/accent_palette.dart';

class AccentColorStorage {
  AccentColorStorage(this._prefs);

  static const String _key = 'accent_color_id';

  final SharedPreferences _prefs;

  AccentColorOption? loadAccentColor() {
    final id = _prefs.getString(_key);
    if (id == null) {
      return null;
    }
    for (final option in accentColorOptions) {
      if (option.id == id) {
        return option;
      }
    }
    return null;
  }

  Future<void> saveAccentColor(AccentColorOption option) {
    return _prefs.setString(_key, option.id);
  }
}

final accentColorStorageProvider = Provider<AccentColorStorage>((ref) {
  throw UnimplementedError('AccentColorStorage must be overridden in main.');
});

final accentColorInitialProvider = Provider<AccentColorOption>((ref) {
  return defaultAccentColorOption;
});

final accentColorProvider =
    NotifierProvider<AccentColorController, AccentColorOption>(
      AccentColorController.new,
    );

class AccentColorController extends Notifier<AccentColorOption> {
  late final AccentColorStorage _storage;

  @override
  AccentColorOption build() {
    _storage = ref.watch(accentColorStorageProvider);
    return ref.watch(accentColorInitialProvider);
  }

  Future<void> setAccentColor(AccentColorOption option) async {
    if (option.id == state.id) {
      return;
    }
    state = option;
    await _storage.saveAccentColor(option);
  }
}
