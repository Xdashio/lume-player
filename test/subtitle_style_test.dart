import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/video_player/application/subtitle_style.dart';
import 'package:lume/features/video_player/presentation/panel/subtitle_style_page.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart' show Color;
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

void main() {
  group('colors', () {
    test('parses #RRGGBB and #AARRGGBB', () {
      expect(parseSubtitleColor('#FFE14D'), const Color(0xFFFFE14D));
      expect(parseSubtitleColor('#B3000000'), const Color(0xB3000000));
      expect(parseSubtitleColor('nope'), const Color(0xFFFFFFFF));
    });

    test('background opacity reads and sets the alpha', () {
      expect(backgroundOpacity('#B3000000'), 70);
      expect(backgroundOpacity('#00000000'), 0);
      expect(withBackgroundOpacity('#B3000000', 50), '#80000000');
      expect(withBackgroundOpacity('#B3102030', 100), '#FF102030');
      expect(withBackgroundOpacity('#B3000000', 0), '#00000000');
    });

    test('size reads as a percentage of the standard 46', () {
      expect(formatSubtitleSize(46), '100%');
      expect(formatSubtitleSize(92), '200%');
      expect(formatSubtitleSize(23), '50%');
    });
  });

  group('mpvDrawsSubtitles', () {
    test('styled ASS keeps its look unless overridden', () {
      expect(mpvDrawsSubtitles('ass', assOverride: false), isTrue);
      expect(mpvDrawsSubtitles('ssa', assOverride: false), isTrue);
      expect(mpvDrawsSubtitles('ass', assOverride: true), isFalse);
    });

    test('image subtitles always; plain text never', () {
      expect(mpvDrawsSubtitles('hdmv_pgs_subtitle', assOverride: true), isTrue);
      expect(mpvDrawsSubtitles('dvd_subtitle', assOverride: false), isTrue);
      expect(mpvDrawsSubtitles('subrip', assOverride: false), isFalse);
      expect(mpvDrawsSubtitles(null, assOverride: false), isFalse);
    });
  });

  test('style JSON keeps the new fields and fills old saves', () {
    const style = SubtitleStyleSetting(box: false, assOverride: true);
    expect(SubtitleStyleSetting.fromJson(style.toJson()), style);
    final old = SubtitleStyleSetting.fromJson(const {
      'size': 40,
      'color': '#FFFFFF',
      'border': 2.5,
      'bg': '#00000000',
      'pos': 90,
    });
    expect(old.box, isTrue);
    expect(old.assOverride, isFalse);
    expect(old.size, 40);
  });

  group('with a player', () {
    late FakeEngine engine;
    late ProviderContainer container;
    late AppDatabase database;

    List<String> calls() => engine.calls.map((c) => c.toString()).toList();

    setUp(() {
      database = AppDatabase.forTesting();
      final player = MockPlayer();
      when(player.dispose).thenAnswer((_) async {});
      engine = FakeEngine(player: player);
      container = ProviderContainer(
        overrides: [
          playerEngineProvider.overrideWithValue(engine),
          appDatabaseProvider.overrideWithValue(database),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await engine.dispose();
      await database.close();
    });

    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 20));

    Future<void> open(String codec) async {
      container.listen(subtitleRendererProvider, (_, _) {});
      engine
        ..emit(EngineEvent.playlist(Playlist([Media('/v.mkv')])))
        ..emit(const EngineEvent.duration(Duration(minutes: 1)))
        ..emit(
          EngineEvent.tracks(
            Tracks(subtitle: [SubtitleTrack('1', null, 'eng', codec: codec)]),
          ),
        )
        ..emit(
          const EngineEvent.track(
            Track(subtitle: SubtitleTrack('1', null, null)),
          ),
        );
      await settle();
      await settle();
    }

    test('mpv draws a styled ASS track and stops for the override', () async {
      await open('ass');
      expect(container.read(subtitlesDrawnByMpvProvider), isTrue);
      expect(calls(), contains('setProperty([sub-visibility, yes])'));

      engine.clearCalls();
      final style = container.read(subtitleStyleControllerProvider);
      container
          .read(subtitleStyleControllerProvider.notifier)
          .update(style.copyWith(assOverride: true));
      await settle();
      expect(container.read(subtitlesDrawnByMpvProvider), isFalse);
      expect(calls(), contains('setProperty([sub-visibility, no])'));

      // And back, after the change was saved.
      await Future<void>.delayed(
        subtitleStyleSaveDelay + const Duration(milliseconds: 200),
      );
      engine.clearCalls();
      container
          .read(subtitleStyleControllerProvider.notifier)
          .update(style.copyWith(assOverride: false));
      await settle();
      expect(
        container.read(subtitleStyleControllerProvider).assOverride,
        isFalse,
      );
      expect(container.read(subtitlesDrawnByMpvProvider), isTrue);
      expect(calls(), contains('setProperty([sub-visibility, yes])'));
    });

    test('C hides mpv-drawn subtitles too', () async {
      await open('hdmv_pgs_subtitle');
      engine.clearCalls();
      container.read(playerControllerProvider.notifier).toggleSubtitles();
      await settle();
      expect(calls(), contains('setProperty([sub-visibility, no])'));
    });

    test('a plain text track leaves mpv drawing off', () async {
      await open('subrip');
      expect(container.read(subtitlesDrawnByMpvProvider), isFalse);
      expect(calls().where((c) => c.contains('sub-visibility')), isEmpty);
    });

    test('the controller saves the style after a pause', () async {
      final notifier = container.read(subtitleStyleControllerProvider.notifier);
      await container.read(appSettingsControllerProvider.future);
      notifier.update(const SubtitleStyleSetting(color: '#7FE8FF', pos: 80));
      expect(container.read(subtitleStyleControllerProvider).color, '#7FE8FF');
      await Future<void>.delayed(
        subtitleStyleSaveDelay + const Duration(milliseconds: 200),
      );
      final saved = await SettingsService(database).loadAll();
      expect(saved.valueOrNull!.subsStyle.color, '#7FE8FF');
      expect(saved.valueOrNull!.subsStyle.pos, 80);
    });
  });
}
