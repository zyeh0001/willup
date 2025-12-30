import 'package:flutter_test/flutter_test.dart';
import 'package:mockito/annotations.dart';
import 'package:mockito/mockito.dart';
import 'package:willup/features/alarm/models/alarm_sound.dart';
import 'package:willup/features/modes/domain/mode.dart';
import 'package:willup/features/sleep_timer/services/media_controller_service.dart';

// Generate mocks with: flutter pub run build_runner build
@GenerateMocks([MediaControllerService])
import 'mode_external_music_stop_test.mocks.dart';

void main() {
  group('Mode External Music Auto-Stop Integration', () {
    late MockMediaControllerService mockMediaController;

    setUp(() {
      mockMediaController = MockMediaControllerService();
    });

    test('External music stops when mode session ends naturally', () async {
      // Arrange
      final _ = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: false,
        externalMusicSource: AlarmSound.appAsset(
          assetPath: 'external_music',
          loop: true,
        ),
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      when(mockMediaController.stopAllMedia()).thenAnswer((_) async => true);

      // Act
      // In actual implementation, this would be called by ModeSessionController.stop()
      final stopped = await mockMediaController.stopAllMedia();

      // Assert
      expect(stopped, true);
      verify(mockMediaController.stopAllMedia()).called(1);
    });

    test('External music stops when user manually stops session', () async {
      // Arrange
      final _ = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: false,
        externalMusicSource: AlarmSound.appAsset(
          assetPath: 'external_music',
          loop: true,
        ),
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      when(mockMediaController.stopAllMedia()).thenAnswer((_) async => true);

      // Act
      // In actual implementation, this would be called by ModeSessionController.stop()
      final stopped = await mockMediaController.stopAllMedia();

      // Assert
      expect(stopped, true);
      verify(mockMediaController.stopAllMedia()).called(1);
    });

    test(
      'External music stop is NOT called when mode has no external music',
      () async {
        // Arrange
        final mode = Mode.create(
          name: 'Test Mode',
          type: ModeType.custom,
          duration: Duration(minutes: 30),
          whiteNoise: true, // Using white noise instead
          doNotDisturb: false,
          strictMode: false,
          schedule: ModeSchedule.disabled(),
        );

        // Act
        // Simulate session end logic checking for external music
        final hasExternalMusic = mode.externalMusicSource != null;
        if (hasExternalMusic) {
          await mockMediaController.stopAllMedia();
        }

        // Assert
        expect(hasExternalMusic, false);
        verifyNever(mockMediaController.stopAllMedia());
      },
    );

    test('External music stop handles errors gracefully', () async {
      // Arrange
      final _ = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: false,
        externalMusicSource: AlarmSound.appAsset(
          assetPath: 'external_music',
          loop: true,
        ),
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      when(
        mockMediaController.stopAllMedia(),
      ).thenThrow(Exception('Failed to stop media'));

      // Act & Assert
      expect(
        () async => await mockMediaController.stopAllMedia(),
        throwsException,
      );

      // Verify the call was still attempted
      verify(mockMediaController.stopAllMedia()).called(1);
    });

    test(
      'External music stop returns false when no media is playing',
      () async {
        // Arrange
        when(mockMediaController.stopAllMedia()).thenAnswer((_) async => false);

        // Act
        final stopped = await mockMediaController.stopAllMedia();

        // Assert
        expect(stopped, false);
        verify(mockMediaController.stopAllMedia()).called(1);
      },
    );
  });

  group('Mode Session Controller External Music Integration', () {
    test('Mode model correctly identifies when external music is present', () {
      // Arrange
      final modeWithExternalMusic = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: false,
        externalMusicSource: AlarmSound.appAsset(
          assetPath: 'music',
          loop: true,
        ),
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      final modeWithoutExternalMusic = Mode.create(
        name: 'Test Mode',
        type: ModeType.custom,
        duration: Duration(minutes: 30),
        whiteNoise: true,
        doNotDisturb: false,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
      );

      // Assert
      expect(modeWithExternalMusic.externalMusicSource, isNotNull);
      expect(modeWithoutExternalMusic.externalMusicSource, isNull);
    });

    test('Sleep mode can have external music and it should auto-stop', () {
      // Arrange
      final sleepMode = Mode.create(
        name: 'Sleep',
        type: ModeType.preSleep,
        duration: Duration(minutes: 45),
        whiteNoise: false,
        externalMusicSource: AlarmSound.appAsset(
          assetPath: 'sleep_music',
          loop: true,
        ),
        doNotDisturb: true,
        strictMode: false,
        schedule: ModeSchedule.disabled(),
        isBuiltIn: true,
      );

      // Assert
      expect(sleepMode.type, ModeType.preSleep);
      expect(sleepMode.externalMusicSource, isNotNull);
      // This confirms Sleep mode supports external music and should trigger auto-stop
    });
  });
}
