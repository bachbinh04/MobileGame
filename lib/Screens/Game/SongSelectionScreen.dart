import 'package:flutter/material.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/GameScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/BotGameScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongData.dart';

class SongSelectionScreen extends StatelessWidget
{
  final bool isBotMode;
  final bool isPVPMode;
  final String? opponentId;
  final dynamic hubConnection;
  final String? roomId;

  const SongSelectionScreen({
    super.key,
    required this.isBotMode,
    this.isPVPMode = false, // Mặc định là false để không ảnh hưởng code cũ
    this.opponentId,
    this.hubConnection,
    this.roomId,
  });

  // --- DANH SÁCH NHẠC TỪ ASSETS CỦA BẠN ---
  static List<SongData> songs = [
    SongData(
        id: '1',
        name: 'Wake Up',
        filePath: 'Wake.mp3',
        color: Colors.blueAccent
    ),
    SongData(
        id: '2',
        name: 'Whistle',
        filePath: 'Whistle.mp3',
        color: Colors.lightBlue
    ),
    SongData(
        id: '3',
        name: 'Seven You',
        filePath: 'Seven You.mp3',
        color: Colors.green
    ),
    SongData(
        id: '4',
        name: 'Hãy làm ánh sáng của chính mình, không cần phải quá sáng',
        filePath: 'Hãy làm ánh sáng của chính mình, không cần phải quá sáng.mp3',
        color: Colors.teal
    ),
    SongData(
        id: '5',
        name: 'Vô Tình',
        filePath: 'Vô Tình.mp3',
        color: Colors.orangeAccent
    ),
    SongData(
        id: '6',
        name: 'Mất Kết Nối',
        filePath: 'Mất Kết Nối.mp3',
        color: Colors.deepOrange
    ),
    SongData(
        id: '7',
        name: 'Bất Vấn Biệt Ly',
        filePath: 'Bất Vấn Biệt Ly.mp3',
        color: Colors.redAccent
    ),
    SongData(
        id: '8',
        name: 'Freedom',
        filePath: 'Freedom.mp3',
        color: Colors.lightBlueAccent
    ),
  ];

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("CHỌN BÀI HÁT", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(20),
        itemCount: songs.length,
        itemBuilder: (context, index) {
          final song = songs[index];
          return _buildSongCard(context, song);
        },
      ),
    );
  }

  Widget _buildSongCard(BuildContext context, SongData song)
  {
    return GestureDetector(
      onTap: () {
        if (isPVPMode) {
          // Gửi hiệu lệnh cho Server để cả 2 cùng bắt đầu vào trận
          if (hubConnection != null && roomId != null) {
            hubConnection.invoke("SelectSongAndStart", args: <Object>[roomId!, song.id]);

            // Hiện overlay chờ Server phản hồi cho cả 2 máy (Để đảm bảo vào trận cùng lúc)
            showDialog(
              context: context,
              barrierDismissible: false,
              builder: (context) => const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.orange),
                    SizedBox(height: 20),
                    Text("Đang đồng bộ bản đồ...", style: TextStyle(color: Colors.white, decoration: TextDecoration.none, fontSize: 16)),
                  ],
                ),
              ),
            );
          }
          // LƯU Ý: Đã xóa Navigator.push tại đây. 
          // Việc chuyển màn hình sẽ do PVPLobbyScreen đảm nhận khi nhận tín hiệu ReceiveStartGame.
        } else if (isBotMode) {
          Navigator.push(context, MaterialPageRoute(builder: (_) => BotGameScreen(songData: song)));
        } else {
          Navigator.push(context, MaterialPageRoute(builder: (_) => GameScreen(songData: song)));
        }
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 15),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: [song.color.withValues(alpha: 0.4), Colors.black26]),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: song.color.withValues(alpha: 0.6), width: 1),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(color: song.color, shape: BoxShape.circle),
              child: const Icon(Icons.music_note, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(song.name, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 5),
                  const Text("Chạm để chơi", style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
            ),
            Icon(Icons.play_circle_fill, color: song.color, size: 30),
          ],
        ),
      ),
    );
  }
}
