import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:signalr_netcore/signalr_client.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongSelectionScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/GameScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongData.dart';
import 'package:nhom1_anhbinhdaituoi/Config/config_url.dart';

class PVPLobbyScreen extends StatefulWidget {
  const PVPLobbyScreen({super.key});

  @override
  State<PVPLobbyScreen> createState() => _PVPLobbyScreenState();
}

class _PVPLobbyScreenState extends State<PVPLobbyScreen> {
  HubConnection? _hubConnection;
  List<String> onlineUserIds = [];
  bool isLoading = true;
  String? _myUserId;
  String? _lastChallengerId; // Lưu ID người mời mình (Dành cho Khách)
  String? _lastInvitedUserId; // Lưu ID người mình đã mời (Dành cho Chủ phòng)

  @override
  void initState() {
    super.initState();
    _initSignalR();
  }

  void _initSignalR() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      int? savedId = prefs.getInt('user_id');
      String? nickname = prefs.getString('user_nickname');
      _myUserId = "${savedId ?? 'guest'}|${nickname ?? 'Người chơi'}";

      String hubUrl = Config_URL.baseUrl.replaceAll('/api', '/gameHub');
      
      _hubConnection = HubConnectionBuilder()
          .withUrl("$hubUrl?userId=$_myUserId")
          .withAutomaticReconnect()
          .build();

      _hubConnection!.on("ReceiveOnlineList", (arguments) {
        if (mounted && arguments != null) {
          setState(() {
            onlineUserIds = List<String>.from(arguments[0] as List);
            onlineUserIds.remove(_myUserId);
            isLoading = false;
          });
        }
      });

      // 1. KHI NHẬN LỜI MỜI (Khách nhận)
      _hubConnection!.on("ReceivePvpInvite", (arguments) {
        if (arguments != null && mounted) {
          String challengerFullId = arguments[0].toString();
          String roomId = arguments[2].toString();
          
          _lastChallengerId = challengerFullId; // Ghi nhớ ID chủ phòng
          
          String displayName = challengerFullId.split('|').last;
          _showInviteDialog(displayName, challengerFullId, roomId);
        }
      });

      // 2. KHI TRẬN ĐẤU BẮT ĐẦU (Cả 2 cùng nhận)
      _hubConnection!.on("ReceiveStartGame", (arguments) {
        if (arguments != null && mounted) {
          String songId = arguments[0].toString();
          String roomId = arguments[1].toString();
          
          // Xác định đối thủ là ai dựa trên vai trò
          // Nếu mình là người mời -> đối thủ là người mình đã mời
          // Nếu mình được mời -> đối thủ là người đã mời mình
          String? finalOpponentId = _lastInvitedUserId ?? _lastChallengerId;

          final song = SongSelectionScreen.songs.firstWhere(
            (s) => s.id == songId,
            orElse: () => SongSelectionScreen.songs[0],
          );

          Navigator.of(context).popUntil((route) => route.isFirst || route.settings.name == '/PVPLobby');

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => GameScreen(
                songData: song,
                isPVPMode: true,
                hubConnection: _hubConnection,
                roomId: roomId,
                opponentId: finalOpponentId, // TRUYỀN ID CHÍNH XÁC
              ),
            ),
          );
        }
      });

      // 3. KHI KHÁCH CHẤP NHẬN (Chủ phòng nhận)
      _hubConnection!.on("PvpInviteAccepted", (arguments) {
        if (arguments != null && mounted) {
          String roomId = arguments[0].toString();
          String accepterUserId = arguments[1].toString(); 
          
          _lastInvitedUserId = accepterUserId; // Ghi nhớ ID khách

          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => SongSelectionScreen(
                isBotMode: false,
                isPVPMode: true,
                opponentId: accepterUserId,
                hubConnection: _hubConnection!,
                roomId: roomId,
              ),
            ),
          );
        }
      });

      await _hubConnection!.start();
      _hubConnection!.invoke("GetOnlineList");
      
    } catch (e) {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _showInviteDialog(String challengerName, String challengerFullId, String roomId) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("LỜI MỜI THÁCH ĐẤU", style: TextStyle(color: Colors.orangeAccent)),
        content: Text("Người chơi $challengerName muốn thách đấu với bạn!", style: const TextStyle(color: Colors.white)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("TỪ CHỐI", style: TextStyle(color: Colors.red))),
          ElevatedButton(
            onPressed: () => _acceptInvite(challengerFullId, roomId),
            child: const Text("CHẤP NHẬN"),
          ),
        ],
      ),
    );
  }

  void _acceptInvite(String challengerId, String roomId) async {
    Navigator.pop(context);
    try {
      await _hubConnection?.invoke("AcceptPvpInvite", args: <Object>[challengerId, roomId]);
      
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => AlertDialog(
          backgroundColor: Colors.grey[900],
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: const [
              CircularProgressIndicator(),
              SizedBox(height: 20),
              Text("Đang chờ đối thủ chọn bài hát...", textAlign: TextAlign.center, style: TextStyle(color: Colors.white)),
            ],
          ),
        ),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Lỗi kết nối: $e")));
    }
  }
  
  void _sendInvite(String targetUserId) {
    _lastInvitedUserId = targetUserId; // Nhớ người mình mời
    _hubConnection?.invoke("SendPvpInvite", args: <Object>[targetUserId, "any_song_id"]);
    
    String displayName = targetUserId.split('|').last;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Đã gửi lời mời tới $displayName")));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(title: const Text("SẢNH CHỜ PVP"), backgroundColor: Colors.transparent, elevation: 0),
      body: isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.orange))
          : onlineUserIds.isEmpty
          ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.person_off, size: 64, color: Colors.white24), const SizedBox(height: 16), const Text("Chưa có ai online...", style: TextStyle(color: Colors.white54)), const SizedBox(height: 24), ElevatedButton(onPressed: () => _initSignalR(), child: const Text("Làm mới sảnh"))]))
          : ListView.builder(
        itemCount: onlineUserIds.length,
        itemBuilder: (context, index) {
          String fullId = onlineUserIds[index];
          String displayName = fullId.contains('|') ? fullId.split('|').last : fullId;

          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(color: Colors.white10, borderRadius: BorderRadius.circular(12)),
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.person, color: Colors.white)),
              title: Text(displayName, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: const Text("Trạng thái: Đang rảnh", style: TextStyle(color: Colors.greenAccent, fontSize: 12)),
              trailing: ElevatedButton(
                style: ElevatedButton.styleFrom(backgroundColor: Colors.orangeAccent),
                onPressed: () => _sendInvite(fullId), 
                child: const Text("Thách Đấu", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold))
              ),
            ),
          );
        },
      ),
    );
  }
}