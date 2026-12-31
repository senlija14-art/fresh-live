
import 'package:flutter/material.dart';

class RoomLoadingWidget extends StatelessWidget {
  final String message;

  const RoomLoadingWidget({
    super.key,
    this.message = 'Entering room...',
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFFFD45C);

    return Container(
      width: double.infinity,
      color: const Color(0xFF24152F),
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 42,
              height: 42,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                valueColor: AlwaysStoppedAnimation<Color>(gold),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
