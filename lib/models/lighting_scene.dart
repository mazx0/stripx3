import 'package:flutter/material.dart';

import 'strip_state.dart';

/// A reusable, locally saved lighting setup.
class LightingScene {
  const LightingScene({required this.name, required this.state});

  final String name;
  final StripState state;

  Map<String, dynamic> toJson() => {'name': name, 'state': state.toJson()};

  factory LightingScene.fromJson(Map<String, dynamic> json) {
    final rawState = json['state'];
    if (rawState is! Map<String, dynamic>) {
      throw const FormatException('Scene state is missing');
    }
    final name = (json['name'] as String? ?? '').trim();
    if (name.isEmpty) throw const FormatException('Scene name is empty');
    return LightingScene(name: name, state: StripState.fromJson(rawState));
  }

  factory LightingScene.preset(
    String name,
    Color color,
    StripMode mode, {
    double brightness = 0.7,
    int speed = 45,
  }) {
    return LightingScene(
      name: name,
      state: StripState(
        power: true,
        brightness: brightness,
        speed: speed,
        primaryColor: color,
        secondaryColor: color,
        mode: mode,
      ),
    );
  }
}
