import 'package:flutter/material.dart';

class SpeakerPainter extends CustomPainter {
  final bool enabled;

  SpeakerPainter(this.enabled);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    final fill = Paint()..color = Colors.black;

    final body = Path()
      ..moveTo(50, 30)
      ..lineTo(70, 30)
      ..lineTo(90, 15)
      ..lineTo(90, 45)
      ..lineTo(70, 30)
      ..close();

    canvas.drawPath(body, fill);

    if (enabled) {
      canvas.drawArc(
        Rect.fromCircle(center: const Offset(95, 30), radius: 16),
        -1,
        2,
        false,
        paint,
      );

      canvas.drawArc(
        Rect.fromCircle(center: const Offset(95, 30), radius: 26),
        -1,
        2,
        false,
        paint,
      );
    } else {
      final red = Paint()
        ..color = Colors.red
        ..strokeWidth = 4;

      canvas.drawLine(const Offset(100, 18), const Offset(125, 42), red);

      canvas.drawLine(const Offset(125, 18), const Offset(100, 42), red);
    }
  }

  @override
  bool shouldRepaint(covariant SpeakerPainter old) => old.enabled != enabled;
}
