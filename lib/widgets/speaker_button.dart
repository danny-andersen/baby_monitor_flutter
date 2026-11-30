import 'package:flutter/material.dart';

import '../painters/speaker_painter.dart';

class SpeakerButton extends StatelessWidget {
  final bool enabled;

  final VoidCallback onTap;

  const SpeakerButton({super.key, required this.enabled, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        width: 120,
        height: 60,

        decoration: BoxDecoration(
          color: Colors.grey,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(width: 4, color: Colors.white70),
        ),

        child: CustomPaint(painter: SpeakerPainter(enabled)),
      ),
    );
  }
}
