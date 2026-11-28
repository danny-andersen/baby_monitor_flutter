import 'package:flutter/material.dart';

class PowerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);

    final ringPaint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    canvas.drawCircle(center, 13, ringPaint);

    final cover = Paint()..color = const Color(0xffb00000);

    canvas.drawRect(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy - 13),
        width: 12,
        height: 10,
      ),
      cover,
    );

    canvas.drawLine(
      Offset(center.dx, center.dy - 15),
      Offset(center.dx, center.dy),
      Paint()
        ..color = Colors.black87
        ..strokeWidth = 3,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
