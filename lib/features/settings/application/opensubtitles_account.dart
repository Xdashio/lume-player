import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:meta/meta.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'opensubtitles_account.g.dart';

/// What Settings → Accounts shows for OpenSubtitles (docs/07).
@immutable
class OsAccountState {
  const OsAccountState({
    this.signedIn = false,
    this.username,
    this.info,
    this.infoError,
    this.keySource = OsKeySource.none,
    this.ownKeyEnding,
  });

  /// Whether a sign-in is stored.
  final bool signedIn;

  /// The stored username. Kept after a sign-in expired.
  final String? username;

  /// Today's downloads, when signed in and the server answered.
  final OsUserInfo? info;

  /// Why [info] is missing while signed in.
  final LumeError? infoError;

  /// Where the API key comes from.
  final OsKeySource keySource;

  /// The last four characters of the user's own key, to tell them apart.
  final String? ownKeyEnding;

  /// Signed out because the server refused the stored sign-in.
  bool get expired => !signedIn && username != null;

  @override
  bool operator ==(Object other) =>
      other is OsAccountState &&
      other.signedIn == signedIn &&
      other.username == username &&
      other.info == info &&
      other.infoError == infoError &&
      other.keySource == keySource &&
      other.ownKeyEnding == ownKeyEnding;

  @override
  int get hashCode =>
      Object.hash(signedIn, username, info, infoError, keySource, ownKeyEnding);
}

/// The OpenSubtitles account and API key, read from the client and its
/// secure store each time Settings opens.
@riverpod
class OsAccountController extends _$OsAccountController {
  OpenSubtitlesClient get _client => ref.read(openSubtitlesClientProvider);

  @override
  Future<OsAccountState> build() => _load();

  Future<OsAccountState> _load() async {
    final client = _client;
    final source = await client.keySource();
    final own = await client.ownApiKey();
    OsUserInfo? info;
    LumeError? infoError;
    if (await client.isSignedIn()) {
      switch (await client.userInfo()) {
        case Success(:final value):
          info = value;
        case Failure(:final error):
          infoError = error;
      }
    }
    // A refused token signs out inside userInfo, so read this after it.
    final signedIn = await client.isSignedIn();
    return OsAccountState(
      signedIn: signedIn,
      username: await client.storedUsername(),
      info: signedIn ? info : null,
      infoError: signedIn ? infoError : null,
      keySource: source,
      ownKeyEnding: own == null || own.length < 4
          ? null
          : own.substring(own.length - 4),
    );
  }

  /// Reads everything again, keeping the old state on screen meanwhile.
  Future<void> refresh() async {
    final next = await _load();
    if (ref.mounted) state = AsyncData(next);
  }

  /// Signs in. Returns the error to show, or null on success.
  Future<LumeError?> signIn(String username, String password) async {
    final result = await _client.login(username.trim(), password);
    if (result case Failure(:final error)) return error;
    await refresh();
    return null;
  }

  /// Signs out, also when the server can't be reached.
  Future<void> signOut() async {
    await _client.logout();
    await refresh();
  }

  /// Keeps [key] as the user's own API key. Returns the error to show.
  Future<LumeError?> saveKey(String key) async {
    final result = await _client.setOwnApiKey(key);
    if (result case Failure(:final error)) return error;
    await refresh();
    return null;
  }

  /// Goes back to the key built into Lume.
  Future<void> removeKey() async {
    await _client.removeOwnApiKey();
    await refresh();
  }
}
