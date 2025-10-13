import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:willup/features/alarm/services/alarm_repository.dart';

/// Provider for the AlarmRepository singleton
final alarmRepositoryProvider = Provider<AlarmRepository>((ref) {
  return AlarmRepository.instance;
});
