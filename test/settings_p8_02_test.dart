import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/core/languages.dart';
import 'package:lume/core/link_opener.dart';
import 'package:lume/core/result.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/third_party_licenses.dart';
import 'package:lume/data/db/database.dart';
import 'package:lume/features/home/application/recent_controller.dart';
import 'package:lume/features/home/data/file_manager.dart';
import 'package:lume/features/settings/application/settings_actions.dart';
import 'package:lume/features/settings/presentation/about_section.dart';
import 'package:lume/features/settings/presentation/audio_section.dart';
import 'package:lume/features/settings/presentation/library_section.dart';
import 'package:lume/features/settings/presentation/subtitle_look_block.dart';
import 'package:lume/features/settings/presentation/subtitles_section.dart';
import 'package:lume/features/video_player/application/subtitle_style.dart'
    show subtitleStyleSaveDelay;
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';
import 'package:media_kit/media_kit.dart' show Player;
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

class MockPlayer extends Mock implements Player {}

class FakeLinkOpener implements LinkOpener {
  final opened = <String>[];

  @override
  Future<bool> open(String url) async {
    opened.add(url);
    return true;
  }
}

class FakeFiles implements FileManager {
  bool works = true;
  final revealed = <String>[];

  @override
  Future<bool> reveal(String path) async {
    revealed.add(path);
    return works;
  }
}

const _alassLine =
    'Lume ships alass-cli 2.0.0 as a separate program for Deep subtitle sync.';

void main() {
  group('languages', () {
    test('mpv hears each code with its three-letter forms', () {
      expect(mpvLanguageList(['en', 'fr']), 'en,eng,fr,fre,fra');
      expect(mpvLanguageList(['xx']), 'xx');
      expect(mpvLanguageList([]), '');
    });

    test('every offered language has an English name', () {
      for (final code in pickableLanguages.keys) {
        expect(code, hasLength(2));
      }
    });
  });

  group('third-party notices', () {
    test('each section of the bundled file becomes a license', () {
      final text = File(thirdPartyNoticesAsset).readAsStringSync();
      final entries = parseThirdPartyNotices(text, fontText: 'OFL TEXT');
      final names = [for (final e in entries) e.packages.single];
      expect(
        names,
        containsAll(['mpv (libmpv)', 'FFmpeg', 'alass', 'Plus Jakarta Sans']),
      );
      final font = entries.firstWhere(
        (e) => e.packages.single == 'Plus Jakarta Sans',
      );
      final paragraphs = font.paragraphs.map((p) => p.text).join('\n');
      expect(paragraphs, contains('OFL TEXT'));
      final alass = entries.firstWhere((e) => e.packages.single == 'alass');
      // Each list item is a paragraph of its own, without Markdown marks.
      expect(
        alass.paragraphs.map((p) => p.text),
        containsAll([
          _alassLine,
          'License: GPL-3.0',
          'Source: https://github.com/kaegi/alass',
        ]),
      );
    });

    test('the notices and font license are bundled assets', () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec, contains('- $thirdPartyNoticesAsset'));
      expect(pubspec, contains('- $fontLicenseAsset'));
    });
  });

  group('reset to defaults', () {
    test('clears every key but the OpenSubtitles account', () async {
      final db = AppDatabase.forTesting();
      addTearDown(db.close);
      final service = SettingsService(db);
      await service.setDefaultSpeed(2);
      await service.setHwdec('no');
      await service.setSubsEnabled(false);
      await service.setAudioPreferredLangs(['fr']);
      await service.setEqEnabled(true);
      await service.setOpenSubtitlesUsername('sam');

      expect((await service.resetToDefaults()).isFailure, isFalse);

      final loaded =
          (await service.loadAll() as Success<AppSettings, Object>).value;
      expect(loaded, const AppSettings(openSubtitlesUsername: 'sam'));
    });

    test('every docs/03 key but the account is resettable', () {
      expect(
        SettingKeys.resettable,
        isNot(contains(SettingKeys.openSubtitlesUsername)),
      );
      expect(SettingKeys.resettable, contains(SettingKeys.subsStyle));
      expect(SettingKeys.resettable, contains(SettingKeys.eqBands));
    });
  });

  group('a video opens with the Settings defaults', () {
    late AppDatabase db;
    late FakeEngine engine;
    late ProviderContainer container;

    setUp(() {
      db = AppDatabase.forTesting();
      final player = MockPlayer();
      when(player.dispose).thenAnswer((_) async {});
      engine = FakeEngine(player: player);
      container = ProviderContainer(
        overrides: [
          appDatabaseProvider.overrideWithValue(db),
          playerEngineProvider.overrideWithValue(engine),
        ],
      );
    });

    tearDown(() async {
      container.dispose();
      await engine.dispose();
      await db.close();
    });

    test('default speed and subtitles off are applied before open', () async {
      final service = SettingsService(db);
      await service.setDefaultSpeed(1.25);
      await service.setSubsEnabled(false);
      await container.read(appSettingsControllerProvider.future);

      await container.read(playerControllerProvider.notifier).open(['/a.mkv']);

      final calls = engine.calls.map((c) => c.toString()).toList();
      final rate = calls.indexWhere((c) => c.startsWith('setRate'));
      final open = calls.indexWhere((c) => c.startsWith('open'));
      expect(calls[rate], 'setRate([1.25])');
      expect(rate, lessThan(open));
      expect(
        container.read(playerControllerProvider).subtitlesVisible,
        isFalse,
      );
    });

    test('a subtitle choice made while watching carries on', () async {
      await SettingsService(db).setSubsEnabled(false);
      await container.read(appSettingsControllerProvider.future);
      final player = container.read(playerControllerProvider.notifier);
      await player.open(['/a.mkv']);
      player.toggleSubtitles();
      await player.open(['/b.mkv']);
      expect(container.read(playerControllerProvider).subtitlesVisible, isTrue);
    });

    test('before Settings load, open is not held up', () async {
      await container.read(playerControllerProvider.notifier).open(['/a.mkv']);
      expect(
        engine.calls.map((c) => c.toString()),
        contains(startsWith('open')),
      );
    });

    test('at the default speed nothing extra is sent', () async {
      await container.read(appSettingsControllerProvider.future);
      await container.read(playerControllerProvider.notifier).open(['/a.mkv']);
      expect(
        engine.calls.map((c) => c.toString()),
        isNot(contains(startsWith('setRate'))),
      );
    });
  });

  group('sections', () {
    late AppDatabase db;
    late FakeEngine engine;
    late FakeLinkOpener links;
    late FakeFiles files;
    late Directory temp;

    setUp(() {
      db = AppDatabase.forTesting();
      engine = FakeEngine();
      links = FakeLinkOpener();
      files = FakeFiles();
      temp = Directory.systemTemp.createTempSync('lume_settings');
    });

    tearDown(() => temp.deleteSync(recursive: true));

    Future<void> settle(WidgetTester tester) async {
      await tester.runAsync(() => Future<void>.delayed(Duration.zero));
      await tester.pumpAndSettle();
    }

    Future<void> pump(WidgetTester tester, Widget child) async {
      tester.view.physicalSize = const Size(900, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            appDatabaseProvider.overrideWithValue(db),
            playerEngineProvider.overrideWithValue(engine),
            linkOpenerProvider.overrideWithValue(links),
            fileManagerProvider.overrideWithValue(files),
            logFolderProvider.overrideWith((ref) async => '/logs'),
            libraryServiceProvider.overrideWith((ref) => LibraryService(db)),
            libraryScanProgressProvider.overrideWith(
              (ref) => Stream.value(ScanProgress.idle),
            ),
          ],
          child: MaterialApp(
            theme: lumeTheme(),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(body: SingleChildScrollView(child: child)),
          ),
        ),
      );
      await settle(tester);
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    Future<AppSettings> saved(WidgetTester tester) async {
      final result = await tester.runAsync(SettingsService(db).loadAll);
      return (result! as Success<AppSettings, Object>).value;
    }

    List<String> calls() => engine.calls.map((c) => c.toString()).toList();

    testWidgets('Subtitles: show on open and sidecar files are saved; '
        'sidecar reaches mpv', (tester) async {
      await pump(tester, const SubtitleSettingsSection());
      expect(find.text('Subtitles'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings-show-subs')));
      await tester.tap(find.byKey(const Key('settings-sidecar')));
      await settle(tester);

      final settings = await saved(tester);
      expect(settings.subsEnabled, isFalse);
      expect(settings.subsAutoLoadSidecar, isFalse);
      expect(calls(), contains('setProperty([sub-auto, no])'));
      await close(tester);
    });

    testWidgets('Subtitles: a language is added and removed, and mpv '
        'hears the list', (tester) async {
      await pump(tester, const SubtitleSettingsSection());
      expect(find.text('1. English'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lang-add')).first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('French').last);
      await settle(tester);

      expect((await saved(tester)).subsPreferredLangs, ['en', 'fr']);
      expect(find.text('2. French'), findsOneWidget);
      expect(calls(), contains('setProperty([slang, en,eng,fr,fre,fra])'));

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('lang-en')),
          matching: find.byType(Icon),
        ),
      );
      await settle(tester);
      expect((await saved(tester)).subsPreferredLangs, ['fr']);
      expect(find.text('1. French'), findsOneWidget);
      await close(tester);
    });

    testWidgets('Subtitles: Reset look is off at the default look and '
        'puts a changed look back', (tester) async {
      await tester.runAsync(
        () =>
            SettingsService(db)
                .setSubsStyle(const SubtitleStyleSetting(size: 60)),
      );
      await pump(tester, const SubtitleLookBlock());
      OutlinedButton button() => tester.widget<OutlinedButton>(
        find.byKey(const Key('settings-reset-style')),
      );
      expect(button().onPressed, isNotNull);

      await tester.tap(find.byKey(const Key('settings-reset-style')));
      // The look is saved once changes stop (the player's own delay).
      await tester.pump(subtitleStyleSaveDelay);
      await settle(tester);
      expect((await saved(tester)).subsStyle, const SubtitleStyleSetting());
      expect(button().onPressed, isNull);
      await close(tester);
    });

    testWidgets('Audio: languages go to alang', (tester) async {
      await pump(tester, const AudioSettingsSection());
      expect(find.text('Audio & music'), findsOneWidget);
      expect(find.text('Open equalizer'), findsOneWidget);

      await tester.tap(find.byKey(const Key('lang-add')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Swahili').last);
      await settle(tester);

      expect((await saved(tester)).audioPreferredLangs, ['en', 'sw']);
      expect(calls(), contains('setProperty([alang, en,eng,sw,swa])'));
      await close(tester);
    });

    testWidgets('Library lists folders, marks a missing one and removes '
        'one after asking', (tester) async {
      final music = Directory(p.join(temp.path, 'Music'))..createSync();
      final gone = p.join(temp.path, 'Unplugged');
      await tester.runAsync(() async {
        await db.libraryDao.addFolder(music.path);
        await db.libraryDao.addFolder(gone);
      });
      await pump(tester, const LibrarySettingsSection());

      expect(find.text(music.path), findsOneWidget);
      expect(find.text(gone), findsOneWidget);
      expect(find.text('Folder not found'), findsOneWidget);

      final folders = await tester.runAsync(db.libraryDao.listFolders);
      final goneId = folders!.firstWhere((f) => f.path == gone).id;
      await tester.tap(find.byKey(Key('remove-folder-$goneId')));
      await tester.pumpAndSettle();
      expect(find.text('Remove Unplugged?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.text(gone), findsOneWidget);

      await tester.tap(find.byKey(Key('remove-folder-$goneId')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('confirm-ok')));
      await settle(tester);
      await settle(tester);
      expect(find.text(gone), findsNothing);
      expect(find.text(music.path), findsOneWidget);
      await close(tester);
    });

    testWidgets('Library with no folders says so and turns Rescan off', (
      tester,
    ) async {
      await pump(tester, const LibrarySettingsSection());
      expect(find.text('No music folders yet.'), findsOneWidget);
      expect(
        find.text(
          'No video folders yet. Add one and Lume sorts it into movies, '
          'shows and other videos.',
        ),
        findsOneWidget,
      );
      expect(
        tester
            .widget<ButtonStyleButton>(
              find.byKey(const Key('settings-rescan-videos')),
            )
            .onPressed,
        isNull,
      );
      final rescan = tester.widget<ButtonStyleButton>(
        find.byKey(const Key('settings-rescan')),
      );
      expect(rescan.onPressed, isNull);
      await close(tester);
    });

    testWidgets('About shows the version, opens GitHub, the log folder '
        'and the licenses', (tester) async {
      await pump(tester, const AboutSettingsSection());
      expect(find.text('Version 1.0.0'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings-source')));
      await settle(tester);
      expect(links.opened, [lumeSourceUrl]);

      await tester.tap(find.byKey(const Key('settings-logs')));
      await settle(tester);
      expect(files.revealed, [p.join('/logs', 'lume.log')]);

      files.works = false;
      await tester.tap(find.byKey(const Key('settings-logs')));
      await settle(tester);
      expect(find.text("Couldn't open that."), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings-licenses')));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(LicensePage), findsOneWidget);
      await close(tester);
    });

    testWidgets('Reset to defaults asks, resets and tells mpv', (tester) async {
      await tester.runAsync(() async {
        final service = SettingsService(db);
        await service.setHwdec('no');
        await service.setSeekStepS(30);
        await service.setOpenSubtitlesUsername('sam');
      });
      await pump(tester, const ResetSettingsButton());

      await tester.tap(find.byKey(const Key('settings-reset')));
      await tester.pumpAndSettle();
      expect(find.text('Reset every setting?'), findsOneWidget);
      await tester.tap(find.byKey(const Key('confirm-ok')));
      await settle(tester);
      await settle(tester);

      final settings = await saved(tester);
      expect(settings.hwdec, 'auto-safe');
      expect(settings.seekStepS, 10);
      expect(settings.openSubtitlesUsername, 'sam');
      expect(calls(), contains('setProperty([hwdec, auto-safe])'));
      expect(calls(), contains('setProperty([sub-auto, fuzzy])'));
      expect(calls(), contains('setProperty([slang, en,eng])'));
      expect(find.text('Settings are back to their defaults.'), findsOneWidget);
      expect(calls(), contains('setProperty([audio-device, auto])'));
      await close(tester);
    });

    testWidgets('Audio & music: the output list comes from mpv, and a pick '
        'is saved and sent (UX-11)', (tester) async {
      engine.properties['audio-device-list'] =
          '[{"name":"auto","description":"Autoselect device"}, '
          '{"name":"pulse/hdmi","description":"HDMI Output"}, '
          '{"name":"pulse/speakers","description":"Built-in Speakers"}]';
      await pump(tester, const AudioSettingsSection());
      expect(find.text('Output device'), findsOneWidget);
      expect(find.text('System default'), findsOneWidget);

      await tester.tap(find.byKey(const Key('settings-output')));
      await tester.pumpAndSettle();
      expect(find.text('Built-in Speakers'), findsOneWidget);
      await tester.tap(find.text('HDMI Output'));
      await settle(tester);

      expect((await saved(tester)).audioDevice, 'pulse/hdmi');
      expect(calls(), contains('setProperty([audio-device, pulse/hdmi])'));
      expect(find.text('HDMI Output'), findsOneWidget);
      await close(tester);
    });

    testWidgets('Audio & music: a saved output that is gone stays, marked', (
      tester,
    ) async {
      await tester.runAsync(
        () => SettingsService(db).setAudioDevice('alsa/usb'),
      );
      await pump(tester, const AudioSettingsSection());
      expect(find.text('alsa/usb (not connected)'), findsOneWidget);
      await close(tester);
    });

    testWidgets('Subtitles look: the preview follows the size, and the '
        'look is saved (UX-11)', (tester) async {
      await pump(tester, const SubtitleLookBlock());
      expect(find.text('This is how subtitles will look'), findsOneWidget);
      double fontSize() => tester
          .widget<Text>(find.text('This is how subtitles will look'))
          .style!
          .fontSize!;
      final before = fontSize();

      await tester.tap(find.byKey(const Key('look-color-#FFE14D')));
      await tester.pump();
      await tester.drag(
        find.descendant(
          of: find.byKey(const Key('look-size')),
          matching: find.byType(Slider),
        ),
        const Offset(120, 0),
      );
      await tester.pump(subtitleStyleSaveDelay);
      await settle(tester);

      expect(fontSize(), greaterThan(before));
      final style = (await saved(tester)).subsStyle;
      expect(style.color, '#FFE14D');
      expect(style.size, greaterThan(const SubtitleStyleSetting().size));
      await close(tester);
    });

    testWidgets('Library says how much music there is and when it was '
        'last read (UX-11)', (tester) async {
      await pump(tester, const LibrarySettingsSection());
      expect(find.text('0 songs in 0 albums'), findsOneWidget);
      expect(find.text('Not scanned yet'), findsOneWidget);
      await close(tester);

      db = AppDatabase.forTesting();
      await tester.runAsync(() async {
        final id = await db.libraryDao.addFolder(temp.path);
        await db.libraryDao.markScanned(id, DateTime.now());
      });
      await pump(tester, const LibrarySettingsSection());
      expect(find.textContaining('Last scanned Today'), findsOneWidget);
      await close(tester);
    });

    testWidgets('About opens the releases page and the shortcuts list, and '
        'Reset says all (UX-11)', (tester) async {
      await pump(tester, const AboutSettingsSection());
      expect(find.text('Reset all settings'), findsOneWidget);
      expect(
        find.text('Your library, playlists and OpenSubtitles sign-in stay.'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const Key('settings-updates')));
      await settle(tester);
      expect(links.opened, [lumeReleasesUrl]);

      await tester.tap(find.byKey(const Key('settings-shortcuts')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shortcuts-dialog')), findsOneWidget);
      expect(find.text('Ctrl+K'), findsOneWidget);
      expect(find.text('Search everything'), findsOneWidget);
      await tester.tap(find.byKey(const Key('shortcuts-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('shortcuts-dialog')), findsNothing);
      await close(tester);
    });
  });

  group('audio devices', () {
    test("mpv's list reads with auto first and each name once", () {
      expect(
        parseAudioDevices(
          '[{"name":"pulse","description":"Default (pulse)"}, '
          '{"name":"auto","description":"Autoselect device"}, '
          '{"name":"pulse","description":"again"},'
          '{"name":"alsa/x","description":""},{"oops":1}]',
        ),
        [
          (name: 'auto', description: 'Autoselect device'),
          (name: 'pulse', description: 'Default (pulse)'),
          (name: 'alsa/x', description: 'alsa/x'),
        ],
      );
      expect(parseAudioDevices(''), isEmpty);
      expect(parseAudioDevices('{"name":"x"}'), isEmpty);
    });

    test('the output field offers auto, the list and a missing saved one', () {
      const listed = [(name: 'pulse', description: 'Pulse')];
      expect(outputChoices(listed, 'auto'), ['auto', 'pulse']);
      expect(outputChoices(listed, 'pulse'), ['auto', 'pulse']);
      expect(outputChoices(listed, 'usb'), ['auto', 'pulse', 'usb']);
    });
  });

  test('LicenseRegistry gets the bundled notices', () async {
    final bundle = _FileBundle();
    registerThirdPartyLicenses(bundle);
    final names = <String>{};
    await for (final entry in LicenseRegistry.licenses) {
      names.addAll(entry.packages);
    }
    expect(names, containsAll(['mpv (libmpv)', 'alass', 'Plus Jakarta Sans']));
  });
}

/// Reads assets from the repo, as the app's bundle would.
class _FileBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async {
    final bytes = File(key).readAsBytesSync();
    return ByteData.sublistView(bytes);
  }
}
