import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

class StarBackground extends Component with HasGameReference {
  final List<_Star> _stars = [];
  bool _initialized = false;

  @override
  void update(double dt) {
    if (!_initialized && game.size.x > 0) {
      _init();
      _initialized = true;
    }
    for (final star in _stars) {
      star.y += star.speed * dt;
      if (star.y > game.size.y) {
        star.y = 0;
        star.x = Random().nextDouble() * game.size.x;
      }
    }
  }

  void _init() {
    final r = Random();
    for (int i = 0; i < 120; i++) {
      _stars.add(_Star(
        x: r.nextDouble() * game.size.x,
        y: r.nextDouble() * game.size.y,
        radius: r.nextDouble() * 1.8 + 0.3,
        speed: r.nextDouble() * 60 + 20,
        brightness: r.nextDouble() * 0.7 + 0.3,
      ));
    }
  }

  @override
  void render(Canvas canvas) {
    for (final star in _stars) {
      final paint = Paint()..color = Colors.white.withAlpha((star.brightness * 255).toInt());
      canvas.drawCircle(Offset(star.x, star.y), star.radius, paint);
    }
  }
}

class _Star {
  double x, y, radius, speed, brightness;
  _Star({required this.x, required this.y, required this.radius, required this.speed, required this.brightness});
}
