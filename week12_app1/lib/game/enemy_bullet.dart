import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class EnemyBullet extends PositionComponent with HasGameReference, CollisionCallbacks {
  final Vector2 velocity;
  final Color color;

  EnemyBullet({
    required super.position,
    required this.velocity,
    this.color = Colors.redAccent,
  }) : super(size: Vector2(6, 6), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    add(CircleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    position += velocity * dt;

    final gs = game.size;
    if (position.x < -20 ||
        position.x > gs.x + 20 ||
        position.y < -20 ||
        position.y > gs.y + 20) {
      removeFromParent();
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final center = Offset(size.x / 2, size.y / 2);
    final radius = size.x / 2;

    final glowPaint = Paint()
      ..color = color.withAlpha(90)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    canvas.drawCircle(center, radius + 3, glowPaint);

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [Colors.white, color],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, paint);
  }
}
