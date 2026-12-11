import 'dart:async';
import 'dart:io';

import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'logging_service.g.dart';

/// Maximum size of a single log file in bytes (1 MB).
const _maxLogFileSize = 1024 * 1024;

/// Maximum number of rotated log files to keep (5 files total:
/// lume.log + 4 rotated).
const _maxLogFiles = 5;

/// Log levels matching standard conventions.
enum LogLevel { debug, info, warning, error }

/// Reactive Riverpod controller for logging.
@Riverpod(keepAlive: true)
LoggingService loggingService(Ref ref) {
  return LoggingService();
}

/// Centralized logging service with file rotation.
///
/// Writes to `appSupport/logs/lume.log` with 5×1MB rotation.
/// Log format: `[YYYY-MM-DD HH:mm:ss.mmm] LEVEL [service] message`
class LoggingService {
  /// Creates a [LoggingService] with an optional custom log directory.
  LoggingService({this._logDir});

  final Directory? _logDir;
  File? _logFile;
  IOSink? _logSink;
  bool _initialized = false;
  final _buffer = StringBuffer();
  Timer? _flushTimer;
  Future<void> _writeLock = Future.value();
  int _bytesWritten = 0;

  /// Initializes the logging service and opens the log file.
  Future<Result<void, LumeError>> initialize() async {
    if (_initialized) return const Result.success(null);

    try {
      final logDir =
          _logDir ??
          Directory(
            p.join((await getApplicationSupportDirectory()).path, 'logs'),
          );
      await logDir.create(recursive: true);

      _logFile = File(p.join(logDir.path, 'lume.log'));
      await _rotateIfNeeded();
      _logSink = _logFile!.openWrite(mode: FileMode.append);
      _initialized = true;

      // Periodically flush buffer to disk.
      _flushTimer = Timer.periodic(const Duration(seconds: 5), (_) => _flush());

      // Log startup message.
      unawaited(
        _writeRaw('[${_now()}] INFO [logging] Logging service initialized'),
      );
      return const Result.success(null);
    } on Object catch (e) {
      return Result.failure(
        LumeError(
          code: LumeErrorCode.database,
          message: 'Failed to initialize logging service',
          cause: e,
        ),
      );
    }
  }

  /// Logs a debug message.
  Future<void> debug(String service, String message) =>
      _log(LogLevel.debug, service, message);

  /// Logs an info message.
  Future<void> info(String service, String message) =>
      _log(LogLevel.info, service, message);

  /// Logs a warning message.
  Future<void> warning(String service, String message) =>
      _log(LogLevel.warning, service, message);

  /// Logs an error message with optional error and stack trace.
  Future<void> error(
    String service,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) async {
    var fullMessage = message;
    if (error != null) {
      fullMessage += ' | error: $error';
    }
    if (stackTrace != null) {
      fullMessage += ' | stack: $stackTrace';
    }
    await _log(LogLevel.error, service, fullMessage);
  }

  /// Shuts down the logging service, flushing buffers and closing the file.
  Future<void> dispose() async {
    _flushTimer?.cancel();
    _flush();
    try {
      await _logSink?.close();
    } catch (_) {
      // Ignore errors if sink was already closed during rotation.
    }
    _logSink = null;
    _logFile = null;
    _initialized = false;
  }

  Future<void> _log(LogLevel level, String service, String message) async {
    if (!_initialized) {
      // Buffer until initialized.
      _buffer.writeln(
        '[${_now()}] ${level.name.toUpperCase()} [$service] $message',
      );
      return;
    }
    await _writeRaw(
      '[${_now()}] ${level.name.toUpperCase()} [$service] $message',
    );
  }

  Future<void> _writeRaw(String line) async {
    await _writeLock;
    if (!_initialized || _logSink == null) return;
    try {
      _logSink!.writeln(line);
      _bytesWritten += line.length + 1; // +1 for newline
    } on Exception {
      // Sink was closed during rotation, skip this write.
      return;
    }
    unawaited(_rotateIfNeeded());
  }

  void _flush() {
    if (!_initialized) return;
    if (_buffer.isNotEmpty) {
      for (final line in _buffer.toString().split('\n')) {
        if (line.isNotEmpty) {
          _logSink?.writeln(line);
        }
      }
      _buffer.clear();
    }
  }

  Future<void> _rotateIfNeeded() async {
    if (_logFile == null || !_logFile!.existsSync()) return;
    if (_bytesWritten < _maxLogFileSize) return;

    // Acquire write lock to prevent concurrent writes during rotation.
    final lockCompleter = Completer<void>();
    _writeLock = lockCompleter.future;

    try {
      // Close current sink before rotation.
      await _logSink?.close();

      // Rotate existing files: lume.log.4 -> lume.log.5 (deleted),
      // lume.log.3 -> lume.log.4, etc.
      for (var i = _maxLogFiles - 1; i >= 1; i--) {
        final src = File('${_logFile!.path}.$i');
        final dst = File('${_logFile!.path}.${i + 1}');
        if (src.existsSync()) {
          if (i == _maxLogFiles - 1) {
            src.deleteSync(); // Drop the oldest.
          } else {
            src.renameSync(dst.path);
          }
        }
      }

      // Rotate current lume.log -> lume.log.1
      _logFile!.renameSync('${_logFile!.path}.1');

      // Reopen new lume.log.
      _logSink = _logFile!.openWrite(mode: FileMode.append);
      _bytesWritten = 0;
    } finally {
      // Release the old lock to allow pending writes to proceed.
      lockCompleter.complete();
    }
  }

  String _now() {
    final now = DateTime.now();
    return '${now.year.toString().padLeft(4, '0')}-'
        '${now.month.toString().padLeft(2, '0')}-'
        '${now.day.toString().padLeft(2, '0')} '
        '${now.hour.toString().padLeft(2, '0')}:'
        '${now.minute.toString().padLeft(2, '0')}:'
        '${now.second.toString().padLeft(2, '0')}.'
        '${now.millisecond.toString().padLeft(3, '0')}';
  }
}
