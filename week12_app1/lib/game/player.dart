import 'dart:async';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'bullet.dart';
import 'enemy_bullet.dart';

class Player extends PositionComponent with HasGameReference, CollisionCallbacks {
  static const double _shootInterval = 0.18;
  double _shootTimer = 0;
  bool _invincible = false;
  double _invincibleTimer = 0;
  final double _invincibleDuration = 2.0;
  int _blinkCount = 0;
  double _opacity = 1.0;

  Player({required super.position}) : super(size: Vector2(32, 36), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    add(CircleHitbox(radius: 8, anchor: Anchor.center, position: size / 2));
  }

  @override
  void update(double dt) {
    super.update(dt);
    _shootTimer += dt;
    if (_shootTimer >= _shootInterval) {
      _shoot();
      _shootTimer = 0;
    }

    if (_invincible) {
      _invincibleTimer += dt;
      _blinkCount++;
      if (_blinkCount % 4 < 2) {
        _opacity = 0.3;
      } else {
        _opacity = 1.0;
      }
      if (_invincibleTimer >= _invincibleDuration) {
        _invincible = false;
        _opacity = 1.0;
      }
    }
  }

  void _shoot() {
    final bullet1 = PlayerBullet(position: position + Vector2(-8, -18));
    final bullet2 = PlayerBullet(position: position + Vector2(8, -18));
    game.add(bullet1);
    game.add(bullet2);
  }

  void hit() {
    if (_invincible) return;
    _invincible = true;
    _invincibleTimer = 0;
    _blinkCount = 0;
    (game as dynamic).loseLife();
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is EnemyBullet) {
      other.removeFromParent();
      hit();
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.saveLayer(
      Rect.fromLTWH(0, 0, size.x, size.y),
      Paint()..color = Colors.white.withAlpha((_opacity * 255).toInt()),
    );
    _drawShip(canvas);
    canvas.restore();
  }

  void _drawShip(Canvas canvas) {
    final w = size.x;
    final h = size.y;

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.cyanAccent, Colors.blue.shade700],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final bodyPath = Path()
      ..moveTo(w / 2, 0)
      ..lineTo(w * 0.85, h * 0.7)
      ..lineTo(w / 2, h * 0.55)
      ..lineTo(w * 0.15, h * 0.7)
      ..close();
    canvas.drawPath(bodyPath, bodyPaint);

    final wingPaint = Paint()..color = Colors.blue.shade900;
    final leftWing = Path()
      ..moveTo(w * 0.15, h * 0.7)
      ..lineTo(0, h)
      ..lineTo(w * 0.45, h * 0.75)
      ..close();
    final rightWing = Path()
      ..moveTo(w * 0.85, h * 0.7)
      ..lineTo(w, h)
      ..lineTo(w * 0.55, h * 0.75)
      ..close();
    canvas.drawPath(leftWing, wingPaint);
    canvas.drawPath(rightWing, wingPaint);

    final flamePaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.orangeAccent, Colors.red.withAlpha(0)],
      ).createShader(Rect.fromLTWH(w / 2 - 8, h * 0.75, 16, 12));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.85), width: 12, height: 10),
      flamePaint,
    );

    final cockpitPaint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white, Colors.cyanAccent.withAlpha(128)],
      ).createShader(Rect.fromLTWH(w / 2 - 5, h * 0.15, 10, 10));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.3), width: 10, height: 12),
      cockpitPaint,
    );
  }
}
