import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'GeometryGame.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongData.dart'; // 👇 Import file mới

class BotGameScreen extends StatefulWidget
{
  final SongData songData;

  const BotGameScreen({super.key, required this.songData});

  @override
  State<BotGameScreen> createState() => _BotGameScreenState();
}

class _BotGameScreenState extends State<BotGameScreen>
{
  late GeometryGame _game;

  @override
  void initState() {
    super.initState();
    _game = GeometryGame(isBotMode: true, currentSong: widget.songData);
  }

  @override
  Widget build(BuildContext context)
  {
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
                'GameOverMenu': (context, GeometryGame game) => _buildSummaryMenu(game),
                'GameResultMenu': (context, GeometryGame game) => _buildSummaryMenu(game),
                'PauseMenu': (context, GeometryGame game) => _buildPauseMenu(game),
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

            Positioned(
              bottom: 20, left: 0, right: 0,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: const [
                  Text("CHẾ ĐỘ: VS BOT", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
                  Text("TAP PHẢI: ĐỔI CHIỀU", style: TextStyle(color: Colors.white38))
                ],
              ),
            ),

            Center(child: Container(width: 1, height: double.infinity, color: Colors.white10)),
          ],
        ),
      ),
    );
  }

  void _pauseGame() { _game.pauseEngine(); _game.overlays.add('PauseMenu'); }

  Widget _buildSummaryMenu(GeometryGame game) { bool isWin = game.finalWinState; String reason = game.finalReason; return Center(child: Container(width: 350, padding: const EdgeInsets.all(24), decoration: BoxDecoration(color: Colors.black.withOpacity(0.9), borderRadius: BorderRadius.circular(24), border: Border.all(color: isWin ? Colors.greenAccent : Colors.redAccent, width: 3), boxShadow: [BoxShadow(color: (isWin ? Colors.green : Colors.red).withOpacity(0.4), blurRadius: 20, spreadRadius: 5, )]), child: Column(mainAxisSize: MainAxisSize.min, children: [Text(isWin ? "CHIẾN THẮNG!" : "THẤT BẠI", style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: isWin ? Colors.greenAccent : Colors.redAccent, letterSpacing: 2, ), ), const SizedBox(height: 10), Text(reason, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white70, fontSize: 16), ), const SizedBox(height: 30), _buildStatRow("Điểm của bạn:", "${game.score}", Colors.yellowAccent), const SizedBox(height: 10), _buildStatRow("Số Lỗi:", "${game.mistakes}", Colors.redAccent), const SizedBox(height: 30), Row(children: [Expanded(child: OutlinedButton(onPressed: () => Navigator.pop(context), style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.white54)), child: const Text("THOÁT", style: TextStyle(color: Colors.white)), ), ), const SizedBox(width: 15), Expanded(child: ElevatedButton(onPressed: () { game.overlays.remove('GameResultMenu'); game.overlays.remove('GameOverMenu'); game.resetGame(); }, style: ElevatedButton.styleFrom(backgroundColor: isWin ? Colors.green : Colors.orange), child: const Text("TÁI ĐẤU", style: TextStyle(fontWeight: FontWeight.bold)), ), ), ], )], ), ), ); }
  Widget _buildStatRow(String label, String value, Color valueColor) { return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(label, style: const TextStyle(color: Colors.white, fontSize: 18)), Text(value, style: TextStyle(color: valueColor, fontSize: 24, fontWeight: FontWeight.bold)), ], ); }
  Widget _buildPauseMenu(GeometryGame game) { return Center(child: Container(width: 300, padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.black87, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.blue)), child: Column(mainAxisSize: MainAxisSize.min, children: [const Text("TẠM DỪNG", style: TextStyle(fontSize: 30, color: Colors.blue, fontWeight: FontWeight.bold)), const SizedBox(height: 20), ElevatedButton(onPressed: () { game.overlays.remove('PauseMenu'); game.resumeEngine(); }, child: const Text("TIẾP TỤC")), TextButton(onPressed: () => Navigator.pop(context), child: const Text("THOÁT", style: TextStyle(color: Colors.white54)))], ), ), ); }
}