import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/video_player/presentation/widgets/player_top_bar.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/player_state.dart';
import 'package:material_ui/material_ui.dart';

const _min = Duration(minutes: 1);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group('pausedTitle', () {
    test('shows the file name while a loaded video is paused', () {
      const state = PlayerState(
        media: '/videos/Big Buck Bunny.mp4',
        duration: _min,
      );
      expect(pausedTitle(state, l10n), 'Big Buck Bunny');
    });

    test('hides the name while the video plays', () {
      const state = PlayerState(
        media: '/videos/Big Buck Bunny.mp4',
        duration: _min,
        playing: true,
      );
      expect(pausedTitle(state, l10n), isNull);
    });

    test('hides the name before anything is loaded', () {
      expect(pausedTitle(const PlayerState(), l10n), isNull);
      expect(
        pausedTitle(const PlayerState(media: '/videos/a.mp4'), l10n),
        isNull,
      );
    });

    test('reads a file URI', () {
      const state = PlayerState(
        media: 'file:///videos/My%20Song.mkv',
        duration: _min,
      );
      expect(pausedTitle(state, l10n), 'My Song');
    });

    test('drops release tags and names the episode or year (UX-03)', () {
      const episode = PlayerState(
        media: '/videos/Kitchen.Stories.S01E01.1080p.WEB.mkv',
        duration: _min,
      );
      const film = PlayerState(
        media: '/videos/Arrival.2016.2160p.BluRay.x265.mkv',
        duration: _min,
      );
      expect(pausedTitle(episode, l10n), 'Kitchen Stories · S1 E1');
      expect(pausedTitle(film, l10n), 'Arrival · 2016');
    });
  });

  group('PlayerTopBar', () {
    Future<void> pump(WidgetTester tester, {String? title}) =>
        tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: PlayerTopBar(
                backTooltip: 'Back',
                onBack: () {},
                title: title,
              ),
            ),
          ),
        );

    testWidgets('shows the title next to the back button', (tester) async {
      await pump(tester, title: 'Big Buck Bunny');
      expect(find.text('Big Buck Bunny'), findsOneWidget);
      expect(find.byTooltip('Back'), findsOneWidget);
    });

    testWidgets('shows no text without a title', (tester) async {
      await pump(tester);
      expect(find.byType(Text), findsNothing);
      expect(find.byTooltip('Back'), findsOneWidget);
    });
  });
}
