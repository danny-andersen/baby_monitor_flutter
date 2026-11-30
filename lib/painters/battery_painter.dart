import 'package:flutter/material.dart';

class BatteryPainter extends CustomPainter {
  final int level;
  final bool charging;

  BatteryPainter(this.level, this.charging);

  @override
  void paint(Canvas canvas, Size size) {
    final outlinePaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    final body = Rect.fromLTWH(
      size.width * 0.05,
      size.height * 0.18,
      size.width * 0.78,
      size.height * 0.64,
    );

    final terminal = Rect.fromLTWH(
      body.right,
      body.top + body.height * 0.3,
      size.width * 0.08,
      body.height * 0.4,
    );

    //----------------------------------
    // Battery outline
    //----------------------------------

    canvas.drawRect(body, outlinePaint);

    canvas.drawRect(terminal, outlinePaint);

    //----------------------------------
    // Battery fill
    //----------------------------------

    Color fillColor;

    if (level >= 60) {
      fillColor = Colors.green;
    } else if (level >= 25) {
      fillColor = Colors.orange;
    } else {
      fillColor = Colors.red;
    }

    final fillWidth = (body.width - 6) * (level.clamp(0, 100) / 100);

    canvas.drawRect(
      Rect.fromLTWH(body.left + 3, body.top + 3, fillWidth, body.height - 6),
      Paint()..color = fillColor,
    );

    //----------------------------------
    // Percentage text
    //----------------------------------

    final percentagePainter = TextPainter(
      text: TextSpan(
        text: "$level%",
        style: TextStyle(
          color: level > 20 ? Colors.black : Colors.white,
          fontSize: body.height * 0.35,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    percentagePainter.layout();

    //----------------------------------
    // Charging icon
    //----------------------------------

    TextPainter? chargePainter;

    if (charging) {
      chargePainter = TextPainter(
        text: TextSpan(
          text: "⚡",
          style: TextStyle(
            color: Colors.black,
            fontSize: body.height * 0.35,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      chargePainter.layout();
    }

    const spacing = 4.0;

    final totalWidth =
        percentagePainter.width +
        (chargePainter?.width ?? 0) +
        (charging ? spacing : 0);

    final startX = body.left + (body.width - totalWidth) / 2;

    final textY = body.top + (body.height - percentagePainter.height) / 2;

    percentagePainter.paint(canvas, Offset(startX, textY));

    if (chargePainter != null) {
      chargePainter.paint(
        canvas,
        Offset(
          startX + percentagePainter.width + spacing,
          body.top + (body.height - chargePainter.height) / 2,
        ),
      );
    }
  }

  @override
  bool shouldRepaint(covariant BatteryPainter oldDelegate) {
    return oldDelegate.level != level || oldDelegate.charging != charging;
  }
}
