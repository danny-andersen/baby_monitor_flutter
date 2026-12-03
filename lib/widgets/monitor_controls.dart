import 'package:flutter/material.dart';

class MonitorControlTile extends StatelessWidget {
  final Widget child;

  const MonitorControlTile({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final tileSize = constraints.maxWidth;

        return AspectRatio(
          aspectRatio: 1.0,

          child: Container(
            decoration: BoxDecoration(
              color: Colors.grey.shade900,

              borderRadius: BorderRadius.circular(tileSize * 0.15),

              border: Border.all(color: Colors.white24),
            ),

            child: Center(child: child),
          ),
        );
      },
    );
  }
}
