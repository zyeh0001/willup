import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Provider to track screens with unsaved changes.
/// Used to guard against accidental navigation via bottom tab bar.
final unsavedChangesProvider =
    NotifierProvider<UnsavedChangesNotifier, Set<String>>(
      UnsavedChangesNotifier.new,
    );

class UnsavedChangesNotifier extends Notifier<Set<String>> {
  @override
  Set<String> build() => {};

  /// Register a route as having unsaved changes
  void markUnsaved(String routeKey) {
    if (!state.contains(routeKey)) {
      state = {...state, routeKey};
    }
  }

  /// Clear unsaved changes for a route (e.g., after save or discard)
  void markSaved(String routeKey) {
    if (state.contains(routeKey)) {
      state = {...state}..remove(routeKey);
    }
  }

  /// Check if any screen has unsaved changes
  bool get hasUnsavedChanges => state.isNotEmpty;

  /// Clear all unsaved changes
  void clearAll() {
    state = {};
  }
}
