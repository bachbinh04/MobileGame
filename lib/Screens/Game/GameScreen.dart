import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'GeometryGame.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongData.dart';

class GameScreen extends StatefulWidget {
  final SongData songData;
  final bool isPVPMode;
  final String? opponentId;
  final dynamic hubConnection;
  final String? roomId;

  const GameScreen({
    super.key,
    required this.songData,
    this.isPVPMode = false,
    this.opponentId,
    this.hubConnection,
    this.roomId,
  });

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late GeometryGame _game;

  @override
  void initState() {
    super.initState();
    _game = GeometryGame(
      isBotMode: false,
      isPvPMode: widget.isPVPMode,
      currentSong: widget.songData,
      opponentId: widget.opponentId,
      hubConnection: widget.hubConnection,
      roomId: widget.roomId,
    );

    if (widget.isPVPMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _game.overlays.add('Countdown');
      });
      if (widget.hubConnection != null) {
        _setupPVPListeners();
      }
    }
  }

  void _setupPVPListeners() {
    // Đăng ký lắng nghe điểm số đối thủ
    widget.hubConnection.on("OpponentUpdateScore", _onOpponentUpdateScore);
  }

  void _onOpponentUpdateScore(List<dynamic>? arguments) {
    if (arguments != null && mounted) {
      _game.opponentScore = arguments[1] as int;
      _game.opponentMistakes = arguments[2] as int;
      setState(() {});
    }
  }

  @override
  void dispose() {
    // QUAN TRỌNG: Ngắt lắng nghe khi thoát game để tránh lỗi trùng lặp
    if (widget.isPVPMode && widget.hubConnection != null) {
      widget.hubConnection.off("OpponentUpdateScore");
    }
    _game.stopMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        _pauseGame();
      },
      child: Scaffold(
        body: Stack(
          children: [
            GameWidget(
              game: _game,
              overlayBuilderMap: {
                'GameOverMenu': (context, GeometryGame game) => _buildSummaryMenu(game, isWin: false),
                'GameResultMenu': (context, GeometryGame game) => _buildSummaryMenu(game, isWin: true),
                'PauseMenu': (context, GeometryGame game) => _buildPauseMenu(game),
                'Countdown': (context, GeometryGame game) => _CountdownOverlay(game: game),
              },
            ),
            
            Positioned(
              top: 0, left: 0,
              child: SafeArea(
                child: IconButton(
                  icon: const Icon(Icons.pause_circle_filled, color: Colors.white, size: 40),
                  onPressed: _pauseGame,
                ),
              ),
            ),

            if (widget.isPVPMode)
              Positioned(
                top: 50, left: 0, right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                    decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(10)),
                    child: Text(
                      "ĐỐI THỦ: ${_game.opponentScore} PTS",
                      style: const TextStyle(color: Colors.orangeAccent, fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _pauseGame() {
    _game.pauseEngine();
    _game.overlays.add('PauseMenu');
  }

  Widget _buildSummaryMenu(GeometryGame game, {required bool isWin}) {
    return Center(
        child: Container(
            width: 350,
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.9),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: isWin ? Colors.greenAccent : Colors.redAccent, width: 3),
                boxShadow: [BoxShadow(color: (isWin ? Colors.green : Colors.red).withValues(alpha: 0.4), blurRadius: 20, spreadRadius: 5)]
            ),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(isWin ? "HOÀN THÀNH!" : "THẤT BẠI", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: isWin ? Colors.greenAccent : Colors.redAccent, letterSpacing: 2)),
                  const SizedBox(height: 10),
                  Text(game.finalReason, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70)),
                  const SizedBox(height: 30),
                  _buildStatRow("Điểm Số:", "${game.score}", Colors.yellowAccent),
                  const SizedBox(height: 10),
                  _buildStatRow("Số Lỗi:", "${game.mistakes}", Colors.redAccent),
                  const SizedBox(height: 30),
                  Row(children: [
                    Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white54)), child: const Text("THOÁT", style: TextStyle(color: Colors.white)))),
                    const SizedBox(width: 15),
                    Expanded(child: ElevatedButton(onPressed: () { game.overlays.remove(isWin ? 'GameResultMenu' : 'GameOverMenu'); game.resetGame(); }, style: ElevatedButton.styleFrom(backgroundColor: isWin ? Colors.green : Colors.orange), child: const Text("CHƠI LẠI", style: TextStyle(fontWeight: FontWeight.bold)))),
                  ])
                ]
            )
        )
    );
  }

  Widget _buildStatRow(String label, String value, Color valueColor) {
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: const TextStyle(color: Colors.white, fontSize: 18)), Text(value, style: TextStyle(color: valueColor, fontSize: 24, fontWeight: FontWeight.bold))]);
  }

  Widget _buildPauseMenu(GeometryGame game) {
    return Center(child: Container(width: 300, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.blue)), child: Column(mainAxisSize: MainAxisSize.min, children: [const Text("TẠM DỪNG", style: TextStyle(fontSize: 30, color: Colors.blue, fontWeight: FontWeight.bold)), const SizedBox(height: 20), ElevatedButton(onPressed: (){ game.overlays.remove('PauseMenu'); game.resumeEngine(); }, child: const Text("TIẾP TỤC")), TextButton(onPressed: () => Navigator.pop(context), child: const Text("THOÁT", style: TextStyle(color: Colors.white54)))], ), ), );
  }
}

class _CountdownOverlay extends StatefulWidget {
  final GeometryGame game;
  const _CountdownOverlay({required this.game});

  @override
  State<_CountdownOverlay> createState() => _CountdownOverlayState();
}

class _CountdownOverlayState extends State<_CountdownOverlay> {
  int _count = 3;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_count > 1) {
        setState(() => _count--);
      } else {
        _timer?.cancel();
        widget.game.overlays.remove('Countdown');
        widget.game.startActualGame();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        "$_count",
        style: const TextStyle(fontSize: 100, fontWeight: FontWeight.bold, color: Colors.white, shadows: [Shadow(blurRadius: 20, color: Colors.blueAccent)]),
      ),
    );
  }
}
