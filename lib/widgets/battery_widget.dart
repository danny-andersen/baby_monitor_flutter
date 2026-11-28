import 'package:flutter/material.dart';

import '../painters/battery_painter.dart';

class BatteryWidget extends StatelessWidget {
  final int level;

  final bool charging;

  const BatteryWidget({super.key, required this.level, required this.charging});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 120,
      height: 70,
      child: CustomPaint(painter: BatteryPainter(level, charging)),
    );
  }
}
