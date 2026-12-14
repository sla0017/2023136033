import 'dart:ui';

import 'package:flame/components.dart';

/// Renders the scrolling classic arcade 4-lane highway, curbs, and finish line.
class RoadComponent extends PositionComponent {
  /// Creates a [RoadComponent] with the given [laneCount].
  RoadComponent({this.laneCount = 4});

  /// Number of traffic lanes on the road.
  final int laneCount;

  double _scrollOffset = 0;
  double _finishLineY = -200;
  bool _showFinishLine = false;

  /// Current road scroll speed in logical pixels per second.
  double speed = 340;

  /// Width of the grass shoulder on each side of the road.
  double get shoulderWidth => size.x * 0.12;

  /// Width of the asphalt road excluding shoulders.
  double get roadWidth => size.x - (shoulderWidth * 2);

  /// Width of a single traffic lane.
  double get laneWidth => roadWidth / laneCount;

  /// Returns the horizontal center coordinate for [laneIndex].
  double laneCenterX(int laneIndex) {
    final clamped = laneIndex.clamp(0, laneCount - 1);
    return shoulderWidth + (laneWidth * (clamped + 0.5));
  }

  /// Triggers the checkered finish line to scroll down from the top.
  void triggerFinishLine() {
    if (!_showFinishLine) {
      _showFinishLine = true;
      _finishLineY = -48;
    }
  }

  /// Resets the finish line state for a new stage.
  void resetFinishLine() {
    _showFinishLine = false;
    _finishLineY = -200;
  }

  /// Advances the road scrolling animation by [dt] seconds.
  void advance(double dt) {
    _scrollOffset = (_scrollOffset + speed * dt) % 80;
    if (_showFinishLine) {
      _finishLineY += speed * dt;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);
    final width = size.x;
    final height = size.y;
    if (width <= 0 || height <= 0) {
      return;
    }

    // Grass shoulders (classic arcade green).
    final grassPaint = Paint()..color = const Color(0xFF2E9E44);
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), grassPaint);

    // Subtle grass stripes for speed sensation.
    final darkGrassPaint = Paint()..color = const Color(0xFF258438);
    const stripeHeight = 40.0;
    for (double y = -80 + _scrollOffset; y < height; y += 80) {
      canvas.drawRect(
        Rect.fromLTWH(0, y, shoulderWidth, stripeHeight),
        darkGrassPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(width - shoulderWidth, y, shoulderWidth, stripeHeight),
        darkGrassPaint,
      );
    }

    // Asphalt road surface.
    final roadPaint = Paint()..color = const Color(0xFF2C3038);
    canvas.drawRect(
      Rect.fromLTWH(shoulderWidth, 0, roadWidth, height),
      roadPaint,
    );

    // Red and white classic arcade curbs.
    const curbWidth = 10.0;
    final redPaint = Paint()..color = const Color(0xFFE53935);
    final whitePaint = Paint()..color = const Color(0xFFF5F5F5);

    for (double y = -80 + _scrollOffset; y < height; y += 40) {
      final isRed = ((y - _scrollOffset) ~/ 40).isEven;
      final curbPaint = isRed ? redPaint : whitePaint;
      canvas.drawRect(
        Rect.fromLTWH(shoulderWidth - curbWidth, y, curbWidth, 40),
        curbPaint,
      );
      canvas.drawRect(
        Rect.fromLTWH(shoulderWidth + roadWidth, y, curbWidth, 40),
        curbPaint,
      );
    }

    // Dashed white lane dividers.
    final dividerPaint = Paint()..color = const Color(0xFFE0E0E0);
    for (int lane = 1; lane < laneCount; lane++) {
      final x = shoulderWidth + laneWidth * lane - 2;
      for (double y = -80 + _scrollOffset; y < height; y += 80) {
        canvas.drawRect(Rect.fromLTWH(x, y, 4, 42), dividerPaint);
      }
    }

    // Checkered finish line when approaching stage end.
    if (_showFinishLine && _finishLineY < height + 60) {
      _drawFinishLine(canvas, _finishLineY);
    }
  }

  void _drawFinishLine(Canvas canvas, double topY) {
    const rows = 2;
    const cellSize = 18.0;
    final cols = (roadWidth / cellSize).ceil();
    final blackPaint = Paint()..color = const Color(0xFF111111);
    final whitePaint = Paint()..color = const Color(0xFFFFFFFF);

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final x = shoulderWidth + c * cellSize;
        final w = (x + cellSize > shoulderWidth + roadWidth)
            ? (shoulderWidth + roadWidth - x)
            : cellSize;
        final paint = (r + c).isEven ? whitePaint : blackPaint;
        canvas.drawRect(
          Rect.fromLTWH(x, topY + r * cellSize, w, cellSize),
          paint,
        );
      }
    }
  }
}
