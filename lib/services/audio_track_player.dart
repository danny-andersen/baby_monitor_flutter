import 'dart:typed_data';

import 'package:flutter/services.dart';

class AudioTrackPlayer {
  static const MethodChannel _channel = MethodChannel('baby_monitor/audio');

  Future<void> start() async {
    await _channel.invokeMethod('start');
  }

  Future<void> stop() async {
    await _channel.invokeMethod('stop');
  }

  Future<void> write(Int16List samples) async {
    final bytes = samples.buffer.asUint8List();

    await _channel.invokeMethod('write', bytes);
  }
}
