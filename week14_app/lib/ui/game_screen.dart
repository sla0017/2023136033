import 'package:flame/game.dart';
import 'package:flutter/material.dart';

import '../game/arcade_racer_game.dart';

/// Main screen hosting the [ArcadeRacerGame] and its arcade HUD overlays.
class GameScreen extends StatefulWidget {
  /// Creates a [GameScreen].
  const GameScreen({super.key});

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late final ArcadeRacerGame _game;

  @override
  void initState() {
    super.initState();
    _game = ArcadeRacerGame();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1D24),
      body: SafeArea(
        child: Stack(
          children: [
            GameWidget<ArcadeRacerGame>(game: _game),
            _ArcadeHud(game: _game),
            _SteerControls(game: _game),
            ValueListenableBuilder<RaceGameState>(
              valueListenable: _game.gameState,
              builder: (context, state, _) {
                return switch (state) {
                  RaceGameState.ready => _StartOverlay(
                    onStart: _game.startNewGame,
                  ),
                  RaceGameState.stageClear => _StageClearOverlay(
                    stage: _game.stage.value,
                    score: _game.score.value,
                    onNextStage: _game.startNextStage,
                  ),
                  RaceGameState.gameOver => _GameOverOverlay(
                    stage: _game.stage.value,
                    score: _game.score.value,
                    onRetry: _game.startNewGame,
                  ),
                  RaceGameState.playing => const SizedBox.shrink(),
                };
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ArcadeHud extends StatelessWidget {
  const _ArcadeHud({required this.game});

  final ArcadeRacerGame game;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 10,
      left: 12,
      right: 12,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xCC11141B),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFFFD600), width: 2),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ValueListenableBuilder<int>(
                  valueListenable: game.stage,
                  builder: (context, stage, _) {
                    return Text(
                      'STAGE $stage',
                      style: const TextStyle(
                        color: Color(0xFFFFD600),
                        fontWeight: FontWeight.w900,
                        fontSize: 16,
                        letterSpacing: 1.1,
                      ),
                    );
                  },
                ),
                ValueListenableBuilder<int>(
                  valueListenable: game.lives,
                  builder: (context, lives, _) {
                    return Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(ArcadeRacerGame.maxLives, (i) {
                        final filled = i < lives;
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Icon(
                            filled ? Icons.favorite : Icons.favorite_border,
                            color: filled
                                ? const Color(0xFFFF1744)
                                : const Color(0xFF616161),
                            size: 20,
                          ),
                        );
                      }),
                    );
                  },
                ),
                ValueListenableBuilder<int>(
                  valueListenable: game.score,
                  builder: (context, score, _) {
                    return Text(
                      'SCORE ${score.toString().padLeft(4, '0')}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        letterSpacing: 0.8,
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: ValueListenableBuilder<double>(
                  valueListenable: game.progress,
                  builder: (context, progress, _) {
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: progress,
                        minHeight: 10,
                        backgroundColor: const Color(0xAA11141B),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          Color(0xFF00E676),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(width: 6),
              const Icon(Icons.flag, color: Colors.white, size: 20),
            ],
          ),
          ValueListenableBuilder<bool>(
            valueListenable: game.isBoosting,
            builder: (context, boosting, _) {
              if (!boosting) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00B0FF),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    'NITRO BOOST!',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                      letterSpacing: 1.2,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SteerControls extends StatelessWidget {
  const _SteerControls({required this.game});

  final ArcadeRacerGame game;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<RaceGameState>(
      valueListenable: game.gameState,
      builder: (context, state, _) {
        if (state != RaceGameState.playing) {
          return const SizedBox.shrink();
        }
        return Positioned(
          bottom: 18,
          left: 16,
          right: 16,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _SteerButton(icon: Icons.chevron_left, onPressed: game.steerLeft),
              _SteerButton(
                icon: Icons.chevron_right,
                onPressed: game.steerRight,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SteerButton extends StatelessWidget {
  const _SteerButton({required this.icon, required this.onPressed});

  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0x9911141B),
      shape: const CircleBorder(
        side: BorderSide(color: Color(0xAAFFFFFF), width: 2),
      ),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Icon(icon, color: Colors.white, size: 32),
        ),
      ),
    );
  }
}

class _StartOverlay extends StatelessWidget {
  const _StartOverlay({required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return _ArcadeModal(
      title: 'TURBO DODGE',
      subtitle: 'CLASSIC ARCADE RACER',
      accentColor: const Color(0xFFFFD600),
      body: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Avoid traffic, cones, and oil slicks!\nReach the checkered flag to clear each stage.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 14, height: 1.4),
          ),
          SizedBox(height: 12),
          Text(
            'Controls: Tap Left/Right • Swipe • Arrow Keys / A-D',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xFF40C4FF),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
      buttonLabel: 'START RACE',
      onPressed: onStart,
    );
  }
}

class _StageClearOverlay extends StatelessWidget {
  const _StageClearOverlay({
    required this.stage,
    required this.score,
    required this.onNextStage,
  });

  final int stage;
  final int score;
  final VoidCallback onNextStage;

  @override
  Widget build(BuildContext context) {
    return _ArcadeModal(
      title: 'STAGE $stage CLEAR!',
      subtitle: 'CHECKERED FLAG REACHED',
      accentColor: const Color(0xFF00E676),
      body: Text(
        'Current Score: $score\nGet ready for faster traffic!',
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.5),
      ),
      buttonLabel: 'NEXT STAGE',
      onPressed: onNextStage,
    );
  }
}

class _GameOverOverlay extends StatelessWidget {
  const _GameOverOverlay({
    required this.stage,
    required this.score,
    required this.onRetry,
  });

  final int stage;
  final int score;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return _ArcadeModal(
      title: 'GAME OVER',
      subtitle: 'OUT OF LIVES',
      accentColor: const Color(0xFFFF1744),
      body: Text(
        'Stage Reached: $stage\nFinal Score: $score',
        textAlign: TextAlign.center,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          height: 1.5,
        ),
      ),
      buttonLabel: 'TRY AGAIN',
      onPressed: onRetry,
    );
  }
}

class _ArcadeModal extends StatelessWidget {
  const _ArcadeModal({
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.body,
    required this.buttonLabel,
    required this.onPressed,
  });

  final String title;
  final String subtitle;
  final Color accentColor;
  final Widget body;
  final String buttonLabel;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: const Color(0xB3000000),
      child: Center(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 28),
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1F2B),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accentColor, width: 3),
            boxShadow: const [
              BoxShadow(
                color: Colors.black54,
                blurRadius: 18,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                subtitle,
                style: TextStyle(
                  color: accentColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.5,
                ),
              ),
              const SizedBox(height: 16),
              body,
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: accentColor,
                  foregroundColor: const Color(0xFF11141B),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                    letterSpacing: 1.2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
