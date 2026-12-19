import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/constants/app_constants.dart';
import '../core/utils/throttle.dart';
import '../models/strip_state.dart';
import '../services/animation/animation_engine.dart';
import '../services/storage/storage_service.dart';

typedef OnNetworkBroadcastCallback = void Function(String key, dynamic value);

class StripStateNotifier extends Notifier<StripState> {
  StorageService? _storage;
  OnNetworkBroadcastCallback? onNetworkBroadcast;
  OnNetworkBroadcastCallback? onBleBroadcast;

  late final Throttler _brightnessThrottler;
  late final Throttler _speedThrottler;
  late final Throttler _sensitivityThrottler;
  final Debouncer _saveDebouncer = Debouncer(
    duration: const Duration(milliseconds: 500),
  );

  @override
  StripState build() {
    _brightnessThrottler = Throttler(
      duration: const Duration(milliseconds: AppConstants.sliderThrottleMs),
    );
    _speedThrottler = Throttler(
      duration: const Duration(milliseconds: AppConstants.sliderThrottleMs),
    );
    _sensitivityThrottler = Throttler(
      duration: const Duration(milliseconds: AppConstants.sliderThrottleMs),
    );

    return const StripState();
  }

  void initialize(StorageService storage) {
    _storage = storage;
    final saved = _storage?.getSavedStripState();
    if (saved != null) {
      state = saved;
    }
    AnimationEngine().updateState(state);
  }

  void setNetworkBroadcastCallback(OnNetworkBroadcastCallback callback) {
    onNetworkBroadcast = callback;
  }

  void setBleBroadcastCallback(OnNetworkBroadcastCallback callback) {
    onBleBroadcast = callback;
  }

  void togglePower() {
    setPower(!state.power);
  }

  void setPower(bool value) {
    state = state.copyWith(power: value);
    AnimationEngine().updateState(state);
    onNetworkBroadcast?.call('power', value);
    onBleBroadcast?.call('power', value);
    _persist();
  }

  void setBrightness(double value) {
    final clamped = value.clamp(0.0, 1.0);
    state = state.copyWith(brightness: clamped);
    AnimationEngine().updateState(state);
    _brightnessThrottler.run(() {
      onNetworkBroadcast?.call('brightness', clamped);
      onBleBroadcast?.call('brightness', clamped);
      _persist();
    });
  }

  void setSpeed(int value) {
    final clamped = value.clamp(1, 100);
    state = state.copyWith(speed: clamped);
    AnimationEngine().updateState(state);
    _speedThrottler.run(() {
      onNetworkBroadcast?.call('speed', clamped);
      onBleBroadcast?.call('speed', clamped);
      _persist();
    });
  }

  void setMode(StripMode mode) {
    state = state.copyWith(mode: mode);
    AnimationEngine().updateState(state);
    onNetworkBroadcast?.call('mode', mode.name);
    onBleBroadcast?.call('mode', mode.name);
    if (mode == StripMode.staticMode) {
      onBleBroadcast?.call('primaryColor', state.primaryColor.toARGB32());
    }
    _persist();
  }

  void setPrimaryColor(Color color) {
    state = state.copyWith(primaryColor: color);
    AnimationEngine().updateState(state);
    onNetworkBroadcast?.call('primaryColor', color.toARGB32());
    onBleBroadcast?.call('primaryColor', color.toARGB32());
    _persist();
  }

  void setSecondaryColor(Color color) {
    state = state.copyWith(secondaryColor: color);
    AnimationEngine().updateState(state);
    onNetworkBroadcast?.call('secondaryColor', color.toARGB32());
    _persist();
  }

  void setAudioSensitivity(double value) {
    final clamped = value.clamp(0.0, 1.0);
    state = state.copyWith(audioSensitivity: clamped);
    AnimationEngine().updateState(state);
    _sensitivityThrottler.run(() {
      onNetworkBroadcast?.call('audioSensitivity', clamped);
      _persist();
    });
  }

  /// Apply a complete saved scene in one state transition and synchronize peers.
  void applyState(StripState next) {
    syncFromNetwork(next);
    onNetworkBroadcast?.call('scene', next);
  }

  void setSmoothTransitions(bool value) {
    state = state.copyWith(smoothTransitions: value);
    onNetworkBroadcast?.call('smoothTransitions', value);
    _persist();
  }

  /// Sync full state received from peer over network
  void syncFromNetwork(StripState newState) {
    _brightnessThrottler.cancel();
    _speedThrottler.cancel();
    _sensitivityThrottler.cancel();
    final previous = state;
    state = newState;
    final before = previous.toJson();
    final after = state.toJson();
    for (final key in [
      'power',
      'brightness',
      'speed',
      'mode',
      'primaryColor',
    ]) {
      if (key != 'power' && !state.power) continue;
      if (before[key] != after[key] ||
          (!previous.power && state.power) ||
          (key == 'primaryColor' && previous.mode != state.mode)) {
        onBleBroadcast?.call(key, after[key]);
      }
    }
    AnimationEngine().updateState(state);
    _persist();
  }

  /// Incremental parameter sync from peer
  void syncParamFromNetwork(String key, dynamic value) {
    final data = state.toJson();
    if (!data.containsKey(key)) return;
    data[key] = value;
    try {
      syncFromNetwork(StripState.fromJson(data));
    } on TypeError {
      return;
    }
  }

  void _persist() {
    _saveDebouncer.run(() {
      _storage?.saveStripState(state);
    });
  }
}

final stripStateProvider = NotifierProvider<StripStateNotifier, StripState>(() {
  return StripStateNotifier();
});
