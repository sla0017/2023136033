import 'dart:math';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'player.dart';
import 'enemy.dart';
import 'background.dart';

class ShootingGame extends FlameGame with KeyboardEvents, HasCollisionDetection {
  final ValueNotifier<int> scoreNotifier = ValueNotifier(0);
  final ValueNotifier<int> livesNotifier = ValueNotifier(3);
  final ValueNotifier<int> waveNotifier = ValueNotifier(1);

  late Player player;
  final Set<LogicalKeyboardKey> _pressedKeys = {};

  int _wave = 1;
  double _waveTimer = 0;
  final double _waveDuration = 15.0;
  double _enemySpawnTimer = 0;
  double _enemySpawnInterval = 2.5;
  int _enemiesSpawnedThisWave = 0;
  int _enemiesPerWave = 3;
  bool _isGameOver = false;

  @override
  Color backgroundColor() => const Color(0xFF050510);

  @override
  Future<void> onLoad() async {
    add(StarBackground());
    player = Player(position: size / 2 + Vector2(0, size.y * 0.2));
    add(player);
  }

  @override
  void update(double dt) {
    if (_isGameOver) return;
    super.update(dt);

    _handleMovement(dt);

    _waveTimer += dt;
    _enemySpawnTimer += dt;

    if (_enemySpawnTimer >= _enemySpawnInterval &&
        _enemiesSpawnedThisWave < _enemiesPerWave) {
      _spawnEnemy();
      _enemySpawnTimer = 0;
      _enemiesSpawnedThisWave++;
    }

    if (_waveTimer >= _waveDuration) {
      _nextWave();
    }
  }

  void _handleMovement(double dt) {
    const speed = 250.0;
    final dir = Vector2.zero();
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowLeft) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyA)) {
      dir.x -= 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowRight) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyD)) {
      dir.x += 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowUp) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyW)) {
      dir.y -= 1;
    }
    if (_pressedKeys.contains(LogicalKeyboardKey.arrowDown) ||
        _pressedKeys.contains(LogicalKeyboardKey.keyS)) {
      dir.y += 1;
    }

    if (dir.length > 0) {
      dir.normalize();
      player.position += dir * speed * dt;
      player.position.clamp(
        Vector2(player.size.x / 2, player.size.y / 2),
        size - Vector2(player.size.x / 2, player.size.y / 2),
      );
    }
  }

  @override
  KeyEventResult onKeyEvent(KeyEvent event, Set<LogicalKeyboardKey> keysPressed) {
    _pressedKeys.clear();
    _pressedKeys.addAll(keysPressed);
    return KeyEventResult.handled;
  }

  void _spawnEnemy() {
    final random = Random();
    final x = random.nextDouble() * (size.x - 60) + 30;
    final type = EnemyType.values[random.nextInt(
      _wave >= 2 ? EnemyType.values.length : 2,
    )];
    add(Enemy(
      position: Vector2(x, -30),
      type: type,
      wave: _wave,
    ));
  }

  void _nextWave() {
    _wave++;
    _waveTimer = 0;
    _enemiesSpawnedThisWave = 0;
    _enemySpawnTimer = 0;
    _enemiesPerWave = 3 + _wave;
    _enemySpawnInterval = max(0.8, 2.5 - _wave * 0.2);
    waveNotifier.value = _wave;
  }

  void addScore(int points) {
    scoreNotifier.value += points;
  }

  void loseLife() {
    if (_isGameOver) return;
    livesNotifier.value--;
    if (livesNotifier.value <= 0) {
      _gameOver();
    }
  }

  void _gameOver() {
    _isGameOver = true;
    overlays.add('gameOver');
    overlays.remove('hud');
    pauseEngine();
  }
}
