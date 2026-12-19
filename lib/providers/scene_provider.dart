import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/lighting_scene.dart';
import 'settings_provider.dart';

// Remote libraries are scoped to the connection. Never replace a phone's private library.
class SceneLibrary extends Notifier<List<LightingScene>> {
  bool remote = false;
  void Function(Map<String, dynamic> edit)? send;
  void Function()? publish;
  @override
  List<LightingScene> build() =>
      ref.read(storageServiceProvider).getLightingScenes();
  List<Map<String, dynamic>> snapshot() =>
      state.map((s) => s.toJson()).toList();
  void receive(List<dynamic> data) {
    final scenes = data
        .take(32)
        .map((e) => LightingScene.fromJson(e as Map<String, dynamic>))
        .toList();
    remote = true;
    state = scenes;
  }

  void disconnect() {
    if (!remote) return;
    remote = false;
    state = ref.read(storageServiceProvider).getLightingScenes();
  }

  Future<void> edit(Map<String, dynamic> data) async {
    final name = data['name'];
    if (name is! String || name.trim().isEmpty || name.length > 80) return;
    if (remote) {
      send?.call(data);
      return;
    }
    final storage = ref.read(storageServiceProvider);
    if (data['delete'] == true) {
      await storage.removeLightingScene(name);
    } else {
      try {
        await storage.saveLightingScene(LightingScene.fromJson(data));
      } catch (_) {
        return;
      }
    }
    state = storage.getLightingScenes();
    publish?.call();
  }
}

final sceneProvider = NotifierProvider<SceneLibrary, List<LightingScene>>(
  SceneLibrary.new,
);
