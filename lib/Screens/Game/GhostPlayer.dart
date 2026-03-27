import 'package:flame/components.dart';
import 'package:flutter/material.dart';
import 'GeometryGame.dart';

class GhostPlayer extends PositionComponent with HasGameRef<GeometryGame> {
  // Biến màu gốc
  Color _color = Colors.redAccent.withOpacity(0.5);

  GhostPlayer() {
    size = Vector2(40, 40);
    anchor = Anchor.center;
    position = Vector2(-100, -100);
  }

  // 👇 --- BỔ SUNG ĐOẠN NÀY ĐỂ SỬA LỖI --- 👇

  // 1. Getter: Để lấy độ mờ hiện tại (dùng cho phép tính trừ)
  double get opacity => _color.opacity;

  // 2. Setter: Để gán độ mờ mới (khi Bot chết dần)
  set opacity(double value) {
    // Đảm bảo giá trị luôn từ 0.0 đến 1.0
    double newOpacity = value.clamp(0.0, 1.0);
    // Cập nhật lại màu với độ mờ mới
    _color = _color.withOpacity(newOpacity);
  }

  // 👆 --- HẾT PHẦN BỔ SUNG --- 👆

  void updatePosition(double newX, double newY, double newAngle) {
    position = Vector2(newX, newY);
    angle = newAngle;
  }

  void setColor(Color newColor) {
    _color = newColor;
  }

  @override
  void render(Canvas canvas) {
    final paint = Paint()..color = _color;
    canvas.drawRect(size.toRect(), paint);

    final borderPaint = Paint()
      ..color = Colors.white.withOpacity(0.6 * _color.opacity) // Viền cũng mờ theo thân
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawRect(size.toRect(), borderPaint);

    final eyePaint = Paint()..color = Colors.white.withOpacity(0.8 * _color.opacity);
    canvas.drawRect(Rect.fromLTWH(size.x * 0.6, size.y * 0.2, size.x/4, size.y/4), eyePaint);
  }
}