import 'package:flutter/material.dart';

class BatteryPainter extends CustomPainter {
  final int level;

  final bool charging;

  BatteryPainter(this.level, this.charging);

  @override
  void paint(Canvas canvas, Size size) {
    final outline = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = Colors.black;

    final body = Rect.fromLTWH(5, 10, 90, 45);

    canvas.drawRect(body, outline);

    canvas.drawRect(Rect.fromLTWH(95, 22, 8, 20), outline);

    Color fillColor;

    if (level > 60) {
      fillColor = Colors.green;
    } else if (level > 25) {
      fillColor = Colors.orange;
    } else {
      fillColor = Colors.red;
    }

    canvas.drawRect(
      Rect.fromLTWH(8, 13, (84 * level / 100), 39),
      Paint()..color = fillColor,
    );

    if (charging) {
      final tp = TextPainter(
        text: const TextSpan(text: "⚡", style: TextStyle(fontSize: 28)),
        textDirection: TextDirection.ltr,
      );

      tp.layout();

      tp.paint(canvas, const Offset(35, 12));
    }
  }

  @override
  bool shouldRepaint(covariant BatteryPainter old) {
    return old.level != level || old.charging != charging;
  }
}
