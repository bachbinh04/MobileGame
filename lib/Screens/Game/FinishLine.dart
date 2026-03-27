import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/GeometryGame.dart';

class FinishLine extends PositionComponent with HasGameRef<GeometryGame>
{
  static const double SPEED = 400.0;

  FinishLine({required Vector2 position, required double height})
      : super(position: position, size: Vector2(20, height), anchor: Anchor.topLeft);

  @override
  Future<void> onLoad() async
  {
    super.onLoad();
    // Hitbox cho vạch đích
    add(RectangleHitbox());
  }

  @override
  void update(double dt)
  {
    super.update(dt);
    x -= SPEED * dt; // Di chuyển về phía người chơi

    // Nếu vạch đích trôi qua quá xa mà chưa chạm -> Vẫn để đó (không xóa)
    // để đảm bảo logic endgame chạy.
  }

  @override
  void render(Canvas canvas)
  {
    // Vẽ vạch đích kiểu bàn cờ (Checkerboard)
    final paintWhite = Paint()..color = Colors.white;
    final paintBlack = Paint()..color = Colors.black;

    double blockSize = 20.0;
    for (double i = 0; i < size.y; i += blockSize) {
      canvas.drawRect(Rect.fromLTWH(0, i, blockSize, blockSize / 2), paintWhite);
      canvas.drawRect(Rect.fromLTWH(0, i + blockSize / 2, blockSize, blockSize / 2), paintBlack);
    }
  }
}