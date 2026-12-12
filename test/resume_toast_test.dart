import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/application/watch_session.dart';
import 'package:lume/features/video_player/presentation/watch_session_scope.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

class FakeWatchSession extends WatchSession {
  int resumed = 0;
  int startedOver = 0;

  @override
  ResumeOffer? build() => null;

  // A test hook that mirrors the real controller making an offer.
  // ignore: use_setters_to_change_properties
  void offer(ResumeOffer offer) => state = offer;

  @override
  Future<void> resume() async {
    resumed++;
    state = null;
  }

  @override
  void startOver() {
    startedOver++;
    state = null;
  }
}

void main() {
  late FakeWatchSession session;

  Future<void> pump(WidgetTester tester) async {
    session = FakeWatchSession();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [watchSessionProvider.overrideWith(() => session)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: WatchSessionScope(child: Scaffold(body: SizedBox.expand())),
        ),
      ),
    );
  }

  Future<void> showOffer(WidgetTester tester) async {
    session.offer((
      path: '/movie.mkv',
      position: const Duration(hours: 1, minutes: 2, seconds: 13),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('asks "Resume from 1:02:13?" with Resume and Start over', (
    tester,
  ) async {
    await pump(tester);
    await showOffer(tester);

    expect(find.text('Resume from 1:02:13?'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Start over'), findsOneWidget);
  });

  testWidgets('Start over keeps the start', (tester) async {
    await pump(tester);
    await showOffer(tester);

    await tester.tap(find.text('Start over'));
    await tester.pumpAndSettle();

    expect(session.startedOver, 1);
    expect(session.resumed, 0);
    expect(find.text('Resume from 1:02:13?'), findsNothing);
  });

  testWidgets('Resume resumes', (tester) async {
    await pump(tester);
    await showOffer(tester);

    await tester.tap(find.text('Resume'));
    await tester.pumpAndSettle();

    expect(session.resumed, 1);
    expect(session.startedOver, 0);
  });

  testWidgets('when the toast goes away by itself, it resumes', (tester) async {
    await pump(tester);
    await showOffer(tester);

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(find.text('Resume from 1:02:13?'), findsNothing);
    expect(session.resumed, 1);
  });
}
