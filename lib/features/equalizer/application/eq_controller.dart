import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lume/features/equalizer/application/eq_filter.dart';
import 'package:lume/services/player_service.dart';
import 'package:lume/services/settings_service.dart';

/// The equalizer's adjustable state: whether it is on, the chosen preset,
/// the 10 band gains (dB) and the preamp (dB).
@immutable
class EqState {
  EqState({
    this.enabled = false,
    this.preset = 'Flat',
    List<double>? bands,
    this.preamp = 0,
  }) : bands = bands ?? List<double>.filled(eqBandCount, 0);

  /// Whether the equalizer is enabled.
  final bool enabled;

  /// Name of the active preset.
  final String preset;

  /// Gain per band, in dB, in [eqBandFrequencies] order.
  final List<double> bands;

  /// Preamp gain, in dB.
  final double preamp;

  EqState copyWith({
    bool? enabled,
    String? preset,
    List<double>? bands,
    double? preamp,
  }) {
    return EqState(
      enabled: enabled ?? this.enabled,
      preset: preset ?? this.preset,
      bands: bands ?? this.bands,
      preamp: preamp ?? this.preamp,
    );
  }
}

/// Debounced equalizer controller (docs/04 — Equalizer).
///
/// Persists `eq.*` settings and applies the mpv `af` filter
/// [debounceDelay] after the last change, so slider motion does not hit
/// mpv on every step.
class EqController extends Notifier<EqState> {
  /// How long the sliders stay still before the filter is applied to mpv.
  static const debounceDelay = Duration(milliseconds: 150);

  Timer? _debounceTimer;

  PlayerService get _service => ref.read(playerServiceProvider);

  @override
  EqState build() {
    // Load persisted settings asynchronously; defaults show until then.
    _loadSettings();
    return EqState();
  }

  Future<void> _loadSettings() async {
    final settings = await ref.read(appSettingsControllerProvider.future);
    if (!ref.mounted) return;
    state = EqState(
      enabled: settings.eqEnabled,
      preset: settings.eqPreset,
      bands: settings.eqBands,
      preamp: settings.eqPreamp,
    );
  }

  /// Restarts the debounce and applies the filter to mpv when it settles.
  void _apply() {
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDelay, () {
      _debounceTimer = null;
      final s = state;
      if (!s.enabled) {
        unawaited(_service.clearEqualizer());
      } else {
        unawaited(_service.setEqualizer(s.bands, s.preamp));
      }
    });
  }

  /// Turns the equalizer on or off.
  Future<void> setEnabled(bool value) async {
    await ref
        .read(appSettingsControllerProvider.notifier)
        .setEqEnabled(enabled: value);
    state = state.copyWith(enabled: value);
    _apply();
  }

  /// Switches to [value] preset, loading its bands and preamp.
  Future<void> setPreset(String value) async {
    await ref.read(appSettingsControllerProvider.notifier).setEqPreset(value);
    final preset = eqPresetByName(value);
    state = state.copyWith(
      preset: value,
      bands: List.unmodifiable(preset.bands),
      preamp: preset.preamp,
    );
    _apply();
  }

  /// Sets band [index] to [value] dB (clamped).
  Future<void> setBand(int index, double value) async {
    final bands = List<double>.from(state.bands)..[index] = clampBand(value);
    await ref.read(appSettingsControllerProvider.notifier).setEqBands(bands);
    state = state.copyWith(bands: List.unmodifiable(bands));
    _apply();
  }

  /// Sets the preamp to [value] dB (clamped).
  Future<void> setPreamp(double value) async {
    final preamp = clampPreamp(value);
    await ref.read(appSettingsControllerProvider.notifier).setEqPreamp(preamp);
    state = state.copyWith(preamp: preamp);
    _apply();
  }

  /// Resets to Flat: off, no bands, no preamp.
  Future<void> reset() async {
    await ref.read(appSettingsControllerProvider.notifier).setEqPreset('Flat');
    await ref
        .read(appSettingsControllerProvider.notifier)
        .setEqBands(List<double>.filled(eqBandCount, 0));
    await ref.read(appSettingsControllerProvider.notifier).setEqPreamp(0);
    state = EqState();
    _apply();
  }
}

/// Provides the [EqController] over the active settings and player service.
final eqControllerProvider = NotifierProvider<EqController, EqState>(
  EqController.new,
);
