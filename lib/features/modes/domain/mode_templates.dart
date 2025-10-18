import 'package:willup/features/modes/domain/app_blocker_settings.dart';
import 'package:willup/features/modes/domain/blocked_target.dart';
import 'package:willup/features/modes/domain/default_block_targets.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/modes/domain/permission_snapshot.dart';

class ModeTemplateDefinition {
  const ModeTemplateDefinition({
    required this.type,
    required this.defaultName,
    required this.duration,
    required this.whiteNoise,
    required this.appBlocker,
    required this.doNotDisturb,
    required this.strictMode,
  });

  final ModeType type;
  final String defaultName;
  final Duration duration;
  final bool whiteNoise;
  final AppBlockerSettings appBlocker;
  final bool doNotDisturb;
  final bool strictMode;

  Mode build({bool isBuiltIn = false}) {
    return Mode.create(
      name: defaultName,
      type: type,
      duration: duration,
      whiteNoise: whiteNoise,
      appBlocker: _freshAppBlockerSettings(),
      doNotDisturb: doNotDisturb,
      strictMode: strictMode,
      schedule: ModeSchedule.disabled(),
      isBuiltIn: isBuiltIn,
    );
  }

  Mode applyTo(Mode base) {
    return base.copyWith(
      name: defaultName,
      type: type,
      duration: duration,
      whiteNoise: whiteNoise,
      appBlocker: _freshAppBlockerSettings(),
      doNotDisturb: doNotDisturb,
      strictMode: strictMode,
      schedule: ModeSchedule.disabled(),
    );
  }

  AppBlockerSettings _freshAppBlockerSettings() {
    return appBlocker.copyWith(
      blockedTargets: appBlocker.blockedTargets
          .map((BlockedTarget target) => target.copyWith())
          .toList(),
      lastSavedAt: null,
    );
  }
}

final ModeTemplateDefinition preSleepTemplate = ModeTemplateDefinition(
  type: ModeType.preSleep,
  defaultName: 'Pre-Sleep',
  duration: Duration(minutes: 45),
  whiteNoise: true,
  appBlocker: AppBlockerSettings(
    enabled: false,
    blockedTargets: defaultWebsiteTargets(),
    permissionState: PermissionSnapshot.initial(),
  ),
  doNotDisturb: true,
  strictMode: false,
);

final ModeTemplateDefinition focusTemplate = ModeTemplateDefinition(
  type: ModeType.focus,
  defaultName: 'Focus',
  duration: Duration(minutes: 50),
  whiteNoise: false,
  appBlocker: AppBlockerSettings(
    enabled: true,
    blockedTargets: defaultWebsiteTargets(),
    permissionState: PermissionSnapshot.initial(),
  ),
  doNotDisturb: true,
  strictMode: true,
);

final ModeTemplateDefinition customTemplate = ModeTemplateDefinition(
  type: ModeType.custom,
  defaultName: 'My Mode',
  duration: Duration(minutes: 30),
  whiteNoise: false,
  appBlocker: AppBlockerSettings(
    enabled: false,
    blockedTargets: defaultWebsiteTargets(),
    permissionState: PermissionSnapshot.initial(),
  ),
  doNotDisturb: false,
  strictMode: false,
);

Mode createPreSleepMode() => preSleepTemplate.build(isBuiltIn: true);

Mode createFocusMode() => focusTemplate.build(isBuiltIn: true);

Mode createCustomModeDraft() => customTemplate.build();

Mode applyTemplate(ModeType type, {Mode? base}) {
  final template = switch (type) {
    ModeType.preSleep => preSleepTemplate,
    ModeType.focus => focusTemplate,
    ModeType.custom => customTemplate,
  };
  if (base == null) {
    return template.build(isBuiltIn: false);
  }
  return template.applyTo(base);
}

String modeTypeDisplayName(ModeType type) {
  switch (type) {
    case ModeType.preSleep:
      return 'Pre-Sleep';
    case ModeType.focus:
      return 'Focus';
    case ModeType.custom:
      return 'Custom';
  }
}
