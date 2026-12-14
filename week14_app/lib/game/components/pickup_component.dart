import 'dart:ui';

import 'package:flame/collisions.dart';
import 'package:flame/components.dart';

/// Collectible bonus items on the highway.
enum PickupKind {
  /// Gold coin granting bonus points.
  coin,

  /// Nitro boost granting temporary speed and shield.
  nitro,

  /// Repair kit restoring one lost life.
  heart,
}

/// A collectible item scrolling down a highway lane.
class PickupComponent extends PositionComponent {
  /// Creates a [PickupComponent] of the given [kind].
  PickupComponent({required this.kind}) {
    anchor = Anchor.center;
    size = Vector2(30, 30);
  }

  /// The type of bonus item.
  final PickupKind kind;

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    add(RectangleHitbox());
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final w = size.x;
    final h = size.y;

    switch (kind) {
      case PickupKind.coin:
        final outer = Paint()..color = const Color(0xFFFFD600);
        final inner = Paint()..color = const Color(0xFFFFAB00);
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.45, outer);
        canvas.drawCircle(Offset(w / 2, h / 2), w * 0.26, inner);
      case PickupKind.nitro:
        final bg = Paint()..color = const Color(0xFF00B0FF);
        final bolt = Paint()..color = const Color(0xFFFFEA00);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(2, 2, w - 4, h - 4),
            const Radius.circular(8),
          ),
          bg,
        );
        final path = Path()
          ..moveTo(w * 0.56, h * 0.16)
          ..lineTo(w * 0.3, h * 0.54)
          ..lineTo(w * 0.48, h * 0.54)
          ..lineTo(w * 0.42, h * 0.84)
          ..lineTo(w * 0.72, h * 0.44)
          ..lineTo(w * 0.52, h * 0.44)
          ..close();
        canvas.drawPath(path, bolt);
      case PickupKind.heart:
        final bg = Paint()..color = const Color(0xFFFFFFFF);
        final cross = Paint()..color = const Color(0xFFE53935);
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(2, 2, w - 4, h - 4),
            const Radius.circular(8),
          ),
          bg,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(w / 2, h / 2), width: 16, height: 6),
          cross,
        );
        canvas.drawRect(
          Rect.fromCenter(center: Offset(w / 2, h / 2), width: 6, height: 16),
          cross,
        );
    }
  }
}
