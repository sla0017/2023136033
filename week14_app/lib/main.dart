import 'package:flutter/material.dart';

import 'ui/game_screen.dart';

void main() {
  runApp(const TurboDodgeApp());
}

/// Root widget for the Turbo Dodge classic arcade racing game.
class TurboDodgeApp extends StatelessWidget {
  /// Creates a [TurboDodgeApp].
  const TurboDodgeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Turbo Dodge',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE53935),
          brightness: Brightness.dark,
        ),
      ),
      home: const GameScreen(),
    );
  }
}
