import 'dart:math';
import 'package:flame/collisions.dart';
import 'package:flame/components.dart';
import 'package:flame/effects.dart';
import 'package:flutter/material.dart';

import 'package:nhom1_anhbinhdaituoi/Screens/Game/GeometryGame.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/Spike.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SpecialItem.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/BlackCube.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/FinishLine.dart';

class CubePlayer extends PositionComponent with HasGameRef<GeometryGame>, CollisionCallbacks, HasPaint
{
  static const double GRAVITY = 1400.0;
  static const double BASE_SIZE = 40.0;
  static const double DEFAULT_X = 100.0;

  static final double JUMP_FORCE = -sqrt(2 * GRAVITY * 60.0);

  double _ySpeed = 0.0;
  double _gravity = GRAVITY;
  bool isUpsideDown = false;
  double sizeMultiplier = 1.0;
  bool isOnPlatform = false;
  int _jumpCount = 0;
  static const int MAX_JUMPS = 2;

  bool isInvincible = false;
  final double invincibleDuration = 3.0;
  Timer? _invincibleTimer;

  // Biến hiệu ứng tốc độ 30s
  double _targetX = DEFAULT_X;
  Timer? _speedEffectTimer;
  bool _hasSpeedEffect = false;

  CubePlayer()
  {
    size = Vector2(BASE_SIZE, BASE_SIZE);
    anchor = Anchor.center;
  }

  @override
  Future<void> onLoad() async
  {
    super.onLoad();
    resetState();
    add(RectangleHitbox(position: Vector2(4, 4), size: Vector2(32, 32)));
  }

  @override
  void update(double dt)
  {
    super.update(dt);
    isOnPlatform = false;

    if (isInvincible) {
      _invincibleTimer?.update(dt);
      if (_invincibleTimer?.finished == true) _endInvincibility();
    }

    if (_hasSpeedEffect) {
      _speedEffectTimer?.update(dt);
      if (_speedEffectTimer?.finished == true) {
        _hasSpeedEffect = false;
        _targetX = DEFAULT_X;
      }
    }

    _ySpeed += _gravity * dt;
    y += _ySpeed * dt;

    double barHeight = GeometryGame.BAR_HEIGHT;
    double ceilingLimit = barHeight + (size.y / 2);
    double groundLimit = gameRef.size.y - barHeight - (size.y / 2);

    if (y >= groundLimit) {
      y = groundLimit; if (!isUpsideDown) _ySpeed = 0; isOnPlatform = true; _jumpCount = 0;
    } else if (y <= ceilingLimit) {
      y = ceilingLimit; if (isUpsideDown) _ySpeed = 0; isOnPlatform = true; _jumpCount = 0;
    }

    // Logic di chuyển mượt
    if ((x - _targetX).abs() > 2.0) {
      double moveSpeed = 100.0;
      if (x < _targetX) {
        x += moveSpeed * dt;
        if (x > _targetX) x = _targetX;
      } else {
        x -= moveSpeed * dt;
        if (x < _targetX) x = _targetX;
      }
    } else {
      x = _targetX;
    }

    if (x < 10) x = 10;
  }

  @override
  void onCollision(Set<Vector2> intersectionPoints, PositionComponent other)
  {
    super.onCollision(intersectionPoints, other);

    if (other is Spike) {
      if (!isInvincible) {
        gameRef.addMistake(); other.removeFromParent(); _activateInvincibility();
      }
    }
    else if (other is SpecialItem) {
      _handleItemEffect(other.type);
      other.removeFromParent();
    }
    else if (other is BlackCube) {
      if (!isInvincible) _handleSolidCollision(other);
    }
    else if (other is FinishLine) {
      gameRef.onPlayerReachFinishLine();
    }
  }

  void _handleSolidCollision(BlackCube cube)
  {
    final playerRect = toRect();
    final cubeRect = cube.toRect();
    final intersection = playerRect.intersect(cubeRect);

    if (intersection.width > intersection.height) {
      if (_ySpeed > 0 && center.y < cube.center.y) {
        y = cube.y - (height / 2); _ySpeed = 0; isOnPlatform = true; _jumpCount = 0;
      } else if (_ySpeed < 0 && center.y > cube.center.y) {
        y = cube.y + cube.height + (height / 2); _ySpeed = 0;
      }
    } else {
      // SỬA: Thay vì bị kẹt X, khi chạm cạnh thì tính 1 lỗi và lướt qua luôn
      if (center.x < cube.center.x) {
        if (!isInvincible) {
          gameRef.addMistake();
          _activateInvincibility();
          // Không cập nhật X để không bị khựng lại
        }
      }
    }
  }

  void _activateInvincibility()
  {
    if (isInvincible) return;
    isInvincible = true;
    _invincibleTimer = Timer(invincibleDuration);
    add(OpacityEffect.to(0.2, EffectController(duration: 0.1, reverseDuration: 0.1, infinite: true))..removeOnFinish = true);
  }

  void _endInvincibility() {
    isInvincible = false;
    _invincibleTimer = null;
    removeAll(children.whereType<OpacityEffect>());
    opacity = 1.0;
  }

  void jump() { if (_jumpCount < MAX_JUMPS) { _ySpeed = isUpsideDown ? -JUMP_FORCE : JUMP_FORCE; _jumpCount++; isOnPlatform = false; } }

  void _handleItemEffect(ItemType type) {
    switch (type) {
      case ItemType.speedUp:
        _applySpeedEffect(250.0);
        gameRef.addScore(15);
        break;
      case ItemType.slowDown:
        _applySpeedEffect(20.0);
        gameRef.addScore(5);
        break;
      case ItemType.coin:
        gameRef.addScore(10);
        break;
      case ItemType.autoJump:
        jump();
        gameRef.addScore(5);
        break;
      case ItemType.autoFlip:
        flipGravity();
        gameRef.addScore(5);
        break;
      case ItemType.grow:
        sizeMultiplier = 1.5; _updateSize();
        gameRef.addScore(20);
        break;
      case ItemType.shrink:
        sizeMultiplier = 0.7; _updateSize();
        gameRef.addScore(10);
        break;
    }
  }

  void _applySpeedEffect(double targetX) { _targetX = targetX; _hasSpeedEffect = true; _speedEffectTimer = Timer(30.0); _speedEffectTimer!.start(); }
  void _updateSize() { size = Vector2(BASE_SIZE * sizeMultiplier, BASE_SIZE * sizeMultiplier); }

  void resetState() {
    position = Vector2(DEFAULT_X, gameRef.size.y / 2);
    _ySpeed = 0.0;
    _gravity = GRAVITY.abs();
    isUpsideDown = false;
    sizeMultiplier = 1.0;
    scale = Vector2(1, 1);
    isOnPlatform = false;
    _jumpCount = 0;
    _invincibleTimer?.stop();
    _invincibleTimer = null;
    _endInvincibility();
    _updateSize();
    _hasSpeedEffect = false;
    _speedEffectTimer?.stop();
    _targetX = DEFAULT_X;
  }

  void flipGravity() { isUpsideDown = !isUpsideDown; _gravity = -_gravity; scale = Vector2(1, isUpsideDown ? -1 : 1); }
  @override void render(Canvas canvas) { final paint = Paint()..color = (isInvincible ? Colors.orangeAccent : Colors.yellowAccent).withOpacity(opacity); canvas.drawRect(size.toRect(), paint); final borderPaint = Paint()..color = Colors.black.withOpacity(opacity)..style = PaintingStyle.stroke..strokeWidth = 4; canvas.drawRect(size.toRect(), borderPaint); final eyePaint = Paint()..color = Colors.black.withOpacity(opacity); canvas.drawRect(Rect.fromLTWH(size.x * 0.6, size.y * 0.2, size.x/4, size.y/4), eyePaint); }
}