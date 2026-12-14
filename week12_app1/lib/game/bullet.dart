import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class PlayerBullet extends PositionComponent with HasGameReference, CollisionCallbacks {
  static const double _speed = 500.0;

  PlayerBullet({required super.position})
      : super(size: Vector2(4, 14), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    position.y -= _speed * dt;
    if (position.y < -20) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final paint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.white, Colors.cyanAccent],
      ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));

    final glowPaint = Paint()
      ..color = Colors.cyanAccent.withAlpha(100)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(-2, 0, size.x + 4, size.y), const Radius.circular(3)),
      glowPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
          Rect.fromLTWH(0, 0, size.x, size.y), const Radius.circular(2)),
      paint,
    );
  }
}
