import 'package:flutter/material.dart';
import '../../Service/ApiService.dart';
import 'SongSelectionScreen.dart'; // Import để lấy danh sách bài hát (map ID -> Name)
import 'SongData.dart';

class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  Future<List<dynamic>>? _leaderboardFuture;

  @override
  void initState() {
    super.initState();
    _leaderboardFuture = ApiService.getLeaderboard();
  }

  // Hàm Helper: Đổi ID bài hát thành Tên bài hát
  String _getSongName(String? songId) {
    if (songId == null || songId == "0" || songId.isEmpty) return "Chưa có";
    final song = SongSelectionScreen.songs.firstWhere(
            (s) => s.id == songId,
        orElse: () => SongData(id: "0", name: "Unknown", filePath: "", color: Colors.grey)
    );
    return song.name;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("BẢNG XẾP HẠNG", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        centerTitle: true,
      ),
      body: FutureBuilder<List<dynamic>>(
        future: _leaderboardFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: Colors.orange));
          }
          if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Chưa có dữ liệu!", style: TextStyle(color: Colors.white54)));
          }

          final users = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final isTop3 = index < 3;
              Color bgColor = isTop3 ? Colors.amber.withOpacity(0.2) : Colors.white.withOpacity(0.05);
              Color rankColor = isTop3 ? Colors.amber : Colors.grey;

              // 👇 Lấy tên bài hát từ ID trả về
              String songName = _getSongName(user['topSongId']);

              return Container(
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(color: Colors.white10),
                ),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: rankColor,
                    child: Text(
                      "#${index + 1}",
                      style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    user['fullName'] ?? 'Ẩn danh',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  subtitle: Row(
                    children: [
                      const Icon(Icons.music_note, size: 14, color: Colors.white54),
                      const SizedBox(width: 4),
                      Text(
                        songName, // Hiển thị tên bài hát
                        style: const TextStyle(color: Colors.cyanAccent, fontSize: 12),
                      ),
                    ],
                  ),
                  trailing: Text(
                    "${user['highScore']}",
                    style: const TextStyle(color: Colors.greenAccent, fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}