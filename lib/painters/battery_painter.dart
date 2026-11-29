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

    final percentPainter = TextPainter(
      text: TextSpan(
        text: "$level%",
        style: TextStyle(
          color: level > 20 ? Colors.black : Colors.white,
          fontSize: 18,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    percentPainter.layout();

    TextPainter? chargePainter;

    if (charging) {
      chargePainter = TextPainter(
        text: const TextSpan(text: "⚡", style: TextStyle(fontSize: 18)),
        textDirection: TextDirection.ltr,
      );

      chargePainter.layout();
    }

    const spacing = 4.0;

    final totalWidth =
        percentPainter.width +
        (chargePainter?.width ?? 0) +
        (charging ? spacing : 0);

    final startX = body.left + (body.width - totalWidth) / 2;

    final centerY = body.top + (body.height - percentPainter.height) / 2;

    percentPainter.paint(canvas, Offset(startX, centerY));

    if (chargePainter != null) {
      chargePainter.paint(
        canvas,
        Offset(
          startX + percentPainter.width + spacing,
          body.top + (body.height - chargePainter.height) / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BatteryPainter old) {
    return old.level != level || old.charging != charging;
  }
}
