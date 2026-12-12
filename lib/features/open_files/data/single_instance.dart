import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:windows_single_instance/windows_single_instance.dart';

/// Receives the arguments a second launch handed over.
typedef ForwardedArgs = void Function(List<String> args);

/// Keeps Lume to one window (docs/01 G4, docs/02 — single instance).
///
/// The first launch becomes the running instance and listens. A later
/// launch hands its arguments (file paths) to it and exits.
abstract interface class SingleInstance {
  /// Returns `true` when this process is the running instance; [onArgs]
  /// then gets the arguments of every later launch.
  ///
  /// Returns `false` when another instance is running and has been sent
  /// [args]; the caller should exit.
  Future<bool> claim(List<String> args, {required ForwardedArgs onArgs});

  /// Stops listening (tests, shutdown).
  Future<void> release();
}

/// The [SingleInstance] for the current platform: a named pipe on
/// Windows, a unix socket on Linux and macOS.
SingleInstance platformSingleInstance() => Platform.isWindows
    ? WindowsPipeSingleInstance()
    : UnixSocketSingleInstance(defaultSocketPath());

/// Socket path in the per-user runtime folder when there is one
/// (`XDG_RUNTIME_DIR`), else in the temp folder with the user's name.
String defaultSocketPath() {
  final env = Platform.environment;
  final runtime = env['XDG_RUNTIME_DIR'];
  final dir = runtime != null && runtime.isNotEmpty
      ? runtime
      : Directory.systemTemp.path;
  final user = env['USER'] ?? env['USERNAME'] ?? 'user';
  return p.join(dir, 'lume-$user.sock');
}

/// Windows: named pipe via windows_single_instance, which also brings
/// the running window to the front.
class WindowsPipeSingleInstance implements SingleInstance {
  /// Creates the Windows implementation.
  WindowsPipeSingleInstance({this.pipeName = 'lume-player'});

  /// Pipe name, unique to Lume.
  final String pipeName;

  @override
  Future<bool> claim(List<String> args, {required ForwardedArgs onArgs}) async {
    var handedOver = false;
    try {
      await WindowsSingleInstance.ensureSingleInstance(
        args,
        pipeName,
        onSecondWindow: onArgs,
        exitFunction: () async => handedOver = true,
      );
    } on Object catch (_) {
      // The pipe failed: better a second window than a lost file.
      return true;
    }
    return !handedOver;
  }

  @override
  Future<void> release() async {}
}

/// Linux and macOS: a unix domain socket at [socketPath]. Each launch
/// sends one line, its arguments as a JSON list.
class UnixSocketSingleInstance implements SingleInstance {
  /// Creates the unix implementation listening at [socketPath].
  UnixSocketSingleInstance(this.socketPath);

  /// Path of the socket file.
  final String socketPath;

  ServerSocket? _server;

  InternetAddress get _address =>
      InternetAddress(socketPath, type: InternetAddressType.unix);

  @override
  Future<bool> claim(List<String> args, {required ForwardedArgs onArgs}) async {
    if (await _send(args)) return false;
    final server = await _bind();
    if (server == null) {
      // Someone bound first: hand over to them, else run alone.
      return !await _send(args);
    }
    _server = server;
    server.listen((client) => _receive(client, onArgs));
    return true;
  }

  @override
  Future<void> release() async {
    final server = _server;
    _server = null;
    if (server == null) return;
    await server.close();
    final file = File(socketPath);
    if (file.existsSync()) file.deleteSync();
  }

  /// Sends [args] to a running instance; `false` when none answers.
  Future<bool> _send(List<String> args) async {
    try {
      final socket = await Socket.connect(
        _address,
        0,
        timeout: const Duration(seconds: 1),
      );
      socket.write('${jsonEncode(args)}\n');
      await socket.flush();
      await socket.close();
      return true;
    } on SocketException {
      return false;
    }
  }

  /// Binds the socket. A leftover file from a crashed run is removed
  /// first: nobody answered on it, so it is stale.
  Future<ServerSocket?> _bind() async {
    try {
      return await ServerSocket.bind(_address, 0);
    } on SocketException {
      try {
        final file = File(socketPath);
        if (file.existsSync()) file.deleteSync();
        return await ServerSocket.bind(_address, 0);
      } on Object catch (_) {
        return null;
      }
    }
  }

  void _receive(Socket client, ForwardedArgs onArgs) {
    utf8.decoder
        .bind(client)
        .transform(const LineSplitter())
        .listen(
          (line) {
            try {
              final decoded = jsonDecode(line);
              if (decoded is List) {
                onArgs([
                  for (final arg in decoded)
                    if (arg is String) arg,
                ]);
              }
            } on FormatException {
              // Not one of ours: ignore.
            }
          },
          onError: (Object _) {},
          cancelOnError: true,
        );
  }
}
