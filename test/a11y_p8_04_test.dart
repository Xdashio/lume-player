import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/app.dart';
import 'package:lume/core/router.dart';
import 'package:lume/core/theme/palette.dart';
import 'package:lume/core/theme/theme.dart';
import 'package:lume/core/theme/tokens.dart';
import 'package:lume/core/widgets/focus_ring.dart';
import 'package:lume/data/db/database.dart' show AppDatabase, Track;
import 'package:lume/data/secure_store.dart';
import 'package:lume/features/equalizer/presentation/eq_slider.dart';
import 'package:lume/features/music_library/application/music_playback.dart';
import 'package:lume/features/music_library/presentation/track_row.dart';
import 'package:lume/features/settings/presentation/music_section.dart';
import 'package:lume/l10n/generated/app_localizations.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/library_service.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:material_ui/material_ui.dart';

import 'support/music_seed.dart';

/// Records what the library asks to play.
class _RecordingMusic extends MusicPlaybackController {
  final played = <String>[];

  @override
  MusicPlayback build() => const MusicPlayback();

  @override
  Future<void> play(
    List<Track> tracks, {
    int index = 0,
    bool shuffle = false,
    math.Random? random,
  }) async => played.add(tracks[index].title);
}

/// WCAG contrast ratio of [a] over [b] (both opaque).
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

void main() {
  tearDown(
    () => FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.automatic,
  );

  group('contrast (docs/06: text 4.5:1 on panel)', () {
    final panel = Color.alphaBlend(LumeColors.panel, LumeColors.bg);
    final selected = Color.alphaBlend(
      LumeColors.accentMuted,
      LumeColors.surface,
    );

    test('every text colour clears 4.5:1 on panel and surface', () {
      for (final text in [
        LumeColors.textPrimary,
        LumeColors.textSecondary,
        LumeColors.textTertiary,
      ]) {
        expect(_contrast(text, panel), greaterThanOrEqualTo(4.5));
        expect(_contrast(text, LumeColors.surface), greaterThanOrEqualTo(4.5));
      }
    });

    test('the selected rail label clears 4.5:1 on its muted background', () {
      expect(
        _contrast(LumeColors.accentHover, selected),
        greaterThanOrEqualTo(4.5),
      );
      // The Lamp amber clears it too (D-02).
      expect(_contrast(LumeColors.accent, selected), greaterThanOrEqualTo(4.5));
    });

    test('filled buttons are neutral, with a label that clears 4.5:1', () {
      // D-02: amber is only for what plays; primary buttons are ink on
      // light (dark theme) or light on ink (light theme).
      for (final palette in [LumePalette.dark, LumePalette.light]) {
        expect(
          _contrast(palette.surface, palette.textPrimary),
          greaterThanOrEqualTo(4.5),
        );
        final style = lumeTheme(palette).filledButtonTheme.style!;
        expect(style.backgroundColor!.resolve({}), palette.textPrimary);
        expect(style.foregroundColor!.resolve({}), palette.surface);
      }
    });
  });

  group('focus ring', () {
    test('the theme puts a 2px accent ring outside focused buttons', () {
      final theme = lumeTheme();
      for (final style in [
        theme.iconButtonTheme.style,
        theme.textButtonTheme.style,
        theme.filledButtonTheme.style,
        theme.outlinedButtonTheme.style,
        theme.segmentedButtonTheme.style,
      ]) {
        final side = style!.side!.resolve({WidgetState.focused});
        expect(side!.color, LumeColors.accent);
        expect(side.width, LumeSizes.focusRing);
        expect(side.strokeAlign, BorderSide.strokeAlignOutside);
        // Segments and outlined buttons keep a hairline border when
        // unfocused (D-02, D-04).
        if (style != theme.segmentedButtonTheme.style &&
            style != theme.outlinedButtonTheme.style) {
          expect(style.side!.resolve({}), isNull);
        }
      }
    });

    test('a menu item shows focus by its fill', () {
      final style = lumeTheme().menuButtonTheme.style!;
      expect(
        style.backgroundColor!.resolve({WidgetState.focused}),
        LumePalette.dark.controlHover,
      );
      expect(style.backgroundColor!.resolve({}), Colors.transparent);
    });

    test('a focused switch outlines its track in accent', () {
      final theme = lumeTheme().switchTheme;
      expect(
        theme.trackOutlineColor!.resolve({WidgetState.focused}),
        LumeColors.accent,
      );
      expect(
        theme.trackOutlineWidth!.resolve({WidgetState.focused}),
        LumeSizes.focusRing,
      );
    });

    Future<FocusNode> pumpRing(WidgetTester tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: Material(
            child: Center(
              child: FocusRing(
                child: InkWell(
                  focusNode: node,
                  onTap: () {},
                  child: const SizedBox(width: 40, height: 40),
                ),
              ),
            ),
          ),
        ),
      );
      return node;
    }

    testWidgets('shows for keyboard focus only', (tester) async {
      final node = await pumpRing(tester);
      final ring = find.byKey(const ValueKey('focus-ring'));

      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTouch;
      node.requestFocus();
      await tester.pump();
      expect(ring, findsNothing);

      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      await tester.pump();
      expect(ring, findsOneWidget);
      // 2px outside the 40×40 element.
      expect(tester.getSize(ring), const Size(44, 44));

      node.unfocus();
      await tester.pump();
      expect(ring, findsNothing);
    });

    testWidgets('FocusTapTarget: Enter activates, Space does not', (
      tester,
    ) async {
      var taps = 0;
      final node = FocusNode();
      addTearDown(node.dispose);
      await tester.pumpWidget(
        MaterialApp(
          home: FocusTapTarget(
            onActivate: () => taps++,
            child: Focus(focusNode: node, child: const SizedBox(height: 44)),
          ),
        ),
      );
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.numpadEnter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      expect(taps, 2);
    });
  });

  group('the app', () {
    late AppDatabase db;
    late Directory dir;
    late _RecordingMusic music;

    setUp(() {
      db = AppDatabase.forTesting();
      dir = Directory.systemTemp.createTempSync('lume_a11y_');
      music = _RecordingMusic();
    });

    tearDown(() => dir.deleteSync(recursive: true));

    Future<void> pumpApp(WidgetTester tester) async {
      tester.view
        ..physicalSize = const Size(1280, 800)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.runAsync(() => seedLibrary(db));
      final router = createRouter();
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            playerEngineProvider.overrideWithValue(FakeEngine()),
            secureStoreProvider.overrideWithValue(MemorySecureStore()),
            appDatabaseProvider.overrideWithValue(db),
            coverArtDirProvider.overrideWith((ref) async => dir.path),
            musicPlaybackProvider.overrideWith(() => music),
          ],
          child: LumeApp(router: router),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> close(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(Duration.zero);
      await tester.runAsync(db.close);
    }

    Future<void> open(WidgetTester tester, String page) async {
      await tester.tap(find.text(page).first);
      await tester.pumpAndSettle();
    }

    testWidgets('Music and Settings meet the label and contrast guidelines', (
      tester,
    ) async {
      final semantics = tester.ensureSemantics();
      await pumpApp(tester);
      for (final page in ['Songs', 'Settings']) {
        await open(tester, page);
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }
      semantics.dispose();
      await close(tester);
    });

    testWidgets('Tab reaches the songs; Enter plays and Shift+F10 opens '
        'the song menu', (tester) async {
      FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.alwaysTraditional;
      await pumpApp(tester);
      await open(tester, 'Songs');

      bool onRow() =>
          FocusManager.instance.primaryFocus?.context
              ?.findAncestorWidgetOfExactType<TrackRow>() !=
          null;
      var tabs = 0;
      while (!onRow() && tabs < 40) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        tabs++;
      }
      expect(onRow(), isTrue, reason: 'no song row took focus');
      expect(find.byKey(const ValueKey('focus-ring')), findsOneWidget);
      final first = FocusManager.instance.primaryFocus!.context!
          .findAncestorWidgetOfExactType<TrackRow>()!
          .track
          .title;

      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pump();
      expect(music.played, [first]);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.f10);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await tester.pumpAndSettle();
      expect(find.text('Play next'), findsOneWidget);

      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      await close(tester);
    });

    testWidgets('reduce motion stops the sidebar highlight animating', (
      tester,
    ) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await pumpApp(tester);

      final rail = tester.widgetList<AnimatedContainer>(
        find.ancestor(
          of: find.text('Recent'),
          matching: find.byType(AnimatedContainer),
        ),
      );
      expect(rail.first.duration, Duration.zero);
      await close(tester);
    });
  });

  testWidgets('equalizer bands move 1 dB per arrow key', (tester) async {
    var value = 0.5;
    await tester.pumpWidget(
      MaterialApp(
        home: StatefulBuilder(
          builder: (context, setState) => Center(
            child: SizedBox(
              height: 160,
              child: EqSlider(
                value: value,
                onChanged: (v) => setState(() => value = v),
                semanticLabel: '60 Hz',
              ),
            ),
          ),
        ),
      ),
    );
    await tester.sendKeyEvent(LogicalKeyboardKey.tab);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(value * 24 - 12, closeTo(2, 1e-9));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(value * 24 - 12, closeTo(1, 1e-9));
  });

  testWidgets('the Gapless switch is read out with its name', (tester) async {
    final db = AppDatabase.forTesting();
    final semantics = tester.ensureSemantics();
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

    final node = tester.getSemantics(find.byType(Switch));
    expect(node.label, contains('Gapless playback'));

    semantics.dispose();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(Duration.zero);
    await tester.runAsync(db.close);
  });
}
