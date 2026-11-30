import 'package:flutter/material.dart';

class AudioMeterPainter extends CustomPainter {
  final double level;
  final String status;

  AudioMeterPainter(this.level, this.status);

  @override
  void paint(Canvas canvas, Size size) {
    const margin = 10.0;

    if (size.width <= 20 || size.height <= 20) {
      return;
    }

    final rect = Rect.fromLTWH(
      margin,
      margin,
      size.width - (margin * 2),
      size.height - (margin * 2),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = Colors.grey,
    );

    final colors = [
      Colors.green,
      Colors.lime,
      Colors.yellow,
      Colors.orange,
      Colors.red,
    ];

    final segmentHeight = rect.height / 5;

    final filledHeight = rect.height * level;

    for (int i = 0; i < 5; i++) {
      final segmentY = rect.bottom - segmentHeight * (i + 1);

      final visible = (filledHeight - (i * segmentHeight)).clamp(
        0.0,
        segmentHeight,
      );

      if (visible <= 0) continue;

      canvas.drawRect(
        Rect.fromLTWH(
          rect.left,
          segmentY + segmentHeight - visible,
          rect.width,
          visible,
        ),
        Paint()..color = colors[i],
      );
    }

    final textPainter = TextPainter(
      text: TextSpan(
        text: status,
        style: const TextStyle(color: Colors.black, fontSize: 18),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    textPainter.paint(
      canvas,
      Offset(
        (size.width - textPainter.width) / 2,
        (size.height - textPainter.height) / 2,
      ),
    );
  }

  @override
  bool shouldRepaint(covariant AudioMeterPainter oldDelegate) => true;
}
