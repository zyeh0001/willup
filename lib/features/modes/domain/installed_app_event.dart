import 'installed_app.dart';

enum AppInventoryEventType { added, updated, removed }

class AppInventoryEvent {
  const AppInventoryEvent({
    required this.type,
    required this.packageName,
    this.app,
  });

  factory AppInventoryEvent.fromJson(Map<String, dynamic> json) {
    final String rawType = json['event'] as String? ?? 'updated';
    final AppInventoryEventType type;
    switch (rawType) {
      case 'added':
        type = AppInventoryEventType.added;
        break;
      case 'removed':
        type = AppInventoryEventType.removed;
        break;
      default:
        type = AppInventoryEventType.updated;
    }
    return AppInventoryEvent(
      type: type,
      packageName: json['packageName'] as String? ?? '',
      app: json['app'] == null
          ? null
          : InstalledApp.fromJson(
              Map<String, dynamic>.from(json['app'] as Map),
            ),
    );
  }

  final AppInventoryEventType type;
  final String packageName;
  final InstalledApp? app;
}
