import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/settings/presentation/music_section.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late AppDatabase db;

  setUp(() => db = AppDatabase.forTesting());

  Future<void> pump(WidgetTester tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [appDatabaseProvider.overrideWithValue(db)],
        child: MaterialApp(
          theme: lumeTheme(),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: const Scaffold(body: MusicSettingsSection()),
        ),
      ),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
  }

  Future<void> close(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    await tester.runAsync(db.close);
  }

  testWidgets('Music shows loudness per album and gapless on by default, '
      'and saves a change', (tester) async {
    await pump(tester);

    expect(find.text('Music'), findsOneWidget);
    final choice = tester.widget<SegmentedButton<String>>(
      find.byType(SegmentedButton<String>),
    );
    expect(choice.selected, {'album'});
    expect(tester.widget<Switch>(find.byType(Switch)).value, isTrue);

    await tester.tap(find.text('Off'));
    await tester.tap(find.byType(Switch));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();

    final saved = await tester.runAsync(SettingsService(db).loadAll);
    final settings = (saved! as Success<AppSettings, Object>).value;
    expect(settings.musicReplayGain, 'off');
    expect(settings.musicGapless, isFalse);
    await close(tester);
  });
}
