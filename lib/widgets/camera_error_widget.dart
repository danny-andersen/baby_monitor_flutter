import 'package:flutter/material.dart';

class CameraErrorWidget extends StatelessWidget {
  final String status;

  const CameraErrorWidget({super.key, required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black,

      child: Center(
        child: Text(
          status,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
