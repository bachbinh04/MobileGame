import 'package:flutter/material.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/PVPLobbyScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongSelectionScreen.dart'; // Import Màn hình chọn nhạc

class MenuTypeGameScreen extends StatelessWidget
{
  const MenuTypeGameScreen({super.key});

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("CHỌN CHẾ ĐỘ CHƠI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildModeCard(
                  context,
                  title: "LUYỆN TẬP",
                  subtitle: "Chế độ bình thường, không áp lực.",
                  icon: Icons.person,
                  color: Colors.blueAccent,
                  // 👇 SỬA: Chuyển sang SongSelectionScreen (isBotMode = false)
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SongSelectionScreen(isBotMode: false))),
                ),

                const SizedBox(height: 20),

                _buildModeCard(
                  context,
                  title: "ĐẤU VỚI MÁY",
                  subtitle: "Thử thách kỹ năng với Super Bot.",
                  icon: Icons.smart_toy,
                  color: Colors.orangeAccent,
                  // 👇 SỬA: Chuyển sang SongSelectionScreen (isBotMode = true)
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SongSelectionScreen(isBotMode: true))),
                ),

                const SizedBox(height: 20),

                _buildModeCard(
                  context,title: "THÁCH ĐẤU (PVP)",
                  subtitle: "So tài trực tuyến cùng bạn bè.",
                  icon: Icons.sports_esports,
                  color: Colors.redAccent,
                  isLocked: false, // Mở khóa
                  onTap: () {
                    // Điều hướng tới màn hình danh sách người chơi Online
                    Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const PVPLobbyScreen())
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeCard(BuildContext context, {required String title, required String subtitle, required IconData icon, required Color color, required VoidCallback onTap, bool isLocked = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: isLocked ? Colors.white.withOpacity(0.05) : color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isLocked ? Colors.grey : color, width: 2),
          boxShadow: isLocked ? [] : [
            BoxShadow(
              color: color.withOpacity(0.2),
              blurRadius: 15,
              offset: const Offset(0, 5),
            )
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: isLocked ? Colors.grey[800] : color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: isLocked ? Colors.grey : color, size: 32),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(color: isLocked ? Colors.grey : Colors.white, fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 1), ),
                  const SizedBox(height: 5),
                  Text(subtitle, style: TextStyle(color: isLocked ? Colors.white24 : Colors.white70, fontSize: 14), ),
                ],
              ),
            ),
            if (isLocked) const Icon(Icons.lock, color: Colors.grey) else Icon(Icons.arrow_forward_ios, color: color, size: 16),
          ],
        ),
      ),
    );
  }
}