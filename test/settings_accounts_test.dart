import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_os_client.dart';

Widget _app(FakeOsClient client) => ProviderScope(
  overrides: [openSubtitlesClientProvider.overrideWithValue(client)],
  child: MaterialApp(
    theme: lumeTheme(),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: const SettingsScreen(page: SettingsPage.accounts),
  ),
);

Future<void> _open(WidgetTester tester, FakeOsClient client) async {
  // Tall enough for the whole Settings page, so the account card is on
  // screen under the sections above it.
  tester.view.physicalSize = const Size(1000, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(_app(client));
  await tester.pumpAndSettle();
}

Future<void> _signIn(
  WidgetTester tester, {
  String user = 'sam',
  String pass = 'pw-secret',
}) async {
  await tester.enterText(find.byKey(const ValueKey('os-username')), user);
  await tester.enterText(find.byKey(const ValueKey('os-password')), pass);
  await tester.tap(find.byKey(const ValueKey('os-sign-in')));
  await tester.pumpAndSettle();
}

void main() {
  late FakeOsClient client;

  setUp(() => client = FakeOsClient());

  testWidgets('signed out shows the sign-in form and the free limits', (
    tester,
  ) async {
    await _open(tester, client);
    expect(find.text('Settings'), findsOneWidget);
    // In the section list and as the section's title.
    expect(find.text('Accounts'), findsNWidgets(2));
    expect(find.text('OpenSubtitles'), findsOneWidget);
    expect(find.textContaining('20 a day with a free account'), findsOne);
    expect(find.byKey(const ValueKey('os-sign-in')), findsOneWidget);
    // Built-in key: Advanced starts closed.
    expect(find.text('Use my own API key'), findsNothing);
    expect(client.infoCalls, 0);
  });

  testWidgets('sign in with an empty field asks for both', (tester) async {
    await _open(tester, client);
    await _signIn(tester, pass: '');
    expect(find.text('Enter your username and password.'), findsOneWidget);
    expect(client.logins, isEmpty);
  });

  testWidgets('sign in shows the username and downloads left', (tester) async {
    await _open(tester, client);
    await _signIn(tester, user: '  sam ');
    expect(client.logins, ['sam|pw-secret']);
    expect(find.text('Signed in as sam'), findsOneWidget);
    expect(find.text('Sub leecher'), findsOneWidget);
    expect(find.text('18 of 20 downloads left today'), findsOneWidget);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
    expect(find.byKey(const ValueKey('os-password')), findsNothing);
  });

  testWidgets('the password is hidden until the eye is pressed', (
    tester,
  ) async {
    await _open(tester, client);
    TextField field() => tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('os-password')),
        matching: find.byType(TextField),
      ),
    );
    expect(field().obscureText, isTrue);
    await tester.tap(find.byTooltip('Show password'));
    await tester.pump();
    expect(field().obscureText, isFalse);
  });

  testWidgets('wrong password says so and stays signed out', (tester) async {
    client.loginError = const LumeError(
      code: LumeErrorCode.unauthorized,
      message: 'x',
    );
    await _open(tester, client);
    await _signIn(tester);
    expect(find.text('Wrong username or password.'), findsOneWidget);
    expect(find.byKey(const ValueKey('os-sign-in')), findsOneWidget);
  });

  testWidgets('no keychain explains why the sign-in was not kept', (
    tester,
  ) async {
    client.loginError = const LumeError(
      code: LumeErrorCode.unknown,
      message: 'x',
      cause: KeychainUnavailable(),
    );
    await _open(tester, client);
    await _signIn(tester);
    expect(find.textContaining('It needs a keychain'), findsOneWidget);
  });

  testWidgets('sign out goes back to the form', (tester) async {
    client
      ..signedIn = true
      ..username = 'sam';
    await _open(tester, client);
    expect(find.text('Signed in as sam'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('os-sign-out')));
    await tester.pumpAndSettle();
    expect(client.logouts, 1);
    expect(find.byKey(const ValueKey('os-sign-in')), findsOneWidget);
    expect(find.textContaining('expired'), findsNothing);
  });

  testWidgets('offline downloads check has Retry', (tester) async {
    client
      ..signedIn = true
      ..username = 'sam'
      ..infoResult = const Result.failure(
        LumeError(code: LumeErrorCode.network, message: 'x'),
      );
    await _open(tester, client);
    expect(find.text("You're offline"), findsOneWidget);
    client.infoResult = const Result.success(
      OsUserInfo(allowedDownloads: 1000, remainingDownloads: 990, vip: true),
    );
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();
    expect(find.text('990 of 1,000 downloads left today'), findsOneWidget);
    expect(find.text('VIP'), findsOneWidget);
  });

  testWidgets('an expired sign-in keeps the username in the form', (
    tester,
  ) async {
    client.username = 'sam';
    await _open(tester, client);
    expect(find.textContaining('Your sign-in expired'), findsOneWidget);
    final field = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('os-username')),
        matching: find.byType(TextField),
      ),
    );
    expect(field.controller!.text, 'sam');
  });

  testWidgets('no key puts the key first; own key can be saved and removed', (
    tester,
  ) async {
    client
      ..builtInKey = ''
      ..loginError = const LumeError(
        code: LumeErrorCode.missingApiKey,
        message: 'x',
      );
    await _open(tester, client);
    expect(find.text('Use my own API key'), findsOneWidget);
    // UX-11: the note is on top, the key comes before the sign-in, and
    // Save key is the one filled button.
    final note = tester.getRect(find.byKey(const ValueKey('os-key-missing')));
    final key = tester.getRect(find.byKey(const ValueKey('os-key')));
    final signIn = tester.getRect(find.byKey(const ValueKey('os-sign-in')));
    expect(note.top, lessThan(key.top));
    expect(key.top, lessThan(signIn.top));
    expect(find.byType(FilledButton), findsOneWidget);
    expect(
      find.descendant(
        of: find.byKey(const ValueKey('os-save-key')),
        matching: find.text('Save key'),
      ),
      findsOneWidget,
    );
    expect(find.byKey(const ValueKey('os-advanced')), findsNothing);
    await _signIn(tester);
    const needsKey = 'Add an API key above before you sign in.';
    expect(find.text(needsKey), findsOneWidget);
    expect(find.byKey(const ValueKey('os-key-missing')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('os-key')),
      'abcdEFGH1234',
    );
    await tester.tap(find.byKey(const ValueKey('os-save-key')));
    await tester.pumpAndSettle();
    expect(client.ownKey, 'abcdEFGH1234');
    expect(find.text('Using your own key ending in 1234.'), findsOneWidget);
    expect(find.text(needsKey), findsNothing);
    // With a key, Sign in is the filled one and the key waits under
    // Advanced, left open.
    expect(find.byKey(const ValueKey('os-key-missing')), findsNothing);
    expect(find.byKey(const ValueKey('os-advanced')), findsOneWidget);
    expect(find.byType(FilledButton), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('os-remove-key')));
    await tester.pumpAndSettle();
    expect(client.ownKey, isNull);
    expect(find.byKey(const ValueKey('os-key-missing')), findsOneWidget);
  });

  testWidgets('Advanced opens on tap and shows a bad key error', (
    tester,
  ) async {
    client.keyError = const LumeError(
      code: LumeErrorCode.invalidSetting,
      message: 'x',
    );
    await _open(tester, client);
    await tester.tap(find.byKey(const ValueKey('os-advanced')));
    await tester.pumpAndSettle();
    expect(
      find.text('Online search uses the key built into Lume.'),
      findsOneWidget,
    );
    await tester.enterText(find.byKey(const ValueKey('os-key')), 'bad key');
    await tester.tap(find.byKey(const ValueKey('os-save-key')));
    await tester.pumpAndSettle();
    expect(
      find.text("That doesn't look like an OpenSubtitles API key."),
      findsOneWidget,
    );
  });
}
