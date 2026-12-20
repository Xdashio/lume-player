import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/application/folder_playlist.dart';
import 'package:lume/features/video_player/presentation/widgets/end_screen.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<List<String>> pump(
    WidgetTester tester,
    VideoEnd end, {
    DateTime Function() now = DateTime.now,
  }) async {
    final calls = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: EndScreen(
            end: end,
            onReplay: () => calls.add('replay'),
            onNext: () => calls.add('next'),
            onCancel: () => calls.add('cancel'),
            onBack: () => calls.add('back'),
            now: now,
          ),
        ),
      ),
    );
    return calls;
  }

  testWidgets('an episode names the next one and counts down (UX-03)', (
    tester,
  ) async {
    // A fixed clock, so a slow first frame can't eat into the 8 s.
    final now = DateTime(2026, 1, 1, 20);
    final calls = await pump(
      tester,
      VideoEnd(
        media: '/tv/Kitchen.Stories.S01E01.1080p.WEB.mkv',
        next: '/tv/Kitchen.Stories.S01E02.1080p.WEB.mkv',
        startsAt: now.add(const Duration(seconds: 8)),
      ),
      now: () => now,
    );

    expect(find.text('Up next'), findsOneWidget);
    expect(find.text('Kitchen Stories · S1 E2'), findsOneWidget);
    expect(find.text('Starts in 8 s'), findsOneWidget);
    expect(find.text('Next episode'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('end-cancel')));
    await tester.tap(find.byKey(const ValueKey('end-next')));
    await tester.tap(find.byKey(const ValueKey('end-replay')));
    await tester.tap(find.byKey(const ValueKey('end-back')));
    expect(calls, ['cancel', 'next', 'replay', 'back']);
  });

  testWidgets('the last video says Finished with Replay and Back', (
    tester,
  ) async {
    await pump(
      tester,
      const VideoEnd(media: '/films/Arrival.2016.2160p.BluRay.x265.mkv'),
    );

    expect(find.text('Finished'), findsOneWidget);
    expect(find.text('Arrival · 2016'), findsOneWidget);
    expect(find.byKey(const ValueKey('end-next')), findsNothing);
    expect(find.byKey(const ValueKey('end-countdown')), findsNothing);
    expect(find.text('Replay'), findsOneWidget);
  });

  testWidgets('a film followed by another waits for Next video', (
    tester,
  ) async {
    await pump(
      tester,
      const VideoEnd(media: '/films/a.mkv', next: '/films/b.mkv'),
    );
    expect(find.text('Next video'), findsOneWidget);
    expect(find.byKey(const ValueKey('end-countdown')), findsNothing);
  });
}
