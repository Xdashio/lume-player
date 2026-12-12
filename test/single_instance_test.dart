@TestOn('linux || mac-os')
library;

import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lume/features/open_files/data/single_instance.dart';

void main() {
  late Directory dir;
  late String socketPath;
  final instances = <SingleInstance>[];

  UnixSocketSingleInstance make() {
    final instance = UnixSocketSingleInstance(socketPath);
    instances.add(instance);
    return instance;
  }

  setUp(() {
    dir = Directory.systemTemp.createTempSync('lume_si_');
    socketPath = '${dir.path}/lume.sock';
  });

  tearDown(() async {
    for (final instance in instances) {
      await instance.release();
    }
    instances.clear();
    dir.deleteSync(recursive: true);
  });

  test('the first launch runs; a second hands its files over', () async {
    final received = Completer<List<String>>();
    final first = await make().claim([], onArgs: received.complete);
    expect(first, isTrue);

    final second = await make().claim([
      '/films/a.mkv',
      '/films/b c.mp4',
    ], onArgs: (_) => fail('the second launch must not listen'));

    expect(second, isFalse);
    expect(await received.future.timeout(const Duration(seconds: 2)), [
      '/films/a.mkv',
      '/films/b c.mp4',
    ]);
  });

  test('every later launch reaches the running one', () async {
    final received = StreamController<List<String>>();
    await make().claim([], onArgs: received.add);

    await make().claim(['/a.mkv'], onArgs: (_) {});
    await make().claim(['/b.mkv'], onArgs: (_) {});

    expect(
      await received.stream
          .take(2)
          .toList()
          .timeout(const Duration(seconds: 2)),
      [
        ['/a.mkv'],
        ['/b.mkv'],
      ],
    );
  });

  test('a stale socket file from a crash is replaced', () async {
    // A plain file where the socket should be: nobody answers on it.
    File(socketPath).writeAsStringSync('');

    final first = await make().claim([], onArgs: (_) {});

    expect(first, isTrue);
    expect(
      FileSystemEntity.typeSync(socketPath),
      FileSystemEntityType.unixDomainSock,
    );
  });

  test('garbage on the socket is ignored', () async {
    final received = <List<String>>[];
    await make().claim([], onArgs: received.add);

    final socket = await Socket.connect(
      InternetAddress(socketPath, type: InternetAddressType.unix),
      0,
    );
    socket.write('not json\n{"a":1}\n');
    await socket.flush();
    await socket.close();
    await make().claim(['/ok.mkv'], onArgs: (_) {});
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(received, [
      ['/ok.mkv'],
    ]);
  });

  test('default socket path is per user', () {
    final path = defaultSocketPath();
    expect(path, endsWith('.sock'));
    expect(path, contains('lume-'));
  });
}
