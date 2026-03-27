import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/GeometryGame.dart';

class BlackCube extends PositionComponent with HasGameRef<GeometryGame> {
  // Tốc độ di chuyển bằng với Gai (để tạo cảm giác mọi thứ cùng trôi đi)
  static const double SPEED = 400.0;

  BlackCube({required Vector2 position, required Vector2 size})
      : super(position: position, size: size, anchor: Anchor.topLeft);

  @override
  Future<void> onLoad() async {
    super.onLoad();
    // Hitbox chữ nhật cứng
    add(RectangleHitbox(isSolid: true));
  }

  @override
  void update(double dt) {
    super.update(dt);
    x -= SPEED * dt; // Di chuyển sang trái

    // Ra khỏi màn hình -> Xóa
    if (x < -size.x) removeFromParent();
  }

  @override
  void render(Canvas canvas) {
    // Vẽ khối Đen
    final paint = Paint()..color = Colors.black;
    canvas.drawRect(size.toRect(), paint);

    // Viền trắng (hoặc Xám) để nhìn thấy trên nền tối
    final border = Paint()
      ..color = Colors.white54
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(size.toRect(), border);

    // Vẽ chéo để tạo cảm giác "Khối cứng"
    canvas.drawLine(Offset(0, 0), Offset(size.x, size.y), border);
  }
}