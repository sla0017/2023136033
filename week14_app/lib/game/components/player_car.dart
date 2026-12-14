import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

import 'obstacle_component.dart';
import 'pickup_component.dart';

/// The player-controlled classic arcade race car.
class PlayerCar extends PositionComponent with CollisionCallbacks {
  /// Creates a [PlayerCar] starting in [initialLane].
  PlayerCar({
    required this.laneCount,
    this.onObstacleHit,
    this.onPickupCollected,
    int initialLane = 1,
  }) : currentLane = initialLane {
    anchor = Anchor.center;
    size = Vector2(44, 76);
  }

  /// Total number of lanes on the road.
  final int laneCount;

  /// Called when the car collides with an [ObstacleComponent].
  final void Function(ObstacleComponent obstacle)? onObstacleHit;

  /// Called when the car collects a [PickupComponent].
  final void Function(PickupComponent pickup)? onPickupCollected;

  /// Current target lane index (0-based from left to right).
  int currentLane;

  /// Target horizontal position for smooth lane transitions.
  double targetX = 0;

  /// Remaining invincibility duration in seconds after taking damage.
  double invincibilityTimer = 0;

  /// Remaining nitro boost duration in seconds.
  double boostTimer = 0;

  double _tiltAngle = 0;
  double _blinkAccumulator = 0;

  /// Whether the player is currently invincible from a hit or nitro boost.
  bool get isInvincible => invincibilityTimer > 0 || boostTimer > 0;

  /// Whether nitro boost is currently active.
  bool get isBoosting => boostTimer > 0;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(
      RectangleHitbox(
        size: Vector2(size.x * 0.78, size.y * 0.84),
        position: Vector2(size.x * 0.11, size.y * 0.08),
      ),
    );
  }

  @override
  void onCollisionStart(
    Set<Vector2> intersectionPoints,
    PositionComponent other,
  ) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is ObstacleComponent) {
      onObstacleHit?.call(other);
    } else if (other is PickupComponent) {
      onPickupCollected?.call(other);
    }
  }

  /// Moves the car one lane to the left if possible.
  void moveLeft() {
    if (currentLane > 0) {
      currentLane--;
    }
  }

  /// Moves the car one lane to the right if possible.
  void moveRight() {
    if (currentLane < laneCount - 1) {
      currentLane++;
    }
  }

  /// Activates post-collision invincibility frames.
  void triggerInvincibility([double duration = 1.6]) {
    invincibilityTimer = duration;
  }

  /// Activates a temporary nitro speed boost.
  void activateBoost([double duration = 2.5]) {
    boostTimer = duration;
  }

  /// Resets timers and lane state for a fresh stage or restart.
  void resetState(int lane) {
    currentLane = lane;
    invincibilityTimer = 0;
    boostTimer = 0;
    _tiltAngle = 0;
    angle = 0;
  }

  @override
  void update(double dt) {
    super.update(dt);

    // Smoothly interpolate toward the target lane center.
    final dx = targetX - position.x;
    position.x += dx * (dt * 14).clamp(0.0, 1.0);

    // Subtle steering tilt based on horizontal velocity.
    final desiredTilt = (dx / 120).clamp(-0.22, 0.22);
    _tiltAngle += (desiredTilt - _tiltAngle) * (dt * 16).clamp(0.0, 1.0);
    angle = _tiltAngle;

    if (invincibilityTimer > 0) {
      invincibilityTimer = (invincibilityTimer - dt).clamp(0.0, 10.0);
      _blinkAccumulator += dt;
    } else {
      _blinkAccumulator = 0;
    }

    if (boostTimer > 0) {
      boostTimer = (boostTimer - dt).clamp(0.0, 10.0);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    // Blink during post-hit invincibility.
    if (invincibilityTimer > 0 && ((_blinkAccumulator * 14).floor().isOdd)) {
      return;
    }

    final w = size.x;
    final h = size.y;

    // Nitro exhaust flame when boosting.
    if (isBoosting) {
      final outerFlame = Paint()..color = const Color(0xFFFF6D00);
      final innerFlame = Paint()..color = const Color(0xFFFFEA00);
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.35, h + 10),
          width: 10,
          height: 22,
        ),
        outerFlame,
      );
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(w * 0.65, h + 10),
          width: 10,
          height: 22,
        ),
        outerFlame,
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(w * 0.5, h + 8), width: 10, height: 16),
        innerFlame,
      );
    }

    // Wheels.
    final wheelPaint = Paint()..color = const Color(0xFF151515);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-2, h * 0.14, 7, 15),
        const Radius.circular(2),
      ),
      wheelPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 5, h * 0.14, 7, 15),
        const Radius.circular(2),
      ),
      wheelPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(-2, h * 0.68, 7, 15),
        const Radius.circular(2),
      ),
      wheelPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(w - 5, h * 0.68, 7, 15),
        const Radius.circular(2),
      ),
      wheelPaint,
    );

    // Main chassis (classic arcade red).
    final bodyColor = isBoosting
        ? const Color(0xFFFFAB00)
        : const Color(0xFFE53935);
    final bodyPaint = Paint()..color = bodyColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(3, 2, w - 6, h - 4),
        const Radius.circular(10),
      ),
      bodyPaint,
    );

    // Racing stripe down the center.
    final stripePaint = Paint()..color = const Color(0xFFFFF176);
    canvas.drawRect(Rect.fromLTWH(w * 0.43, 4, w * 0.14, h - 8), stripePaint);

    // Windshield and rear window.
    final glassPaint = Paint()..color = const Color(0xFF263238);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(8, h * 0.24, w - 16, h * 0.2),
        const Radius.circular(4),
      ),
      glassPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(9, h * 0.62, w - 18, h * 0.14),
        const Radius.circular(3),
      ),
      glassPaint,
    );

    // Headlights.
    final headlightPaint = Paint()..color = const Color(0xFFFFF9C4);
    canvas.drawRect(Rect.fromLTWH(7, 3, 8, 4), headlightPaint);
    canvas.drawRect(Rect.fromLTWH(w - 15, 3, 8, 4), headlightPaint);

    // Boost shield outline.
    if (isBoosting) {
      final shieldPaint = Paint()
        ..color = const Color(0xFF40C4FF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, w, h),
          const Radius.circular(12),
        ),
        shieldPaint,
      );
    }
  }
}
