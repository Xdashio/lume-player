import 'dart:async';
import 'dart:io';

import 'package:dbus/dbus.dart';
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

/// Thrown by [KeychainSecureStore.write] when there is no keychain.
class KeychainUnavailable implements Exception {
  const KeychainUnavailable();

  @override
  String toString() => 'No keychain is available.';
}

/// Whether a Secret Service (GNOME Keyring, KWallet, KeePassXC) is running
/// or can be started on the session bus.
///
/// libsecret aborts the whole app when there is none (no session bus, or
/// a desktop with no keyring), so Lume asks D-Bus first.
Future<bool> linuxSecretServiceAvailable() async {
  const name = 'org.freedesktop.secrets';
  DBusClient? client;
  try {
    client = DBusClient.session();
    final running = await client.listNames().timeout(
      const Duration(seconds: 2),
    );
    if (running.contains(name)) return true;
    final startable = await client.listActivatableNames().timeout(
      const Duration(seconds: 2),
    );
    return startable.contains(name);
  } on Object {
    return false;
  } finally {
    unawaited(client?.close().catchError((Object _) {}));
  }
}

/// [SecureStore] backed by the OS keychain (libsecret, Windows Credential
/// Manager, macOS Keychain).
///
/// On Linux it first checks that a keychain exists. Without one, reads give
/// null, deletes do nothing and writes throw [KeychainUnavailable].
class KeychainSecureStore implements SecureStore {
  KeychainSecureStore({
    FlutterSecureStorage? storage,
    Future<bool> Function()? available,
  }) : _storage = storage ?? const FlutterSecureStorage(),
       _availableCheck =
           available ??
           (Platform.isLinux ? linuxSecretServiceAvailable : _always);

  static Future<bool> _always() async => true;

  final FlutterSecureStorage _storage;
  final Future<bool> Function() _availableCheck;
  Future<bool>? _available;

  Future<bool> get _isAvailable => _available ??= _availableCheck();

  /// Null when the key is missing or the keychain can't be reached.
  @override
  Future<String?> read(String key) async {
    if (!await _isAvailable) return null;
    try {
      return await _storage.read(key: key);
    } on Exception {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    if (!await _isAvailable) throw const KeychainUnavailable();
    await _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) async {
    if (!await _isAvailable) return;
    await _storage.delete(key: key);
  }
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
