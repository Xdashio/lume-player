import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/core/errors.dart';
import 'package:lume/core/result.dart';
import 'package:lume/services/eq_filter.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';

/// The equalizer as the dialog shows it: on or off, the preset, the 10
/// band gains and the preamp (dB).
@immutable
class EqState {
  EqState({
    this.enabled = false,
    this.preset = 'Flat',
    List<double>? bands,
    this.preamp = 0,
  }) : bands = List.unmodifiable(bands ?? List<double>.filled(eqBandCount, 0));

  final bool enabled;

  /// A preset name, or [eqCustomPreset] once a slider was moved by hand.
  final String preset;

  /// Gain per band, in [eqBandFrequencies] order.
  final List<double> bands;
  final double preamp;

  EqState copyWith({
    bool? enabled,
    String? preset,
    List<double>? bands,
    double? preamp,
  }) => EqState(
    enabled: enabled ?? this.enabled,
    preset: preset ?? this.preset,
    bands: bands ?? this.bands,
    preamp: preamp ?? this.preamp,
  );
}

/// The equalizer (docs/04 · Equalizer).
///
/// A change shows at once; mpv's `af` filter and the `eq.*` settings are
/// written [debounceDelay] after the last change, so a slider drag doesn't
/// hit mpv or the database on every step. [restore] puts the saved
/// equalizer back on mpv at launch.
class EqController extends Notifier<EqState> {
  /// How long the sliders stay still before mpv and the settings follow.
  static const debounceDelay = Duration(milliseconds: 150);

  Timer? _debounce;

  @override
  EqState build() {
    ref.onDispose(() => _debounce?.cancel());
    return EqState();
  }

  /// Loads the saved equalizer and applies it to mpv right away. Run once
  /// at launch; the filter then stays on for every file played.
  Future<void> restore() async {
    final settings = await ref.read(appSettingsControllerProvider.future);
    if (!ref.mounted) return;
    final bands = settings.eqBands.length == eqBandCount
        ? [for (final g in settings.eqBands) clampBand(g)]
        : null;
    state = EqState(
      enabled: settings.eqEnabled,
      preset: settings.eqPreset,
      bands: bands,
      preamp: clampPreamp(settings.eqPreamp),
    );
    await _applyToMpv();
  }

  /// Turns the equalizer on or off.
  Future<Result<void, LumeError>> setEnabled({required bool enabled}) =>
      _change(state.copyWith(enabled: enabled));

  /// Switches to the preset called [name], taking its bands and preamp.
  /// Picking a preset turns the equalizer on (UX-10), since that is why
  /// anyone picks one.
  Future<Result<void, LumeError>> setPreset(String name) {
    final preset = eqPresetByName(name);
    if (preset == null) return Future.value(const Result.success(null));
    return _change(
      state.copyWith(
        enabled: true,
        preset: preset.name,
        bands: preset.bands,
        preamp: preset.preamp,
      ),
    );
  }

  /// Sets band [index] to [value] dB (kept within ±12); the preset becomes
  /// [eqCustomPreset]. Moving a band turns the equalizer on (UX-10).
  Future<Result<void, LumeError>> setBand(int index, double value) {
    final bands = [...state.bands]..[index] = clampBand(value);
    return _change(
      state.copyWith(enabled: true, preset: eqCustomPreset, bands: bands),
    );
  }

  /// Sets the preamp to [value] dB (kept within ±12); the preset becomes
  /// [eqCustomPreset]. Moving it turns the equalizer on (UX-10).
  Future<Result<void, LumeError>> setPreamp(double value) => _change(
    state.copyWith(
      enabled: true,
      preset: eqCustomPreset,
      preamp: clampPreamp(value),
    ),
  );

  /// Back to Flat. Leaves the on/off switch as it is.
  Future<Result<void, LumeError>> reset() =>
      _change(EqState(enabled: state.enabled));

  /// Shows [next] now; applies and saves it once changes settle. The
  /// result is the save's, so the dialog can say when it failed.
  Future<Result<void, LumeError>> _change(EqState next) {
    state = next;
    _debounce?.cancel();
    // Every change made before the settle answers with that one save.
    final settled = Completer<Result<void, LumeError>>();
    _waiting.add(settled);
    _debounce = Timer(debounceDelay, () async {
      _debounce = null;
      final waiting = [..._waiting];
      _waiting.clear();
      await _applyToMpv();
      final saved = await _save(state);
      for (final c in waiting) {
        c.complete(saved);
      }
    });
    return settled.future;
  }

  final _waiting = <Completer<Result<void, LumeError>>>[];

  Future<void> _applyToMpv() async {
    final service = ref.read(playerServiceProvider);
    final s = state;
    if (s.enabled) {
      await service.setEqualizer(s.bands, s.preamp);
    } else {
      await service.clearEqualizer();
    }
  }

  Future<Result<void, LumeError>> _save(EqState s) async {
    final settings = ref.read(appSettingsControllerProvider.notifier);
    for (final write in [
      () => settings.setEqEnabled(enabled: s.enabled),
      () => settings.setEqPreset(s.preset),
      () => settings.setEqBands(s.bands),
      () => settings.setEqPreamp(s.preamp),
    ]) {
      final result = await write();
      if (result.isFailure) return result;
    }
    return const Result.success(null);
  }
}

/// The app's equalizer.
final eqControllerProvider = NotifierProvider<EqController, EqState>(
  EqController.new,
);
