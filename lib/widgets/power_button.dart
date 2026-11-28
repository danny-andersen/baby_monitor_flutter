import 'package:flutter/material.dart';

import '../painters/power_painter.dart';

class PowerButton extends StatelessWidget {
  final VoidCallback onTap;

  const PowerButton({super.key, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,

      child: Container(
        width: 180,
        height: 60,

        decoration: BoxDecoration(
          color: const Color(0xffb00000),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white70, width: 4),
        ),

        child: CustomPaint(painter: PowerPainter()),
      ),
    );
  }
}
