import 'package:flutter/material.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongSelectionScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SongData.dart';
import '../../Service/ApiClient.dart';
import '../../Service/ApiService.dart'; // Import ApiService
import 'AdminSongLeaderboardScreen.dart';
import 'dart:convert';

class AdminDashboardScreen extends StatefulWidget {
  final int myUserId;
  final String myRole;

  const AdminDashboardScreen({
    super.key,
    required this.myUserId,
    required this.myRole
  });

  @override
  State<AdminDashboardScreen> createState() => _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends State<AdminDashboardScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final ApiClient _apiClient = ApiClient();

  List<dynamic> _users = [];
  List<dynamic> _feedbacks = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    await Future.wait([_fetchUsers(), _fetchFeedbacks()]);
    setState(() => _isLoading = false);
  }

  Future<void> _fetchUsers() async {
    try {
      final response = await _apiClient.get('admin/users?currentUserId=${widget.myUserId}');
      if (response.statusCode == 200) {
        setState(() => _users = jsonDecode(response.body));
      }
    } catch (e) { print("Lỗi load users: $e"); }
  }

  Future<void> _fetchFeedbacks() async {
    try {
      final response = await _apiClient.get('admin/feedbacks');
      if (response.statusCode == 200) {
        setState(() => _feedbacks = jsonDecode(response.body));
      }
    } catch (e) { print("Lỗi load feedbacks: $e"); }
  }

  Future<void> _toggleBan(int userId, bool currentStatus) async {
    try {
      bool newStatus = !currentStatus;
      final response = await _apiClient.post('admin/ban-user', body: {"userId": userId, "isBanned": newStatus});
      if (response.statusCode == 200) {
        _fetchUsers();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(newStatus ? "Đã BAN" : "Đã GỠ BAN"), backgroundColor: newStatus ? Colors.red : Colors.green));
      }
    } catch (e) {}
  }

  Future<void> _changeUserRole(int targetId, String currentRole) async {
    String newRole = currentRole == "Admin" ? "User" : "Admin";
    try {
      final response = await _apiClient.post('admin/update-role', body: {"requesterId": widget.myUserId, "targetUserId": targetId, "newRole": newRole});
      if (response.statusCode == 200) {
        _fetchUsers();
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Đã đổi quyền thành $newRole"), backgroundColor: Colors.orange));
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi thao tác")));
    }
  }

  String _getSongName(String? songId) {
    if (songId == null || songId.isEmpty || songId == "0") return "Chưa chơi";
    final song = SongSelectionScreen.songs.firstWhere((s) => s.id == songId, orElse: () => SongData(id: "0", name: "Unknown", filePath: "", color: Colors.grey));
    return song.name;
  }

  // 👇 HÀM MỞ DIALOG TẠO THÔNG BÁO
  void _showCreateNotificationDialog() {
    final titleController = TextEditingController();
    final contentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.grey[900],
        title: const Text("Tạo Thông Báo Mới", style: TextStyle(color: Colors.white)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: titleController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Tiêu đề", labelStyle: TextStyle(color: Colors.white70))),
            TextField(controller: contentController, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: "Nội dung", labelStyle: TextStyle(color: Colors.white70)), maxLines: 3),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy")),
          ElevatedButton(
            onPressed: () async {
              if (titleController.text.isEmpty) return;
              bool success = await ApiService.createNotification(titleController.text, contentController.text);
              if (mounted) {
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(success ? "Đã gửi thông báo!" : "Lỗi gửi thông báo"), backgroundColor: success ? Colors.green : Colors.red));
              }
            },
            child: const Text("Gửi"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: Text(widget.myRole == "Dev" ? "DEV DASHBOARD" : "ADMIN DASHBOARD", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        backgroundColor: widget.myRole == "Dev" ? Colors.purple[900] : Colors.redAccent[700],
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white60,
          tabs: const [Tab(icon: Icon(Icons.people), text: "Users"), Tab(icon: Icon(Icons.music_note), text: "Songs"), Tab(icon: Icon(Icons.mail), text: "Feedbacks")],
        ),
      ),

      // 👇 NÚT TẠO THÔNG BÁO (Góc dưới phải)
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.amber,
        child: const Icon(Icons.campaign, color: Colors.black),
        onPressed: _showCreateNotificationDialog,
        tooltip: "Tạo thông báo server",
      ),

      body: _isLoading ? const Center(child: CircularProgressIndicator()) : TabBarView(controller: _tabController, children: [_buildUserTab(), _buildSongTab(), _buildFeedbackTab()]),
    );
  }

  // ... (Giữ nguyên các hàm _buildUserTab, _buildSongTab, _buildFeedbackTab như code cũ) ...
  Widget _buildUserTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: _users.length,
      itemBuilder: (context, index) {
        final user = _users[index];
        bool isBanned = user['isBanned'] ?? false;
        String role = user['role'] ?? "User";
        bool isMe = user['id'] == widget.myUserId;
        bool isTargetDev = role == "Dev";
        final bestSongData = user['bestSongScore'];
        String bestSongName = bestSongData != null ? _getSongName(bestSongData['songId']) : "Chưa chơi";
        int bestSongScore = bestSongData != null ? bestSongData['score'] : 0;

        return Card(
          color: isBanned ? Colors.red.withOpacity(0.1) : (role == "Dev" ? Colors.purple.withOpacity(0.1) : (role == "Admin" ? Colors.blue.withOpacity(0.1) : Colors.white10)),
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: role == "Dev" ? Colors.purple : (role == "Admin" ? Colors.blue : Colors.grey),
                      child: Text(role[0], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("${user['fullName']} ${isMe ? '(Bạn)' : ''}", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                          Text(user['email'], style: const TextStyle(color: Colors.white54, fontSize: 12)),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)), child: Text(role, style: const TextStyle(color: Colors.white, fontSize: 10))),
                              const SizedBox(width: 5),
                              Container(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2), decoration: BoxDecoration(color: Colors.green.withOpacity(0.2), borderRadius: BorderRadius.circular(4)), child: Text("Best: $bestSongScore ($bestSongName)", style: const TextStyle(color: Colors.greenAccent, fontSize: 10))),
                            ],
                          )
                        ],
                      ),
                    ),
                    if (!isMe && !isTargetDev)
                      IconButton(
                        icon: Icon(isBanned ? Icons.lock_open : Icons.block, color: isBanned ? Colors.green : Colors.red),
                        onPressed: () => _toggleBan(user['id'], isBanned),
                      ),
                  ],
                ),
                if (widget.myRole == "Dev" && !isMe && !isTargetDev) ...[
                  const Divider(color: Colors.white24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      const Text("Quyền hạn:", style: TextStyle(color: Colors.white54, fontSize: 12)),
                      const SizedBox(width: 10),
                      if (role == "User")
                        ElevatedButton.icon(onPressed: () => _changeUserRole(user['id'], role), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap), icon: const Icon(Icons.arrow_upward, size: 14, color: Colors.white), label: const Text("Thăng Admin", style: TextStyle(fontSize: 12, color: Colors.white))),
                      if (role == "Admin")
                        ElevatedButton.icon(onPressed: () => _changeUserRole(user['id'], role), style: ElevatedButton.styleFrom(backgroundColor: Colors.grey, padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5), minimumSize: Size.zero, tapTargetSize: MaterialTapTargetSize.shrinkWrap), icon: const Icon(Icons.arrow_downward, size: 14, color: Colors.white), label: const Text("Hạ xuống User", style: TextStyle(fontSize: 12, color: Colors.white))),
                    ],
                  )
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSongTab() {
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: SongSelectionScreen.songs.length,
      itemBuilder: (context, index) {
        final song = SongSelectionScreen.songs[index];
        return Card(
          color: Colors.white10,
          child: ListTile(
            leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: song.color, shape: BoxShape.circle), child: const Icon(Icons.music_note, color: Colors.white, size: 20)),
            title: Text(song.name, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => AdminSongLeaderboardScreen(songData: song))),
          ),
        );
      },
    );
  }

  Widget _buildFeedbackTab() {
    if (_feedbacks.isEmpty) return const Center(child: Text("Không có góp ý nào.", style: TextStyle(color: Colors.white54)));
    return ListView.builder(
      padding: const EdgeInsets.all(10),
      itemCount: _feedbacks.length,
      itemBuilder: (context, index) {
        final fb = _feedbacks[index];
        return Card(
          color: Colors.white10,
          margin: const EdgeInsets.only(bottom: 10),
          child: Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(fb['senderName'] ?? "Unknown", style: const TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)), Text(fb['createdAt'].toString().substring(0, 10), style: const TextStyle(color: Colors.grey, fontSize: 12))]),
                const SizedBox(height: 8),
                Text(fb['content'], style: const TextStyle(color: Colors.white)),
                const SizedBox(height: 5),
                Text(fb['senderEmail'] ?? "", style: const TextStyle(color: Colors.white24, fontSize: 10, fontStyle: FontStyle.italic)),
              ],
            ),
          ),
        );
      },
    );
  }
}