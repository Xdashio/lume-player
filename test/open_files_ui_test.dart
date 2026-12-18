import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lume/app.dart';
import 'package:lume/features/home/presentation/home_screen.dart';
import 'package:lume/features/open_files/application/open_files_controller.dart';
import 'package:lume/features/open_files/data/file_picker.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/player_service.dart';
import 'package:material_ui/material_ui.dart';

class FakePicker implements FilePicker {
  @override
  Future<String?> pickFolder() async => null;

  @override
  Future<String?> pickPlaylistFile({required String label}) async => null;

  @override
  Future<String?> savePlaylistFile({required String suggestedName}) async =>
      null;

  List<String> result = const [];
  int calls = 0;

  @override
  Future<List<String>> pickVideos({required String label}) async {
    calls++;
    return result;
  }

  @override
  Future<List<String>> pickSubtitles({required String label}) async {
    calls++;
    return result;
  }
}

/// Stands in for the player route: the real one needs libmpv.
class PlayerStandIn extends StatelessWidget {
  const PlayerStandIn({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(body: Text('player'));
}

/// Sends desktop_drop's platform messages, as the plugin does.
Future<void> drop(WidgetTester tester, List<String> paths) async {
  const codec = StandardMethodCodec();
  Future<void> send(String method, Object arguments) =>
      tester.binding.defaultBinaryMessenger.handlePlatformMessage(
        'desktop_drop',
        codec.encodeMethodCall(MethodCall(method, arguments)),
        (_) {},
      );
  final center = tester.getCenter(find.byType(HomeWelcome));
  await send('entered', [center.dx, center.dy]);
  await tester.pump();
  await send('performOperation', paths);
}

void main() {
  late Directory dir;
  late FakeEngine engine;
  late FakePicker picker;
  late GoRouter router;

  String file(String name) {
    final f = File('${dir.path}/$name')..writeAsStringSync('x');
    return f.path;
  }

  Future<void> pumpApp(WidgetTester tester) async {
    final container = ProviderContainer(
      overrides: [
        playerEngineProvider.overrideWithValue(engine),
        filePickerProvider.overrideWithValue(picker),
      ],
    );
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: LumeApp(router: router),
      ),
    );
    await tester.pumpAndSettle();
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lume_ui_');
    engine = FakeEngine();
    picker = FakePicker();
    router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
        GoRoute(path: '/player', builder: (_, _) => const PlayerStandIn()),
      ],
    );
  });

  tearDown(() {
    router.dispose();
    dir.deleteSync(recursive: true);
  });

  testWidgets('Home welcomes with Open file and Ctrl+O, no box', (
    tester,
  ) async {
    await pumpApp(tester);

    expect(find.byType(HomeWelcome), findsOneWidget);
    expect(
      find.text('Drop a video anywhere here, or open one.'),
      findsOneWidget,
    );
    expect(find.text('Add music folder'), findsOneWidget);
    expect(find.text('Open file'), findsOneWidget);
    expect(find.text('(Ctrl+O)'), findsOneWidget);
  });

  testWidgets('Open file plays the pick and shows the player', (tester) async {
    final video = file('film.mkv');
    picker.result = [video];
    await pumpApp(tester);

    await tester.tap(find.text('Open file'));
    await tester.pumpAndSettle();

    expect(picker.calls, 1);
    expect(engine.calls.single.toString(), 'open([[$video], 0])');
    expect(find.byType(PlayerStandIn), findsOneWidget);
  });

  testWidgets('Ctrl+O opens the file dialog', (tester) async {
    await pumpApp(tester);

    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyO);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();

    expect(picker.calls, 1);
    expect(find.byType(HomeScreen), findsOneWidget, reason: 'cancelled');
  });

  testWidgets('dropping a video on Home plays it', (tester) async {
    final video = file('film.mp4');
    await pumpApp(tester);

    await drop(tester, [video]);
    await tester.pumpAndSettle();

    expect(engine.calls.single.toString(), 'open([[$video], 0])');
    expect(find.byType(PlayerStandIn), findsOneWidget);
  });

  testWidgets('dragging over Home makes its edges glow', (tester) async {
    await pumpApp(tester);
    const codec = StandardMethodCodec();
    final center = tester.getCenter(find.byType(HomeWelcome));

    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'desktop_drop',
      codec.encodeMethodCall(MethodCall('entered', [center.dx, center.dy])),
      (_) {},
    );
    await tester.pump();

    expect(find.text('Drop to play'), findsOneWidget);
    expect(find.byKey(const Key('home-drop-glow')), findsOneWidget);

    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      'desktop_drop',
      codec.encodeMethodCall(const MethodCall('exited')),
      (_) {},
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('home-drop-glow')), findsNothing);
    expect(find.text('Open file'), findsOneWidget);
  });

  testWidgets('dropping a non-video shows a toast and stays on Home', (
    tester,
  ) async {
    await pumpApp(tester);

    await drop(tester, [file('notes.txt')]);
    await tester.pumpAndSettle();

    expect(engine.calls, isEmpty);
    expect(find.text("Lume can't open that type of file."), findsOneWidget);
    expect(find.byType(HomeScreen), findsOneWidget);
  });

  testWidgets('files opened from outside the UI also show the player', (
    tester,
  ) async {
    final video = file('film.mkv');
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );

    // As main.dart does for the command line and a second launch.
    await tester.runAsync(
      () => container.read(openFilesControllerProvider.notifier).openPaths([
        video,
      ]),
    );
    await tester.pumpAndSettle();

    expect(find.byType(PlayerStandIn), findsOneWidget);
  });
}
