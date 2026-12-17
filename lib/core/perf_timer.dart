/// Timings for the targets in docs/01 (Non-functional requirements),
/// written to the log so a release build can be measured without
/// DevTools attached (P8-05).
library;

/// Milestones from the start of `main()` to the first frame.
///
/// [start] runs first thing in `main()`; each [mark] records how long
/// after that a step finished, and [summary] gives them as one log line.
class StartupTimer {
  StartupTimer._();

  static final Stopwatch _clock = Stopwatch();
  static final List<(String, int)> _marks = [];

  /// Starts the clock. Calling it again starts over.
  static void start() {
    _marks.clear();
    _clock
      ..reset()
      ..start();
  }

  /// Records that [step] finished now.
  static void mark(String step) =>
      _marks.add((step, _clock.elapsedMilliseconds));

  /// Milliseconds since [start].
  static int get elapsedMs => _clock.elapsedMilliseconds;

  /// The milestones so far, such as `database 40 ms, first frame 310 ms`.
  static String summary() =>
      [for (final (step, ms) in _marks) '$step $ms ms'].join(', ');
}

/// Times one open, from the call to the first decoded frame.
///
/// [begin] when a file is asked for; [finish] returns the milliseconds
/// once, on the first frame after that, and null otherwise (music, or a
/// second size change during the same file).
class OpenTimer {
  final Stopwatch _clock = Stopwatch();

  /// Starts timing a new open.
  void begin() => _clock
    ..reset()
    ..start();

  /// Stops the clock and returns the time taken, or null when no open
  /// is being timed.
  int? finish() {
    if (!_clock.isRunning) return null;
    _clock.stop();
    return _clock.elapsedMilliseconds;
  }

  /// Stops without a result (the open failed or was replaced).
  void cancel() => _clock.stop();
}

/// Frame times, summed up every few seconds while Lume runs with
/// `LUME_PERF=1` in its environment (P8-05: proves the UI stays smooth
/// during a scan or while scrolling).
///
/// Build time is Lume's own work on the UI thread; raster time is
/// drawing, which depends on the graphics card.
class FrameStats {
  final List<int> _buildUs = [];
  final List<int> _rasterUs = [];

  /// Adds one frame's build and raster times in microseconds.
  void add({required int buildUs, required int rasterUs}) {
    _buildUs.add(buildUs);
    _rasterUs.add(rasterUs);
  }

  /// Frames so far.
  int get count => _buildUs.length;

  /// A line such as `120 frames; build median 2.1 ms, 90% 3.0 ms, worst
  /// 9.2 ms; raster median 4.0 ms, 90% 5.5 ms, worst 12.0 ms`, then
  /// starts over. Null with no frames.
  String? takeSummary() {
    if (_buildUs.isEmpty) return null;
    final line =
        '${_buildUs.length} frames; build ${_spread(_buildUs)}; '
        'raster ${_spread(_rasterUs)}';
    _buildUs.clear();
    _rasterUs.clear();
    return line;
  }

  static String _spread(List<int> values) {
    final sorted = [...values]..sort();
    String ms(int us) => (us / 1000).toStringAsFixed(1);
    final p90 = sorted[(sorted.length * 0.9).floor()];
    return 'median ${ms(sorted[sorted.length ~/ 2])} ms, '
        '90% ${ms(p90)} ms, worst ${ms(sorted.last)} ms';
  }
}
