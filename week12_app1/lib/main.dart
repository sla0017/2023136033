import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'game/shooting_game.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: '탄막 슈팅',
      theme: ThemeData.dark(),
      home: const GameScreen(),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late ShootingGame _game;

  @override
  void initState() {
    super.initState();
    _game = ShootingGame();
  }

  void _restartGame() {
    setState(() {
      _game = ShootingGame();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          GameWidget(
            game: _game,
            overlayBuilderMap: {
              'gameOver': (context, game) => _buildGameOverOverlay(),
              'hud': (context, game) => _buildHud(),
            },
            initialActiveOverlays: const ['hud'],
          ),
        ],
      ),
    );
  }

  Widget _buildGameOverOverlay() {
    return Center(
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.black.withAlpha(217),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.redAccent, width: 2),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('GAME OVER', style: TextStyle(color: Colors.redAccent, fontSize: 36, fontWeight: FontWeight.bold, letterSpacing: 4)),
            const SizedBox(height: 16),
            ListenableBuilder(
              listenable: _game.scoreNotifier,
              builder: (context, _) => Text(
                'Score: ${_game.scoreNotifier.value}',
                style: const TextStyle(color: Colors.white, fontSize: 20),
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _restartGame,
              style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 12)),
              child: const Text('RESTART', style: TextStyle(fontSize: 18, letterSpacing: 2)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHud() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          ListenableBuilder(
            listenable: _game.scoreNotifier,
            builder: (context, _) => Text(
              'SCORE: ${_game.scoreNotifier.value}',
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, shadows: [Shadow(blurRadius: 4, color: Colors.cyan)]),
            ),
          ),
          ListenableBuilder(
            listenable: _game.livesNotifier,
            builder: (context, _) => Row(
              children: List.generate(
                _game.livesNotifier.value,
                (_) => const Icon(Icons.favorite, color: Colors.red, size: 20),
              ),
            ),
          ),
          ListenableBuilder(
            listenable: _game.waveNotifier,
            builder: (context, _) => Text(
              'WAVE ${_game.waveNotifier.value}',
              style: const TextStyle(color: Colors.amberAccent, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}
