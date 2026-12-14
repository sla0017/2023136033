import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'bullet.dart';
import 'enemy_bullet.dart';
import 'shooting_game.dart';

enum EnemyType { spread, circle, aimed, spiral }

class Enemy extends PositionComponent with HasGameReference, CollisionCallbacks {
  final EnemyType type;
  final int wave;
  int _hp;
  final double _shootInterval;
  double _shootTimer = 0;
  double _moveTimer = 0;
  final double _moveSpeed = 80;
  final Random _random = Random();
  double _angle = 0;

  Enemy({
    required super.position,
    required this.type,
    required this.wave,
  })  : _hp = _baseHp(type) + wave,
        _shootInterval = (_baseInterval(type) - wave * 0.05).clamp(0.1, 10.0),
        super(size: Vector2(44, 40), anchor: Anchor.center);

  static int _baseHp(EnemyType t) {
    switch (t) {
      case EnemyType.spread: return 3;
      case EnemyType.circle: return 4;
      case EnemyType.aimed:  return 5;
      case EnemyType.spiral: return 6;
    }
  }

  static double _baseInterval(EnemyType t) {
    switch (t) {
      case EnemyType.spread: return 1.2;
      case EnemyType.circle: return 1.0;
      case EnemyType.aimed:  return 0.9;
      case EnemyType.spiral: return 0.15;
    }
  }

  @override
  Future<void> onLoad() async {
    add(RectangleHitbox());
  }

  @override
  void update(double dt) {
    super.update(dt);
    _moveTimer += dt;

    if (position.y < game.size.y * 0.25) {
      position.y += _moveSpeed * dt;
    } else {
      position.x += sin(_moveTimer * 1.2) * _moveSpeed * 0.6 * dt;
      position.x = position.x.clamp(30, game.size.x - 30);
    }

    if (position.y > game.size.y + 50) {
      removeFromParent();
      return;
    }

    _shootTimer += dt;
    if (_shootTimer >= _shootInterval) {
      _fire();
      _shootTimer = 0;
    }
  }

  void _fire() {
    switch (type) {
      case EnemyType.spread:
        _fireSpread();
      case EnemyType.circle:
        _fireCircle();
      case EnemyType.aimed:
        _fireAimed();
      case EnemyType.spiral:
        _fireSpiral();
    }
  }

  void _fireSpread() {
    for (int i = -1; i <= 1; i++) {
      final angle = pi / 2 + i * (pi / 10);
      final vel = Vector2(cos(angle), sin(angle)) * 180;
      game.add(EnemyBullet(
          position: position.clone(), velocity: vel, color: Colors.orangeAccent));
    }
  }

  void _fireCircle() {
    const count = 12;
    for (int i = 0; i < count; i++) {
      final angle = (2 * pi / count) * i;
      final vel = Vector2(cos(angle), sin(angle)) * 150;
      game.add(EnemyBullet(
          position: position.clone(), velocity: vel, color: Colors.pinkAccent));
    }
  }

  void _fireAimed() {
    final shootingGame = game as ShootingGame;
    final playerPos = shootingGame.player.position;
    final dir = (playerPos - position).normalized();
    final vel = dir * 220;
    game.add(EnemyBullet(
        position: position.clone(), velocity: vel, color: Colors.redAccent));
    for (int i = -1; i <= 1; i += 2) {
      final spread = Vector2(-dir.y, dir.x) * (i * 30.0);
      game.add(EnemyBullet(
        position: position.clone(),
        velocity: vel + spread,
        color: Colors.red.shade200,
      ));
    }
  }

  void _fireSpiral() {
    _angle += 0.4;
    for (int i = 0; i < 3; i++) {
      final a = _angle + (2 * pi / 3) * i;
      final vel = Vector2(cos(a), sin(a)) * 160;
      game.add(EnemyBullet(
          position: position.clone(), velocity: vel, color: Colors.purpleAccent));
    }
  }

  void hit(int damage) {
    _hp -= damage;
    if (_hp <= 0) {
      _explode();
      removeFromParent();
      (game as ShootingGame).addScore(_scoreValue());
    }
  }

  int _scoreValue() {
    switch (type) {
      case EnemyType.spread: return 100;
      case EnemyType.circle: return 150;
      case EnemyType.aimed:  return 200;
      case EnemyType.spiral: return 300;
    }
  }

  void _explode() {
    for (int i = 0; i < 8; i++) {
      final angle = (2 * pi / 8) * i;
      final vel = Vector2(cos(angle), sin(angle)) * (50 + _random.nextDouble() * 60);
      game.add(_Particle(position: position.clone(), velocity: vel));
    }
  }

  @override
  void onCollisionStart(Set<Vector2> intersectionPoints, PositionComponent other) {
    super.onCollisionStart(intersectionPoints, other);
    if (other is PlayerBullet) {
      other.removeFromParent();
      hit(1);
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    _drawEnemy(canvas);
    _drawHpBar(canvas);
  }

  void _drawEnemy(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final color = _enemyColor();

    final bodyPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withAlpha(230), color.shade900],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    final bodyPath = Path()
      ..moveTo(w / 2, h)
      ..lineTo(w * 0.85, h * 0.3)
      ..lineTo(w / 2, h * 0.45)
      ..lineTo(w * 0.15, h * 0.3)
      ..close();
    canvas.drawPath(bodyPath, bodyPaint);

    final wingPaint = Paint()..color = color.shade800;
    final leftWing = Path()
      ..moveTo(w * 0.15, h * 0.3)
      ..lineTo(0, 0)
      ..lineTo(w * 0.45, h * 0.25)
      ..close();
    final rightWing = Path()
      ..moveTo(w * 0.85, h * 0.3)
      ..lineTo(w, 0)
      ..lineTo(w * 0.55, h * 0.25)
      ..close();
    canvas.drawPath(leftWing, wingPaint);
    canvas.drawPath(rightWing, wingPaint);

    final eyePaint = Paint()..color = Colors.white.withAlpha(230);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w / 2, h * 0.65), width: 10, height: 8),
      eyePaint,
    );
  }

  MaterialColor _enemyColor() {
    switch (type) {
      case EnemyType.spread: return Colors.orange;
      case EnemyType.circle: return Colors.pink;
      case EnemyType.aimed:  return Colors.red;
      case EnemyType.spiral: return Colors.purple;
    }
  }

  void _drawHpBar(Canvas canvas) {
    final maxHp = _baseHp(type) + wave;
    final ratio = _hp / maxHp;
    const barH = 4.0;
    final bgPaint = Paint()..color = Colors.grey.shade800;
    final fgPaint = Paint()
      ..color = ratio > 0.5
          ? Colors.greenAccent
          : (ratio > 0.25 ? Colors.orangeAccent : Colors.redAccent);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, -8, size.x, barH), const Radius.circular(2)),
      bgPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(0, -8, size.x * ratio, barH), const Radius.circular(2)),
      fgPaint,
    );
  }
}

class _Particle extends PositionComponent with HasGameReference {
  final Vector2 velocity;
  double _life = 0.5;
  final Color _color;

  _Particle({required super.position, required this.velocity})
      : _color = [Colors.orange, Colors.red, Colors.yellow][Random().nextInt(3)],
        super(size: Vector2(4, 4), anchor: Anchor.center);

  @override
  void update(double dt) {
    super.update(dt);
    position += velocity * dt;
    _life -= dt;
    if (_life <= 0) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final alpha = ((_life / 0.5).clamp(0.0, 1.0) * 255).toInt();
    final paint = Paint()..color = _color.withAlpha(alpha);
    canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x / 2, paint);
  }
}
