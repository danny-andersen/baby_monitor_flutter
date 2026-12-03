import 'package:flutter/material.dart';

import '../painters/audio_meter_painter.dart';
import '../services/audio_streamer.dart';

class AudioMeter extends StatelessWidget {
  final AudioStreamer streamer;

  const AudioMeter({super.key, required this.streamer});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<double>(
      stream: streamer.volumeStream,
      initialData: 0.0,
      builder: (context, snapshot) {
        return SizedBox.expand(
          child: CustomPaint(
            painter: AudioMeterPainter(
              (snapshot.data ?? 0.0).clamp(0.0, 1.0).toDouble(),
              streamer.currentStatus,
            ),
          ),
        );
      },
    );
  }
}
