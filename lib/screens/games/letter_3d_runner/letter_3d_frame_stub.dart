import 'package:flutter/material.dart';

/// Non-web stub — gerçek WebGL yalnızca Flutter web’de.
class Letter3dFrame extends StatelessWidget {
  const Letter3dFrame({
    super.key,
    required this.viewType,
    this.onMessage,
  });

  final String viewType;
  final void Function(Map<String, dynamic> msg)? onMessage;

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Color(0xFF1A3A4A),
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            '3D Hece Koşusu WebGL ile web’de çalışır.\n'
            'flutter run -d chrome veya web-server kullan.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              height: 1.4,
            ),
          ),
        ),
      ),
    );
  }

  static void postToGame(String viewType, Map<String, dynamic> msg) {}
}
