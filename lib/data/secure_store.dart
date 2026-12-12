import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'secure_store.g.dart';

/// Keys kept in the OS keychain (docs/03-DATA-MODEL.md). Never in SQLite.
abstract final class SecureKeys {
  /// OpenSubtitles JWT from `POST /login`.
  static const osToken = 'opensubtitles.token';

  /// OpenSubtitles password, kept so an expired token can be renewed.
  static const osPassword = 'opensubtitles.password';

  /// OpenSubtitles username that goes with [osPassword].
  static const osUsername = 'opensubtitles.username';

  /// API host returned by login (`vip-api.opensubtitles.com` for VIP).
  static const osBaseUrl = 'opensubtitles.baseUrl';

  /// The user's own API key (Settings → Accounts → advanced). Overrides
  /// the key built into the app.
  static const osApiKey = 'opensubtitles.apiKey';
}

/// Small key/value store for secrets. Values never go to logs.
abstract interface class SecureStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// [SecureStore] backed by the OS keychain (libsecret, Windows Credential
/// Manager, macOS Keychain).
class KeychainSecureStore implements SecureStore {
  KeychainSecureStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  /// Null when the key is missing or the keychain can't be reached.
  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// In-memory [SecureStore] for tests.
class MemorySecureStore implements SecureStore {
  MemorySecureStore([Map<String, String>? initial]) : values = {...?initial};

  final Map<String, String> values;

  @override
  Future<String?> read(String key) async => values[key];

  @override
  Future<void> write(String key, String value) async => values[key] = value;

  @override
  Future<void> delete(String key) async => values.remove(key);
}

/// The app's secret store.
@Riverpod(keepAlive: true)
SecureStore secureStore(Ref ref) => KeychainSecureStore();
