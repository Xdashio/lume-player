@Tags(['golden'])
library;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/data/api/opensubtitles_client.dart';
import 'package:lume/features/settings/presentation/accounts_section.dart';
import 'package:lume/features/settings/presentation/settings_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fake_os_client.dart';

/// Loads Plus Jakarta Sans and Lucide so the goldens show real text and icons.
Future<void> _loadFonts() async {
  final inter = FontLoader(LumeType.fontFamily);
  for (final weight in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) {
    inter.addFont(rootBundle.load('assets/fonts/PlusJakartaSans-$weight.ttf'));
  }
  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(
      rootBundle.load('packages/lucide_icons_flutter/assets/lucide.ttf'),
    );
  await Future.wait([inter.load(), lucide.load()]);
}

Future<void> _shot(
  WidgetTester tester,
  FakeOsClient client,
  String name,
) async {
  tester.view
    ..physicalSize = const Size(720, 760)
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [openSubtitlesClientProvider.overrideWithValue(client)],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: lumeTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        // The account card alone: the Settings page around it grew in P8-02
        // and has its own tests.
        home: const Scaffold(
          body: SingleChildScrollView(
            padding: EdgeInsets.all(LumeSpacing.xxxl),
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: SettingsScreen.maxWidth,
                child: OpenSubtitlesAccountCard(),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  await expectLater(
    find.byType(Scaffold),
    matchesGoldenFile('settings/$name.png'),
  );
}

void main() {
  setUpAll(_loadFonts);

  testWidgets('accounts signed out, no key', (tester) async {
    await _shot(tester, FakeOsClient()..builtInKey = '', 'accounts_signed_out');
  });

  testWidgets('accounts signed in with own key', (tester) async {
    final client = FakeOsClient()
      ..signedIn = true
      ..username = 'sam'
      ..ownKey = 'abcdEFGH9f3c'
      ..infoResult = const Result.success(
        OsUserInfo(
          allowedDownloads: 20,
          downloadsCount: 2,
          remainingDownloads: 18,
          level: 'Sub leecher',
        ),
      );
    await _shot(tester, client, 'accounts_signed_in');
    await tester.tap(find.byKey(const ValueKey('os-advanced')));
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('settings/accounts_signed_in_advanced.png'),
    );
  });
}
