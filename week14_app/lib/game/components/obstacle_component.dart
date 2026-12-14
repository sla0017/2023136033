import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

/// Types of obstacles that appear on the highway.
enum ObstacleKind {
  /// Blue rival sedan driving slower than the player.
  blueCar,

  /// Yellow taxi cab driving down the highway.
  yellowTaxi,

  /// Static orange traffic cone.
  cone,

  /// Slippery oil puddle on the asphalt.
  oilSlick,
}

/// An obstacle moving down a highway lane toward the player.
class ObstacleComponent extends PositionComponent {
  /// Creates an [ObstacleComponent] of the given [kind].
  ObstacleComponent({required this.kind, required this.relativeSpeed}) {
    anchor = Anchor.center;
    size = switch (kind) {
      ObstacleKind.blueCar || ObstacleKind.yellowTaxi => Vector2(42, 72),
      ObstacleKind.cone => Vector2(30, 30),
      ObstacleKind.oilSlick => Vector2(46, 32),
    };
  }

  /// Visual and behavioral variant of this obstacle.
  final ObstacleKind kind;

  /// Downward speed multiplier relative to the road scroll speed.
  final double relativeSpeed;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(
      RectangleHitbox(
        size: Vector2(size.x * 0.78, size.y * 0.8),
        position: Vector2(size.x * 0.11, size.y * 0.1),
      ),
    );
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    switch (kind) {
      case ObstacleKind.blueCar:
        _drawTrafficCar(canvas, const Color(0xFF1E88E5));
      case ObstacleKind.yellowTaxi:
        _drawTrafficCar(canvas, const Color(0xFFFDD835));
      case ObstacleKind.cone:
        _drawCone(canvas);
      case ObstacleKind.oilSlick:
        _drawOilSlick(canvas);
    }
  }

  void _drawTrafficCar(Canvas canvas, Color bodyColor) {
    final w = size.x;
    final h = size.y;

    final wheelPaint = Paint()..color = const Color(0xFF111111);
    canvas.drawRect(Rect.fromLTWH(-2, h * 0.16, 6, 13), wheelPaint);
    canvas.drawRect(Rect.fromLTWH(w - 4, h * 0.16, 6, 13), wheelPaint);
    canvas.drawRect(Rect.fromLTWH(-2, h * 0.68, 6, 13), wheelPaint);
    canvas.drawRect(Rect.fromLTWH(w - 4, h * 0.68, 6, 13), wheelPaint);

    final bodyPaint = Paint()..color = bodyColor;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 2, w - 4, h - 4),
        const Radius.circular(8),
      ),
      bodyPaint,
    );

    final glassPaint = Paint()..color = const Color(0xFF263238);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(7, h * 0.2, w - 14, h * 0.18),
        const Radius.circular(3),
      ),
      glassPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(7, h * 0.58, w - 14, h * 0.18),
        const Radius.circular(3),
      ),
      glassPaint,
    );

    // Taillights facing the player.
    final tailPaint = Paint()..color = const Color(0xFFFF1744);
    canvas.drawRect(Rect.fromLTWH(6, h - 6, 8, 4), tailPaint);
    canvas.drawRect(Rect.fromLTWH(w - 14, h - 6, 8, 4), tailPaint);
  }

  void _drawCone(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final basePaint = Paint()..color = const Color(0xFFFF6D00);
    final stripePaint = Paint()..color = const Color(0xFFFFFFFF);

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(2, 2, w - 4, h - 4),
        const Radius.circular(6),
      ),
      basePaint,
    );
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.28, stripePaint);
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.14, basePaint);
  }

  void _drawOilSlick(Canvas canvas) {
    final w = size.x;
    final h = size.y;
    final oilPaint = Paint()..color = const Color(0xFF141619);
    final shinePaint = Paint()..color = const Color(0xFF455A64);

    canvas.drawOval(Rect.fromLTWH(0, 0, w, h), oilPaint);
    canvas.drawOval(
      Rect.fromLTWH(w * 0.22, h * 0.24, w * 0.3, h * 0.2),
      shinePaint,
    );
  }
}
