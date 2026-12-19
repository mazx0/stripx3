import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:stripx3v/models/strip_state.dart';
import 'package:stripx3v/network/host/strip_host_server.dart';
import 'package:stripx3v/network/protocol/network_messages.dart';

void main() {
  test(
    'Host welcomes clients, shares scenes and forwards a complete state',
    () async {
      final reservation = await ServerSocket.bind(
        InternetAddress.loopbackIPv4,
        0,
      );
      final port = reservation.port;
      await reservation.close();
      final host = StripHostServer();
      final scenes = <dynamic>[];
      host.scenes = () => scenes;
      host.edit = (data) {
        scenes.add(data);
        host.publish();
      };
      expect(await host.start(port: port), isTrue);
      addTearDown(host.stop);
      final uri = 'ws://127.0.0.1:$port/ws';
      final first = await WebSocket.connect(uri);
      final second = await WebSocket.connect(uri);
      final messages = StreamIterator(second);
      first.listen((_) {});
      addTearDown(() async {
        await first.close();
        await messages.cancel();
        await second.close();
      });
      Future<NetworkMessage> next(String type) async {
        expect(
          await messages.moveNext().timeout(const Duration(seconds: 3)),
          isTrue,
        );
        final msg = NetworkMessage.parse(messages.current as String)!;
        expect(msg.type, type);
        return msg;
      }

      await next(MsgType.hostWelcome);
      expect((await next(MsgType.scenes)).payload, isEmpty);
      const state = StripState(
        speed: 27,
        mode: StripMode.firefly,
        smoothTransitions: false,
        brightness: .55,
      );
      first.add(NetworkMessage.stateUpdate(state));
      expect(
        StripState.fromJson((await next(MsgType.stateUpdate)).payload),
        state,
      );
      first.add(
        NetworkMessage(
          type: MsgType.edit,
          payload: {'name': 'Night', 'state': state.toJson()},
        ).serialize(),
      );
      expect((await next(MsgType.scenes)).payload.first['name'], 'Night');
      first.add(NetworkMessage.paramChange('brightness', 2));
      expect((await next(MsgType.paramChange)).payload['value'], 1.0);
    },
  );
}
