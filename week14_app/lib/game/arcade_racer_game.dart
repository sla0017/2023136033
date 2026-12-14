import 'dart:math';

import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'components/obstacle_component.dart';
import 'components/pickup_component.dart';
import 'components/player_car.dart';
import 'components/road_component.dart';

/// Current lifecycle state of [ArcadeRacerGame].
enum RaceGameState {
  /// Waiting on the title screen before the race begins.
  ready,

  /// Actively racing down the highway.
  playing,

  /// Completed the current stage's target distance.
  stageClear,

  /// Lost all lives before reaching the finish line.
  gameOver,
}

/// Main Flame game controller for the 4-lane classic arcade racer.
class ArcadeRacerGame extends FlameGame
    with HasCollisionDetection, KeyboardEvents, TapCallbacks, DragCallbacks {
  /// Number of highway lanes.
  static const int laneCount = 4;

  /// Maximum number of player lives.
  static const int maxLives = 3;

  final Random _random = Random();

  late final RoadComponent _road;
  late final PlayerCar _player;

  final List<ObstacleComponent> _obstacles = [];
  final List<PickupComponent> _pickups = [];

  double _spawnTimer = 0;
  double _pickupTimer = 0;
  double _stageDistance = 0;
  double _targetDistance = 2400;
  double _dragDeltaX = 0;
  bool _dragHandled = false;
  bool _isLoaded = false;

  /// Current game state observable by Flutter overlays.
  final ValueNotifier<RaceGameState> gameState = ValueNotifier(
    RaceGameState.ready,
  );

  /// Current stage number (1-indexed).
  final ValueNotifier<int> stage = ValueNotifier(1);

  /// Remaining player lives (0 to [maxLives]).
  final ValueNotifier<int> lives = ValueNotifier(maxLives);

  /// Current player score.
  final ValueNotifier<int> score = ValueNotifier(0);

  /// Normalized stage completion progress from 0.0 to 1.0.
  final ValueNotifier<double> progress = ValueNotifier(0);

  /// Whether nitro boost is currently active.
  final ValueNotifier<bool> isBoosting = ValueNotifier(false);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    _road = RoadComponent(laneCount: laneCount);
    _player = PlayerCar(
      laneCount: laneCount,
      initialLane: 1,
      onObstacleHit: _handleObstacleHit,
      onPickupCollected: _handlePickupCollected,
    );

    await add(_road);
    await add(_player);
    _isLoaded = true;
    _layoutEntities();
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    if (_isLoaded) {
      _layoutEntities();
    }
  }

  void _layoutEntities() {
    _road.size = size;
    _player.targetX = _road.laneCenterX(_player.currentLane);
    if (_player.position.y == 0) {
      _player.position = Vector2(_player.targetX, size.y - 110);
    } else {
      _player.position.y = (size.y - 110).clamp(120.0, size.y);
    }
  }

  /// Starts a brand-new game from Stage 1.
  void startNewGame() {
    stage.value = 1;
    lives.value = maxLives;
    score.value = 0;
    _beginStage(1);
  }

  /// Advances to the next stage after a stage clear.
  void startNextStage() {
    final nextStage = stage.value + 1;
    stage.value = nextStage;
    _beginStage(nextStage);
  }

  /// Moves the player car one lane left.
  void steerLeft() {
    if (gameState.value != RaceGameState.playing) {
      return;
    }
    _player.moveLeft();
    _player.targetX = _road.laneCenterX(_player.currentLane);
  }

  /// Moves the player car one lane right.
  void steerRight() {
    if (gameState.value != RaceGameState.playing) {
      return;
    }
    _player.moveRight();
    _player.targetX = _road.laneCenterX(_player.currentLane);
  }

  void _beginStage(int stageNumber) {
    _clearEntities();
    _road.resetFinishLine();
    _player.resetState(1);
    _player.targetX = _road.laneCenterX(_player.currentLane);
    _player.position = Vector2(_player.targetX, size.y - 110);

    _stageDistance = 0;
    _targetDistance = 2400 + (stageNumber - 1) * 700;
    _spawnTimer = 0.6;
    _pickupTimer = 2.0;
    progress.value = 0;
    isBoosting.value = false;
    gameState.value = RaceGameState.playing;
  }

  void _clearEntities() {
    for (final obstacle in _obstacles) {
      obstacle.removeFromParent();
    }
    _obstacles.clear();

    for (final pickup in _pickups) {
      pickup.removeFromParent();
    }
    _pickups.clear();
  }

  double get _baseStageSpeed => 340 + (stage.value - 1) * 55;

  double get _spawnInterval => max(0.42, 1.08 - (stage.value - 1) * 0.11);

  @override
  void update(double dt) {
    super.update(dt);
    if (gameState.value != RaceGameState.playing) {
      return;
    }

    final boosting = _player.isBoosting;
    if (isBoosting.value != boosting) {
      isBoosting.value = boosting;
    }

    final currentSpeed = _baseStageSpeed * (boosting ? 1.55 : 1.0);
    _road.speed = currentSpeed;
    _road.advance(dt);

    // Track distance and score.
    final distanceDelta = currentSpeed * dt;
    _stageDistance += distanceDelta;
    score.value += (distanceDelta * 0.05).round();
    progress.value = (_stageDistance / _targetDistance).clamp(0.0, 1.0);

    // Show checkered finish line near the end of the stage.
    if (_targetDistance - _stageDistance <= size.y * 0.65) {
      _road.triggerFinishLine();
    }

    if (_stageDistance >= _targetDistance) {
      _completeStage();
      return;
    }

    // Spawn obstacles until just before the finish line.
    if (_targetDistance - _stageDistance > size.y * 0.5) {
      _spawnTimer -= dt;
      if (_spawnTimer <= 0) {
        _spawnObstacle();
        _spawnTimer = _spawnInterval * (0.8 + _random.nextDouble() * 0.4);
      }

      _pickupTimer -= dt;
      if (_pickupTimer <= 0) {
        _spawnPickup();
        _pickupTimer = 2.4 + _random.nextDouble() * 1.8;
      }
    }

    _updateObstacles(dt, currentSpeed);
    _updatePickups(dt, currentSpeed);
  }

  void _updateObstacles(double dt, double roadSpeed) {
    for (int i = _obstacles.length - 1; i >= 0; i--) {
      final obstacle = _obstacles[i];
      obstacle.position.y += roadSpeed * obstacle.relativeSpeed * dt;
      if (obstacle.position.y > size.y + 100) {
        obstacle.removeFromParent();
        _obstacles.removeAt(i);
      }
    }
  }

  void _updatePickups(double dt, double roadSpeed) {
    for (int i = _pickups.length - 1; i >= 0; i--) {
      final pickup = _pickups[i];
      pickup.position.y += roadSpeed * dt;
      if (pickup.position.y > size.y + 80) {
        pickup.removeFromParent();
        _pickups.removeAt(i);
      }
    }
  }

  void _spawnObstacle() {
    final lane = _random.nextInt(laneCount);
    final roll = _random.nextDouble();
    final ObstacleKind kind;
    final double relativeSpeed;

    if (roll < 0.35) {
      kind = ObstacleKind.blueCar;
      relativeSpeed = 0.72;
    } else if (roll < 0.62) {
      kind = ObstacleKind.yellowTaxi;
      relativeSpeed = 0.85;
    } else if (roll < 0.84) {
      kind = ObstacleKind.cone;
      relativeSpeed = 1.0;
    } else {
      kind = ObstacleKind.oilSlick;
      relativeSpeed = 1.0;
    }

    final obstacle = ObstacleComponent(kind: kind, relativeSpeed: relativeSpeed)
      ..position = Vector2(_road.laneCenterX(lane), -60);

    _obstacles.add(obstacle);
    add(obstacle);
  }

  void _spawnPickup() {
    final lane = _random.nextInt(laneCount);
    final roll = _random.nextDouble();
    final PickupKind kind;
    if (roll < 0.62) {
      kind = PickupKind.coin;
    } else if (roll < 0.86) {
      kind = PickupKind.nitro;
    } else {
      kind = PickupKind.heart;
    }

    final pickup = PickupComponent(kind: kind)
      ..position = Vector2(_road.laneCenterX(lane), -45);
    _pickups.add(pickup);
    add(pickup);
  }

  void _handleObstacleHit(ObstacleComponent obstacle) {
    if (gameState.value != RaceGameState.playing) {
      return;
    }
    obstacle.removeFromParent();
    _obstacles.remove(obstacle);

    if (_player.isInvincible) {
      // Smash through obstacles while nitro shield is active for bonus points.
      if (_player.isBoosting) {
        score.value += 50;
      }
      return;
    }

    lives.value = max(0, lives.value - 1);
    if (lives.value <= 0) {
      gameState.value = RaceGameState.gameOver;
    } else {
      _player.triggerInvincibility();
    }
  }

  void _handlePickupCollected(PickupComponent pickup) {
    if (gameState.value != RaceGameState.playing) {
      return;
    }
    pickup.removeFromParent();
    _pickups.remove(pickup);

    switch (pickup.kind) {
      case PickupKind.coin:
        score.value += 100;
      case PickupKind.nitro:
        score.value += 50;
        _player.activateBoost();
      case PickupKind.heart:
        if (lives.value < maxLives) {
          lives.value++;
        } else {
          score.value += 150;
        }
    }
  }

  void _completeStage() {
    score.value += stage.value * 250;
    isBoosting.value = false;
    gameState.value = RaceGameState.stageClear;
  }

  @override
  KeyEventResult onKeyEvent(
    KeyEvent event,
    Set<LogicalKeyboardKey> keysPressed,
  ) {
    if (event is! KeyDownEvent) {
      return KeyEventResult.ignored;
    }

    if (event.logicalKey == LogicalKeyboardKey.arrowLeft ||
        event.logicalKey == LogicalKeyboardKey.keyA) {
      steerLeft();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.arrowRight ||
        event.logicalKey == LogicalKeyboardKey.keyD) {
      steerRight();
      return KeyEventResult.handled;
    }
    if (event.logicalKey == LogicalKeyboardKey.space ||
        event.logicalKey == LogicalKeyboardKey.enter) {
      if (gameState.value == RaceGameState.ready ||
          gameState.value == RaceGameState.gameOver) {
        startNewGame();
        return KeyEventResult.handled;
      }
      if (gameState.value == RaceGameState.stageClear) {
        startNextStage();
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  @override
  void onTapDown(TapDownEvent event) {
    if (gameState.value != RaceGameState.playing) {
      return;
    }
    if (event.localPosition.x < size.x / 2) {
      steerLeft();
    } else {
      steerRight();
    }
  }

  @override
  void onDragStart(DragStartEvent event) {
    super.onDragStart(event);
    _dragDeltaX = 0;
    _dragHandled = false;
  }

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    if (_dragHandled || gameState.value != RaceGameState.playing) {
      return;
    }
    _dragDeltaX += event.localDelta.x;
    if (_dragDeltaX <= -24) {
      steerLeft();
      _dragHandled = true;
    } else if (_dragDeltaX >= 24) {
      steerRight();
      _dragHandled = true;
    }
  }

  @override
  void onRemove() {
    gameState.dispose();
    stage.dispose();
    lives.dispose();
    score.dispose();
    progress.dispose();
    isBoosting.dispose();
    super.onRemove();
  }
}
