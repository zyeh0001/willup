import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:hive_flutter/hive_flutter.dart';

/// Service for managing encryption keys used for secure data storage.
/// Uses flutter_secure_storage for key persistence (Keychain on iOS, EncryptedSharedPreferences on Android).
class EncryptionService {
  EncryptionService._();

  static final EncryptionService instance = EncryptionService._();

  static const String _encryptionKeyName = 'willup_hive_encryption_key';

  final FlutterSecureStorage _secureStorage = const FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
    ),
  );

  HiveAesCipher? _cipher;
  bool _initialized = false;

  /// Initialize the encryption service.
  /// Must be called before opening any encrypted Hive boxes.
  Future<void> init() async {
    if (_initialized) return;

    try {
      final key = await _getOrCreateEncryptionKey();
      _cipher = HiveAesCipher(key);
      _initialized = true;
      if (kDebugMode) {
        debugPrint('EncryptionService: Initialized successfully');
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('EncryptionService: Failed to initialize: $e');
        debugPrintStack(stackTrace: stackTrace);
      }
      // Fall back to unencrypted storage in case of error
      _initialized = true;
    }
  }

  /// Get the encryption cipher for Hive boxes.
  /// Returns null if encryption is not available (fallback to unencrypted).
  HiveAesCipher? get cipher => _cipher;

  /// Check if encryption is available and initialized.
  bool get isEncryptionAvailable => _cipher != null;

  /// Get or create the encryption key from secure storage.
  Future<Uint8List> _getOrCreateEncryptionKey() async {
    // Try to get existing key
    final existingKey = await _secureStorage.read(key: _encryptionKeyName);

    if (existingKey != null) {
      return base64Decode(existingKey);
    }

    // Generate new key (32 bytes for AES-256)
    final newKey = _generateSecureKey(32);

    // Store the key securely
    await _secureStorage.write(
      key: _encryptionKeyName,
      value: base64Encode(newKey),
    );

    return newKey;
  }

  /// Generate a cryptographically secure random key.
  Uint8List _generateSecureKey(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  /// Open an encrypted Hive box.
  /// Falls back to unencrypted if encryption is not available.
  Future<Box<T>> openEncryptedBox<T>(String name) async {
    if (!_initialized) {
      await init();
    }

    try {
      if (_cipher != null) {
        return await Hive.openBox<T>(name, encryptionCipher: _cipher);
      }
    } catch (e, stackTrace) {
      if (kDebugMode) {
        debugPrint('EncryptionService: Error opening encrypted box $name: $e');
        debugPrintStack(stackTrace: stackTrace);
      }

      // If opening encrypted box fails, try to recover
      try {
        await Hive.deleteBoxFromDisk(name);
        if (_cipher != null) {
          return await Hive.openBox<T>(name, encryptionCipher: _cipher);
        }
      } catch (recoveryError) {
        if (kDebugMode) {
          debugPrint(
            'EncryptionService: Recovery failed for $name: $recoveryError',
          );
        }
      }
    }

    // Fallback to unencrypted box
    return await Hive.openBox<T>(name);
  }

  /// Delete all encryption keys (for testing or account deletion).
  Future<void> deleteEncryptionKey() async {
    await _secureStorage.delete(key: _encryptionKeyName);
    _cipher = null;
    _initialized = false;
  }
}
