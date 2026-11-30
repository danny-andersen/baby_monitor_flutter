import 'package:flutter/material.dart';

class SpeakerPainter extends CustomPainter {
  final bool enabled;

  SpeakerPainter(this.enabled);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();

    // Centre a 48 x 40 drawing area in the button
    canvas.translate((size.width - 48) / 2, (size.height - 40) / 2);

    final fillPaint = Paint()
      ..color = const Color(0xFF222222)
      ..style = PaintingStyle.fill;

    final strokePaint = Paint()
      ..color = const Color(0xFF222222)
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;

    // Speaker body
    final speaker = Path()
      ..moveTo(9, 19)
      ..lineTo(16, 19)
      ..lineTo(25, 12)
      ..lineTo(25, 36)
      ..lineTo(16, 29)
      ..lineTo(9, 29)
      ..close();

    canvas.drawPath(speaker, fillPaint);

    if (enabled) {
      // Small sound wave
      canvas.drawArc(
        Rect.fromLTWH(19, 14, 18, 20),
        -0.96, // about -55°
        1.92, // about 110°
        false,
        strokePaint,
      );

      // Large sound wave
      canvas.drawArc(
        Rect.fromLTWH(19, 8, 29, 32),
        -0.96,
        1.92,
        false,
        strokePaint,
      );
    } else {
      final mutePaint = Paint()
        ..color = const Color(0xFFD32F2F)
        ..strokeWidth = 3
        ..style = PaintingStyle.stroke;

      canvas.drawLine(const Offset(29, 17), const Offset(42, 31), mutePaint);

      canvas.drawLine(const Offset(42, 17), const Offset(29, 31), mutePaint);
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SpeakerPainter oldDelegate) {
    return oldDelegate.enabled != enabled;
  }
}
