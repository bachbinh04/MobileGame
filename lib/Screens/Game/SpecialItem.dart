import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/GeometryGame.dart';

enum ItemType {
  autoJump,
  autoFlip,
  grow,
  shrink,
  coin,
  speedUp,
  slowDown
}

class SpecialItem extends PositionComponent with HasGameRef<GeometryGame>
{
  final ItemType type;
  static const double SPEED = 400.0;

  SpecialItem({required Vector2 position, required this.type})
      : super(position: position, size: Vector2(40, 40), anchor: Anchor.center);

  @override
  Future<void> onLoad() async
  {
    super.onLoad();
    add(CircleHitbox()); // Hitbox hình tròn
  }

  @override
  void update(double dt)
  {
    super.update(dt);
    x -= SPEED * dt;
    if (x < -100) removeFromParent();
  }

  @override
  void render(Canvas canvas)
  {
    final paint = Paint();
    final iconPaint = Paint()..color = Colors.white..style = PaintingStyle.fill;

    // Vẽ nền tròn (Giống bong bóng hoặc huy hiệu)
    switch (type) {
      case ItemType.autoJump:
        paint.color = Colors.orange;
        canvas.drawCircle(Offset(20, 20), 20, paint);
        canvas.drawCircle(Offset(20, 20), 8, iconPaint); // Tâm trắng
        break;

      case ItemType.autoFlip:
        paint.color = Colors.purpleAccent;
        canvas.drawCircle(Offset(20, 20), 20, paint);
        // Vẽ vòng tròn đồng tâm
        canvas.drawCircle(Offset(20, 20), 15, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
        break;

      case ItemType.grow:
        paint.color = Colors.blue;
        canvas.drawRect(size.toRect(), paint); // Hình vuông bo góc
        break;

      case ItemType.shrink:
        paint.color = Colors.green;
        canvas.drawRect(Rect.fromLTWH(10, 10, 20, 20), paint);
        break;

      case ItemType.coin:
        paint.color = Colors.amber;
        canvas.drawCircle(Offset(20, 20), 18, paint);
        canvas.drawCircle(Offset(20, 20), 14, Paint()..color = Colors.yellow[100]!..style = PaintingStyle.stroke..strokeWidth = 3);
        break;

    // 👇 SỬA GIAO DIỆN TĂNG TỐC / GIẢM TỐC
      case ItemType.speedUp:
      // Hình tròn Xanh + 2 mũi tên phải (>>)
        paint.color = Colors.teal;
        canvas.drawCircle(Offset(20, 20), 20, paint);
        // Vẽ ký hiệu >>
        _drawArrow(canvas, iconPaint, 12, 20);
        _drawArrow(canvas, iconPaint, 22, 20);
        break;

      case ItemType.slowDown:
      // Hình tròn Đỏ + 2 mũi tên trái (<<)
        paint.color = Colors.deepOrange;
        canvas.drawCircle(Offset(20, 20), 20, paint);
        // Vẽ ký hiệu <<
        _drawArrow(canvas, iconPaint, 28, 20, isLeft: true);
        _drawArrow(canvas, iconPaint, 18, 20, isLeft: true);
        break;
    }
  }

  // Hàm vẽ mũi tên nhỏ
  void _drawArrow(Canvas canvas, Paint paint, double startX, double startY, {bool isLeft = false}) {
    final path = Path();
    if (isLeft) {
      path.moveTo(startX, startY - 6);
      path.lineTo(startX - 8, startY);
      path.lineTo(startX, startY + 6);
    } else {
      path.moveTo(startX, startY - 6);
      path.lineTo(startX + 8, startY);
      path.lineTo(startX, startY + 6);
    }
    path.close();
    canvas.drawPath(path, paint);
  }
}