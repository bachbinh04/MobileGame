import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:nhom1_anhbinhdaituoi/Screens/Game/CubePlayer.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/Spike.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SpecialItem.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/BlackCube.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/GhostPlayer.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/FinishLine.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongData.dart';

import '../../Service/ApiService.dart';
import '../../Service/SignalRService.dart';

class GeometryGame extends FlameGame with TapCallbacks, HasCollisionDetection
{
  late CubePlayer _player;
  GhostPlayer? _ghostPlayer;
  FinishLine? _finishLineComponent;

  late Timer _spawnTimer;
  late Random _random;
  static const double BAR_HEIGHT = 30.0;

  final bool isBotMode;
  bool isPvPMode = false;
  bool isLevelMode = false;
  final SongData currentSong;
  dynamic opponentId; // Changed to dynamic to handle both String and Int
  dynamic hubConnection;
  int opponentScore = 0;
  int opponentMistakes = 0;
  String? currentRoomId;

  bool _isCountdownActive = false;

  GeometryGame({
    this.isBotMode = false,
    this.isPvPMode = false,
    required this.currentSong,
    this.opponentId,
    this.hubConnection,
    String? roomId,
  }) : currentRoomId = roomId;

  double _syncTimer = 0.0;

  double _botYSpeed = 0;
  double _botY = 0;
  double _botAngle = 0;
  bool _botIsOnGround = true;
  double _botGravity = 1400.0;
  bool _botIsUpsideDown = false;
  bool _botIsDead = false;

  int _botMistakes = 0;
  int _botScore = 0;
  bool _botIsInvincible = false;
  double _botInvincibleTimer = 0.0;
  double _botSizeMultiplier = 1.0;

  double _botScreenX = CubePlayer.DEFAULT_X;
  double _botTargetX = CubePlayer.DEFAULT_X;
  Timer? _botSpeedEffectTimer;
  bool _botHasSpeedEffect = false;

  bool _musicEnded = false;
  bool _playerFinished = false;
  bool _botFinished = false;
  bool _botFinishedFirst = false;

  AudioPlayer? _bgmPlayer;
  bool _isGameFinished = false;
  int score = 0;
  int mistakes = 0;

  late TextComponent _scoreText;
  late TextComponent _mistakeText;
  late TextComponent _modeText;
  TextComponent? _botInfoText;

  bool finalWinState = false;
  String finalReason = "";

  SpriteComponent? _bgSprite;

  @override
  Future<void> onLoad() async
  {
    super.onLoad();

    final prefs = await SharedPreferences.getInstance();
    String? bgImage = prefs.getString('game_bg_image');
    if (bgImage != null && bgImage.isNotEmpty) {
      try {
        final sprite = await loadSprite(bgImage);
        _bgSprite = SpriteComponent(
          sprite: sprite,
          size: size,
          priority: -10,
        );
        add(_bgSprite!);
      } catch (e) {
        debugPrint("Error loading background image: $e");
      }
    }

    if (isPvPMode && currentRoomId != null) {
      _random = Random(currentRoomId.hashCode);
    } else {
      _random = Random();
    }

    add(RectangleComponent(position: Vector2(0, size.y - BAR_HEIGHT), size: Vector2(size.x, BAR_HEIGHT), paint: Paint()..color = const Color(0xFF607D8B)));
    add(RectangleComponent(position: Vector2(0, 0), size: Vector2(size.x, BAR_HEIGHT), paint: Paint()..color = const Color(0xFF607D8B)));
    add(RectangleComponent(position: Vector2(0, BAR_HEIGHT - 2), size: Vector2(size.x, 2), paint: Paint()..color = Colors.white54));
    add(RectangleComponent(position: Vector2(0, size.y - BAR_HEIGHT), size: Vector2(size.x, 2), paint: Paint()..color = Colors.white54));

    _player = CubePlayer();
    add(_player);

    if (isBotMode || isPvPMode)
    {
      _ghostPlayer = GhostPlayer();
      add(_ghostPlayer!);

      if (isBotMode) {
        _botY = size.y - BAR_HEIGHT - 20;
        _botYSpeed = 0;
        _botIsOnGround = true;
        _botScreenX = CubePlayer.DEFAULT_X;
        _botInfoText = TextComponent(text: 'BOT: 0 pts | 0/10', position: Vector2(size.x / 2, 35), anchor: Anchor.topCenter, textRenderer: TextPaint(style: const TextStyle(color: Colors.orange, fontSize: 14)));
        add(_botInfoText!);
      }
      
      if (isPvPMode) {
        _botInfoText = TextComponent(
          text: 'ĐỐI THỦ: 0 PTS | 0/10', 
          position: Vector2(size.x / 2, 35), 
          anchor: Anchor.topCenter, 
          textRenderer: TextPaint(style: const TextStyle(color: Colors.orange, fontSize: 14))
        );
        add(_botInfoText!);
        _setupSignalRListener();
      }
    }

    _scoreText = TextComponent(text: 'SCORE: 0', position: Vector2(100, 5), textRenderer: TextPaint(style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)));
    add(_scoreText);
    _mistakeText = TextComponent(text: 'LỖI: 0', position: Vector2(size.x - 120, 5), textRenderer: TextPaint(style: const TextStyle(color: Colors.redAccent, fontSize: 20, fontWeight: FontWeight.bold)));
    add(_mistakeText);

    _modeText = TextComponent(text: currentSong.name, position: Vector2(size.x / 2, 5), anchor: Anchor.topCenter, textRenderer: TextPaint(style: const TextStyle(color: Colors.cyanAccent, fontSize: 16)));
    add(_modeText);

    int songSeed = isPvPMode && currentRoomId != null ? currentRoomId.hashCode : currentSong.name.hashCode;
    Random rng = Random(songSeed);
    double autoBpm = 100.0 + rng.nextInt(80).toDouble();

    double beatDuration = 60.0 / autoBpm;
    double spawnInterval = beatDuration * 2.5;

    _spawnTimer = Timer(spawnInterval, repeat: true, onTick: _spawnObject);

    if (isPvPMode) {
      _isCountdownActive = true;
    } else {
      _spawnTimer.start();
      _startMusic();
    }
  }

  void startActualGame() {
    _isCountdownActive = false;
    _spawnTimer.start();
    _startMusic();
  }

  void checkFinishLineCollision() { if (_finishLineComponent == null) return; if (isBotMode && !_botFinished && !_botIsDead) { if (_ghostPlayer!.position.x >= _finishLineComponent!.x) { _botFinished = true; if (!_playerFinished) _botFinishedFirst = true; print("🤖 Bot đã về đích!"); } } }

  void onPlayerReachFinishLine() {
    if (_playerFinished) return;
    _playerFinished = true;
    finishGameByRules();
  }

  void addScore(int points) {
    score += points;
    _scoreText.text = 'SCORE: $score';
    _syncPvPData();
  }

  void addMistake() {
    mistakes += 1;
    _mistakeText.text = 'LỖI: $mistakes';
    _syncPvPData();
    if (mistakes >= 10) gameOver(reason: "Quá nhiều lỗi");
  }

  void _syncPvPData() {
    if (isPvPMode && hubConnection != null && opponentId != null) {
      final targetId = opponentId.toString();
      hubConnection.invoke("UpdateLiveScore", args: [targetId, score, mistakes]);
    }
  }

  void finishGameByRules()
  {
    _isGameFinished = true;
    _bgmPlayer?.stop();
    pauseEngine();

    double mistakeRatio = mistakes / 10.0;
    if (mistakeRatio > 1.0) mistakeRatio = 1.0;

    int bonusPoints = ((score / 2) * (1.0 - mistakeRatio)).toInt();
    score += bonusPoints;

    _scoreText.text = 'FINAL: $score (Bonus: +$bonusPoints)';

    if (!isBotMode && !isPvPMode) {
      finalWinState = true;
      finalReason = "Hoàn thành!\n(Thưởng hoàn thành: +$bonusPoints)";
    } else if (isPvPMode) {
      if (score > opponentScore) {
        finalWinState = true;
        finalReason = "CHIẾN THẮNG!\nBạn: $score - Đối thủ: $opponentScore";
      } else if (score < opponentScore) {
        finalWinState = false;
        finalReason = "THẤT BẠI!\nBạn: $score - Đối thủ: $opponentScore";
      } else {
        finalWinState = true;
        finalReason = "HÒA NHAU!\nCả hai cùng đạt $score điểm";
      }
    } else {
      if (_botIsDead) {
        finalWinState = true;
        finalReason = "Bot đã bị loại (Hết mạng)!";
      }
      else if (score > _botScore) {
        finalWinState = true;
        finalReason = "Điểm cao hơn Bot ($score vs $_botScore)\n(Đã cộng +$bonusPoints thưởng)";
      }
      else if (_botScore > score) {
        finalWinState = false;
        finalReason = "Thua điểm số ($score vs $_botScore)";
      }
      else {
        if (mistakes < _botMistakes) {
          finalWinState = true;
          finalReason = "Ít lỗi hơn Bot ($mistakes vs $_botMistakes)";
        }
        else if (_botMistakes < mistakes) {
          finalWinState = false;
          finalReason = "Nhiều lỗi hơn Bot ($mistakes vs $_botMistakes)";
        }
        else {
          if (_botFinishedFirst) {
            finalWinState = false;
            finalReason = "Bot về đích trước!";
          } else {
            finalWinState = true;
            finalReason = "Bạn về đích trước!";
          }
        }
      }
    }

    overlays.add('GameResultMenu');
    _saveScoreToServer();
  }

  void _updateBotLogic(double dt) {
    if (_ghostPlayer == null || _botFinished) return;
    if (_botIsDead) { _ghostPlayer!.position.x -= 300 * dt; _ghostPlayer!.opacity = max(0, _ghostPlayer!.opacity - dt); return; }
    if (_botIsInvincible) { _botInvincibleTimer -= dt; if (_botInvincibleTimer <= 0) { _botIsInvincible = false; _ghostPlayer!.opacity = 1.0; } else { _ghostPlayer!.opacity = (sin(_botInvincibleTimer * 20) > 0) ? 0.5 : 1.0; } }
    if (_botHasSpeedEffect) { _botSpeedEffectTimer?.update(dt); if (_botSpeedEffectTimer?.finished == true) { _botHasSpeedEffect = false; _botTargetX = CubePlayer.DEFAULT_X; } }
    if ((_botScreenX - _botTargetX).abs() > 2.0) { double moveSpeed = 100.0; if (_botScreenX < _botTargetX) { _botScreenX += moveSpeed * dt; if (_botScreenX > _botTargetX) _botScreenX = _botTargetX; } else { _botScreenX -= moveSpeed * dt; if (_botScreenX < _botTargetX) _botScreenX = _botTargetX; } } else { _botScreenX = _botTargetX; }

    const double JUMP_FORCE = 550.0; double baseSize = 40.0 * _botSizeMultiplier; double defaultGroundY = size.y - BAR_HEIGHT - (baseSize/2); double defaultCeilingY = BAR_HEIGHT + (baseSize/2); double centerX = _botScreenX;
    if (_botY == 0) _botY = defaultGroundY;
    bool dangerAhead = false; Rect botRect = Rect.fromCenter(center: Offset(centerX, _botY), width: baseSize - 10, height: baseSize - 10);
    for (final component in children) { if (component is PositionComponent) { if (component is! Spike && component is! BlackCube && component is! SpecialItem) continue; PositionComponent obstacle = component; double distance = obstacle.x - centerX;
    if (botRect.overlaps(obstacle.toRect().inflate(-5))) { if (component is Spike) _handleBotHitSpike(); else if (component is SpecialItem) _handleBotEatItem(component); else if (component is BlackCube) { if (_botYSpeed > 0 && _botY < obstacle.y) { if (!_botIsUpsideDown) defaultGroundY = obstacle.y - (baseSize/2); } else if (_botYSpeed < 0 && _botY > obstacle.y + obstacle.height) { if (_botIsUpsideDown) defaultCeilingY = obstacle.y + obstacle.height + (baseSize/2); } if (distance < 20 && distance > -20 && (_botY > obstacle.y && _botY < obstacle.y + obstacle.height)) { _handleBotHitSpike(); } } }
    if (distance > 0 && distance < 160) { if (component is SpecialItem) continue; bool isObstacleOnBottom = obstacle.y > size.y / 2; bool isBotOnBottom = !_botIsUpsideDown; if (isObstacleOnBottom == isBotOnBottom) dangerAhead = true; } } }
    if (dangerAhead && _botIsOnGround) { if (_random.nextDouble() < 0.2) _flipBot(); else _jumpBot(JUMP_FORCE); }
    _botYSpeed += _botGravity * dt; _botY += _botYSpeed * dt;
    double targetY = !_botIsUpsideDown ? defaultGroundY : defaultCeilingY;
    if (!_botIsUpsideDown) { if (_botY >= targetY) { _botY = targetY; _botYSpeed = 0; _botIsOnGround = true; _smoothRotateBot(0, dt); } else { _botIsOnGround = false; _botAngle += 5 * dt; } } else { if (_botY <= targetY) { _botY = targetY; _botYSpeed = 0; _botIsOnGround = true; _smoothRotateBot(0, dt); } else { _botIsOnGround = false; _botAngle -= 5 * dt; } }
    _ghostPlayer!.updatePosition(_botScreenX, _botY, _botAngle); double dir = _botIsUpsideDown ? -1.0 : 1.0; _ghostPlayer!.scale = Vector2(_botSizeMultiplier, _botSizeMultiplier * dir); checkFinishLineCollision();
  }

  void _handleBotEatItem(SpecialItem item) {
    switch (item.type) {
      case ItemType.speedUp: _applyBotSpeedEffect(250.0); _botScore += 15; break;
      case ItemType.slowDown: _applyBotSpeedEffect(20.0); _botScore += 5; break;
      case ItemType.coin: _botScore += 10; break;
      case ItemType.autoJump: _jumpBot(550); _botScore += 5; break;
      case ItemType.autoFlip: _flipBot(); _botScore += 5; break;
      case ItemType.grow: _botSizeMultiplier = 1.5; _botScore += 20; break;
      case ItemType.shrink: _botSizeMultiplier = 0.7; _botScore += 10; break;
    }
    _updateBotUI();
    item.removeFromParent();
  }

  void _applyBotSpeedEffect(double targetX) { _botTargetX = targetX; _botHasSpeedEffect = true; _botSpeedEffectTimer = Timer(30.0); _botSpeedEffectTimer!.start(); }
  void _handleBotHitSpike() { if (_botIsInvincible || _botIsDead) return; _botMistakes++; _updateBotUI(); if (_botMistakes >= 10) _killBot(); else { _botIsInvincible = true; _botInvincibleTimer = 2.0; } }
  void _updateBotUI() { _botInfoText?.text = "BOT: $_botScore pts | $_botMistakes/10"; }
  void _killBot() { _botIsDead = true; _ghostPlayer?.setColor(Colors.grey); _botInfoText?.text = "BOT DEAD"; }
  void _flipBot() { _botIsUpsideDown = !_botIsUpsideDown; _botGravity = -_botGravity; _botIsOnGround = false; }
  void _jumpBot(double force) { _botYSpeed = _botIsUpsideDown ? force : -force; _botIsOnGround = false; }
  void _smoothRotateBot(double targetAngle, double dt) { double angleDiff = _botAngle % (2 * pi); if (angleDiff.abs() > 0.1) _botAngle += (2 * pi - angleDiff) * 10 * dt; else _botAngle = 0; }

  void _setupSignalRListener() {
    if (hubConnection == null) return;

    hubConnection.on("OpponentSyncPosition", (arguments) {
      if (arguments != null && _ghostPlayer != null) {
        double oppY = (arguments[1] as num).toDouble();
        double oppAngle = (arguments[2] as num).toDouble();
        _ghostPlayer!.updatePosition(CubePlayer.DEFAULT_X, oppY, oppAngle);
      }
    });

    hubConnection.on("OpponentUpdateScore", (arguments) {
      if (arguments != null) {
        opponentScore = (arguments[1] as num).toInt();
        opponentMistakes = (arguments[2] as num).toInt();
        if (_botInfoText != null) {
          _botInfoText!.text = "ĐỐI THỦ: $opponentScore PTS | $opponentMistakes/10";
        }
      }
    });
  }

  // 👇 ĐÃ SỬA: Dừng nhạc cũ trước khi tạo mới
  Future<void> _startMusic() async
  {
    if (_bgmPlayer != null) {
      await _bgmPlayer!.stop();
      _bgmPlayer!.dispose();
      _bgmPlayer = null;
    }

    _bgmPlayer = await FlameAudio.playLongAudio(currentSong.filePath);
    _bgmPlayer?.onPlayerComplete.listen((event) {
      _spawnFinishLine();
    });
  }

  // 👇 THÊM: Hàm này để GameScreen gọi khi dispose
  void stopMusic() {
    _bgmPlayer?.stop();
    _bgmPlayer?.dispose();
    _bgmPlayer = null;
  }

  void _spawnFinishLine()
  {
    if (_musicEnded) return;
    _musicEnded = true;
    _finishLineComponent = FinishLine(position: Vector2(size.x + 100, 0), height: size.y);
    add(_finishLineComponent!);
  }

  void _spawnObject()
  {
    if (_isGameFinished || _musicEnded || _isCountdownActive) return;
    if (isLevelMode) return;

    double xPos = size.x + 50;
    double chance = _random.nextDouble();

    if (chance < 0.5) {
      bool isTop = _random.nextBool();
      double yPos = isTop ? BAR_HEIGHT : size.y - BAR_HEIGHT;
      Spike spike = Spike(position: Vector2(xPos, yPos));
      spike.angle = isTop ? pi : 0;
      add(spike);
    } else if (chance < 0.75) {
      double blockSize = 50.0;
      add(BlackCube(position: Vector2(xPos, size.y - BAR_HEIGHT - blockSize), size: Vector2(blockSize, blockSize)));
    } else {
      int posIndex = _random.nextInt(3);
      double yPos = (posIndex == 0) ? size.y - BAR_HEIGHT - 20 : (posIndex == 1) ? BAR_HEIGHT + 20 : size.y / 2;
      ItemType type = ItemType.values[_random.nextInt(ItemType.values.length)];
      add(SpecialItem(position: Vector2(xPos, yPos), type: type));
    }
  }

  @override
  void update(double dt)
  {
    super.update(dt);
    if (!_musicEnded && !_isCountdownActive) {
      _spawnTimer.update(dt);
    }

    if (isBotMode && !_isCountdownActive) _updateBotLogic(dt);

    if (isPvPMode && !_isGameFinished && currentRoomId != null && !_isCountdownActive) {
      _syncTimer += dt;
      if (_syncTimer > 0.05) {
        hubConnection?.invoke("SyncPosition", args: [currentRoomId!, _player.y, _player.angle]);
        _syncTimer = 0;
      }
    }
  }

  @override void pauseEngine() { super.pauseEngine(); _bgmPlayer?.pause(); }
  @override void resumeEngine() { super.resumeEngine(); _bgmPlayer?.resume(); }
  void gameOver({String reason = ""}) { if (paused || _isGameFinished) return; _isGameFinished = true; _bgmPlayer?.pause(); pauseEngine(); finalWinState = false; finalReason = reason.isNotEmpty ? reason : "Bạn đã bị loại!"; overlays.add('GameOverMenu'); _saveScoreToServer(); }

  // 👇 ĐÃ SỬA: Hàm resetGame hoàn chỉnh
  void resetGame() {
    // 1. Dọn dẹp
    children.whereType<Spike>().forEach((e) => e.removeFromParent());
    children.whereType<SpecialItem>().forEach((e) => e.removeFromParent());
    children.whereType<BlackCube>().forEach((e) => e.removeFromParent());
    if (_finishLineComponent != null) _finishLineComponent!.removeFromParent();
    _finishLineComponent = null;

    score = 0; mistakes = 0; _isGameFinished = false; _musicEnded = false; _playerFinished = false; _botFinished = false; _botFinishedFirst = false;
    _scoreText.text = 'SCORE: 0'; _mistakeText.text = 'LỖI: 0';
    _player.removeFromParent();
    _player = CubePlayer();
    add(_player);

    // 2. Reset Bot (Sửa lỗi Bot bay)
    if (isBotMode) {
      if (_ghostPlayer != null) _ghostPlayer!.removeFromParent();
      _ghostPlayer = GhostPlayer();
      add(_ghostPlayer!);

      _botIsDead = false; _botMistakes = 0; _botScore = 0; _botSizeMultiplier = 1.0; _botIsInvincible = false; _updateBotUI();
      _ghostPlayer?.opacity = 1.0; _ghostPlayer?.setColor(Colors.redAccent.withOpacity(0.5)); _ghostPlayer?.scale = Vector2(1, 1);

      _botY = size.y - BAR_HEIGHT - 20;
      _botYSpeed = 0;
      _botIsOnGround = true;
      _botIsUpsideDown = false;
      _botGravity = 1400.0; // 👇 QUAN TRỌNG: Reset trọng lực dương

      _botScreenX = CubePlayer.DEFAULT_X;
      _botTargetX = CubePlayer.DEFAULT_X;
      _botHasSpeedEffect = false;
      _botSpeedEffectTimer = null;

      _ghostPlayer?.updatePosition(_botScreenX, _botY, 0);
    }

    if (isPvPMode && currentRoomId != null) {
      _random = Random(currentRoomId.hashCode);
    } else {
      _random = Random();
    }

    int songHash = currentSong.name.hashCode;
    Random rng = Random(songHash);
    double autoBpm = 100.0 + rng.nextInt(80).toDouble();
    double beatDuration = 60.0 / autoBpm;
    _spawnTimer.stop();
    _spawnTimer.limit = beatDuration * 2.5;
    _spawnTimer.reset();

    // 3. Reset Nhạc (Sửa lỗi nhạc chạy loạn)
    _bgmPlayer?.stop();

    if (isPvPMode) {
      _isCountdownActive = true;
      overlays.add('Countdown');
    } else {
      _startMusic();
      resumeEngine();
      _spawnTimer.start();
    }
  }

  Future<void> _saveScoreToServer() async {
    final prefs = await SharedPreferences.getInstance();
    final email = prefs.getString('user_email');
    final userId = prefs.getInt('user_id') ?? 0; // Lấy ID user

    if (email != null && userId > 0) {
      // 1. Sync data tổng (Backup)
      await ApiService.syncData(email: email, jsonData: "{}", score: score);

      // 2. QUAN TRỌNG: Gửi điểm bài hát cụ thể để hiện lên BXH và Admin Dashboard
      // Nếu là bot mode hoặc pvp thì có thể ko tính điểm bài hát, tùy bạn. Ở đây tôi cứ lưu hết.
      if (!isBotMode && !isPvPMode) {
        await ApiService.submitSongScore(userId, currentSong.id, score);
      }
    }
  }

  @override void onTapDown(TapDownEvent event) { 
    if (_isGameFinished) return; 
    
    // Safety check: if music is playing but countdown is still active, force start.
    if (_isCountdownActive && _bgmPlayer != null) {
      _isCountdownActive = false;
    }

    if (_isCountdownActive) return; 

    super.onTapDown(event); 
    if (event.localPosition.x < size.x / 2) _player.jump(); 
    else _player.flipGravity(); 
  }
}
