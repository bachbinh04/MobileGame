// (Giữ nguyên code Spike cũ của bạn, không cần sửa gì nhiều)
// Chỉ đảm bảo nó có Hitbox là được.
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/GeometryGame.dart';

class Spike extends PositionComponent with HasGameRef<GeometryGame> {
  static const double SPEED = 400.0;

  Spike({required Vector2 position})
      : super(position: position, size: Vector2(40, 40), anchor: Anchor.bottomCenter);

  @override
  Future<void> onLoad() async {
    super.onLoad();
    add(PolygonHitbox([
      Vector2(size.x / 2, 0),
      Vector2(0, size.y),
      Vector2(size.x, size.y),
    ]));
  }

  @override
  void update(double dt) {
    super.update(dt);
    x -= SPEED * dt;
    if (x < -100) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    final path = Path()..moveTo(size.x / 2, 0)..lineTo(0, size.y)..lineTo(size.x, size.y)..close();
    canvas.drawPath(path, Paint()..color = Colors.red);
    canvas.drawPath(path, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
  }
}