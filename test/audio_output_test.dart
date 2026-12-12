import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lume/data/db/database.dart' show AppDatabase;
import 'package:lume/features/video_player/application/audio_output_watcher.dart';
import 'package:lume/services/audio_output.dart';
import 'package:lume/services/fake_engine.dart';
import 'package:lume/services/output_delay_store.dart';
import 'package:lume/services/player_controller.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';
import 'package:media_kit/media_kit.dart' hide PlayerState;
import 'package:mocktail/mocktail.dart';

class MockPlayer extends Mock implements Player {}

/// Reports whatever output the test sets.
class FakeProbe implements AudioOutputProbe {
  AudioOutput output = AudioOutput.systemDefault;
  int calls = 0;

  @override
  Future<AudioOutput> current() async {
    calls++;
    return output;
  }
}

const _pactlSinks = '''
Sink #0
	State: SUSPENDED
	Name: rec
	Description: Null Output
	Driver: module-null-sink.c
Sink #1
	State: RUNNING
	Name: bluez_output.AA_BB.1
	Description: WH-1000XM4
	Driver: module-bluez5-device.c
''';

const _wpctl = '''
id 52, type PipeWire:Interface:Node
    alsa.card = "0"
  * node.description = "Built-in Audio Analog Stereo"
  * node.name = "alsa_output.pci-0000_00_1f.3.analog-stereo"
    node.nick = "ALC257 Analog"
''';

void main() {
  late FakeEngine engine;

  setUp(() {
    final player = MockPlayer();
    when(player.dispose).thenAnswer((_) async {});
    engine = FakeEngine(player: player);
  });

  tearDown(() => engine.dispose());

  group('parsing', () {
    test('stripAoPrefix keeps the system id', () {
      expect(stripAoPrefix('pulse/rec'), 'rec');
      expect(
        stripAoPrefix('wasapi/{0.0.0.00000000}.{abc}'),
        '{0.0.0.00000000}.{abc}',
      );
      expect(stripAoPrefix('auto'), 'auto');
    });

    test('parseMpvDeviceList maps name to description', () {
      final names = parseMpvDeviceList(
        '[{"name":"auto","description":"Autoselect device"}, '
        '{"name":"pulse/rec","description":"Null Output"}]',
      );
      expect(names['pulse/rec'], 'Null Output');
      expect(parseMpvDeviceList('not json'), isEmpty);
      expect(parseMpvDeviceList(''), isEmpty);
    });

    test('pactlSinkDescription finds the named sink', () {
      expect(
        pactlSinkDescription(_pactlSinks, 'bluez_output.AA_BB.1'),
        'WH-1000XM4',
      );
      expect(pactlSinkDescription(_pactlSinks, 'rec'), 'Null Output');
      expect(pactlSinkDescription(_pactlSinks, 'missing'), isNull);
    });

    test('parseWpctlInspect reads name and description', () {
      expect(
        parseWpctlInspect(_wpctl),
        const AudioOutput(
          'alsa_output.pci-0000_00_1f.3.analog-stereo',
          'Built-in Audio Analog Stereo',
        ),
      );
      expect(parseWpctlInspect('nothing here'), isNull);
    });
  });

  group('SystemAudioOutputProbe', () {
    test('uses the device picked in mpv first', () async {
      engine.properties
        ..['audio-device'] = 'pulse/rec'
        ..['audio-device-list'] =
            '[{"name":"pulse/rec","description":"Null Output"}]';
      final probe = SystemAudioOutputProbe(
        engine,
        os: 'linux',
        run: (_, _) async => fail('should not run commands'),
      );
      expect(await probe.current(), const AudioOutput('rec', 'Null Output'));
    });

    test('asks pactl for the default sink on Linux', () async {
      engine.properties['audio-device'] = 'auto';
      final probe = SystemAudioOutputProbe(
        engine,
        os: 'linux',
        run: (exe, args) async => switch (args.join(' ')) {
          'get-default-sink' => 'bluez_output.AA_BB.1\n',
          'list sinks' => _pactlSinks,
          _ => null,
        },
      );
      expect(
        await probe.current(),
        const AudioOutput('bluez_output.AA_BB.1', 'WH-1000XM4'),
      );
    });

    test('falls back to wpctl when pactl is missing', () async {
      final probe = SystemAudioOutputProbe(
        engine,
        os: 'linux',
        run: (exe, _) async => exe == 'wpctl' ? _wpctl : null,
      );
      expect((await probe.current()).label, 'Built-in Audio Analog Stereo');
    });

    test('uses the Windows default endpoint', () async {
      final probe = SystemAudioOutputProbe(
        engine,
        os: 'windows',
        windowsDefault: () => const AudioOutput('{id}', 'Headphones (BT)'),
      );
      expect(
        await probe.current(),
        const AudioOutput('{id}', 'Headphones (BT)'),
      );
    });

    test('reports System default when nothing answers', () async {
      final linux = SystemAudioOutputProbe(
        engine,
        os: 'linux',
        run: (_, _) async => null,
      );
      expect(await linux.current(), AudioOutput.systemDefault);
      final windows = SystemAudioOutputProbe(
        engine,
        os: 'windows',
        windowsDefault: () => throw Exception('no COM'),
      );
      expect(await windows.current(), AudioOutput.systemDefault);
      final mac = SystemAudioOutputProbe(engine, os: 'macos');
      expect(await mac.current(), AudioOutput.systemDefault);
    });
  });

  group('OutputDelayStore', () {
    late AppDatabase db;
    setUp(() => db = AppDatabase.forTesting());
    tearDown(() => db.close());

    test('saves, loads and removes per output', () async {
      final store = OutputDelayStore(db);
      expect(await store.delayFor('bt'), 0);
      await store.save('bt', 'Headphones', 180);
      await store.save('rec', 'Null Output', -20);
      expect(await store.delayFor('bt'), 180);
      expect((await store.all())['rec'], (label: 'Null Output', delayMs: -20));
      await store.save('bt', 'Headphones', 0);
      expect((await store.all()).keys, ['rec']);
      expect(
        await db.settingsDao.getRawValue(outputDelaysKey),
        '{"rec":{"label":"Null Output","delayMs":-20}}',
      );
    });
  });

  group('output delay', () {
    late AppDatabase db;
    late FakeProbe probe;
    late ProviderContainer container;

    List<String> calls() => engine.calls.map((c) => c.toString()).toList();
    PlayerController controller() =>
        container.read(playerControllerProvider.notifier);
    AudioOutputWatcher watcher() =>
        container.read(audioOutputWatcherProvider.notifier);

    setUp(() {
      db = AppDatabase.forTesting();
      probe = FakeProbe();
      container = ProviderContainer(
        overrides: [
          playerEngineProvider.overrideWithValue(engine),
          appDatabaseProvider.overrideWithValue(db),
          audioOutputProbeProvider.overrideWithValue(probe),
        ],
      )..read(audioOutputWatcherProvider);
    });

    tearDown(() async {
      container.dispose();
      await db.close();
    });

    test('mpv gets output + video delay on top of the pipeline', () async {
      await controller().setOutputDelay(150);
      await controller().setAudioDelay(-20);
      expect(calls().last, 'setProperty([audio-delay, 0.165])');
      await controller().setOutputDelay(9000);
      expect(container.read(playerControllerProvider).outputDelayMs, 5000);
    });

    test('setAudioOutput only re-applies when the delay changes', () async {
      await controller().setAudioOutput(const AudioOutput('a', 'A'), 0);
      expect(calls().where((c) => c.contains('audio-delay')), isEmpty);
      await controller().setAudioOutput(const AudioOutput('b', 'B'), 100);
      expect(calls().last, 'setProperty([audio-delay, 0.135])');
    });

    test(
      'a new output gets its saved delay, switching back restores',
      () async {
        await OutputDelayStore(db).save('bt', 'Headphones', 200);

        probe.output = const AudioOutput('rec', 'Null Output');
        await watcher().check();
        var player = container.read(playerControllerProvider);
        expect(player.audioOutput?.label, 'Null Output');
        expect(player.outputDelayMs, 0);

        probe.output = const AudioOutput('bt', 'Headphones');
        await watcher().check();
        player = container.read(playerControllerProvider);
        expect(player.audioOutput?.id, 'bt');
        expect(player.outputDelayMs, 200);
        expect(calls().last, 'setProperty([audio-delay, 0.235])');

        probe.output = const AudioOutput('rec', 'Null Output');
        await watcher().check();
        expect(container.read(playerControllerProvider).outputDelayMs, 0);
        expect(calls().last, 'setProperty([audio-delay, 0.035])');
      },
    );

    test('a renamed device keeps its delay', () async {
      probe.output = const AudioOutput('bt', 'Headphones');
      await watcher().check();
      await watcher().setDelay(120);
      probe.output = const AudioOutput('bt', 'My headphones');
      await watcher().check();
      final player = container.read(playerControllerProvider);
      expect(player.audioOutput?.label, 'My headphones');
      expect(player.outputDelayMs, 120);
    });

    test('setDelay and nudgeDelay save for the current output', () async {
      probe.output = const AudioOutput('bt', 'Headphones');
      await watcher().check();
      await watcher().setDelay(100);
      await watcher().nudgeDelay(10);
      expect(await OutputDelayStore(db).delayFor('bt'), 110);
      await watcher().setDelay(0);
      expect(await OutputDelayStore(db).all(), isEmpty);
    });
  });
}
