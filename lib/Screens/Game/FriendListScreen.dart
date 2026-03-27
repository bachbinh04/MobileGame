import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../Service/ApiService.dart';

import '../../Service/SignalRService.dart';
import 'ChatScreen.dart'; // Đảm bảo đã import ChatScreen

class FriendListScreen extends StatefulWidget {
  const FriendListScreen({super.key});

  @override
  State<FriendListScreen> createState() => _FriendListScreenState();
}

class _FriendListScreenState extends State<FriendListScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<dynamic> _friends = [];
  List<dynamic> _pendingRequests = [];
  Set<String> _onlineUserIds = {};
  int _myUserId = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _initData();
  }

  Future<void> _initData() async {
    final prefs = await SharedPreferences.getInstance();
    _myUserId = prefs.getInt('user_id') ?? 0;

    await _loadFriends();
    await _loadPendingRequests();

    // Kết nối SignalR để nhận trạng thái Online
    if (_myUserId > 0) {
      // Đảm bảo kết nối
      await SignalRService.initSignalR(_myUserId);

      SignalRService.hubConnection?.on("UserOnline", (args) {
        if(mounted) setState(() => _onlineUserIds.add(args![0].toString()));
      });
      SignalRService.hubConnection?.on("UserOffline", (args) {
        if(mounted) setState(() => _onlineUserIds.remove(args![0].toString()));
      });
    }

    if(mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadFriends() async {
    // Gọi API mới đã sửa ở Bước 1
    final result = await ApiService.getFriends(_myUserId);
    if(mounted) setState(() => _friends = result);
  }

  Future<void> _loadPendingRequests() async {
    final result = await ApiService.getPendingRequests(_myUserId);
    if(mounted) setState(() => _pendingRequests = result);
  }

  Future<void> _handleResponse(int requestId, bool isAccepted) async {
    bool success = await ApiService.respondFriendRequest(requestId, isAccepted);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(isAccepted ? "Đã chấp nhận!" : "Đã từ chối!")));
      _loadPendingRequests();
      _loadFriends();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: const Text("BẠN BÈ & KẾT NỐI", style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.transparent,
        iconTheme: const IconThemeData(color: Colors.white),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.orange,
          labelColor: Colors.orange,
          unselectedLabelColor: Colors.white54,
          tabs: const [Tab(text: "DANH SÁCH BẠN"), Tab(text: "LỜI MỜI")],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : TabBarView(
        controller: _tabController,
        children: [_buildFriendListTab(), _buildPendingTab()],
      ),
    );
  }

  Widget _buildFriendListTab() {
    if (_friends.isEmpty) return const Center(child: Text("Chưa có bạn bè.", style: TextStyle(color: Colors.white54)));

    return ListView.builder(
      itemCount: _friends.length,
      itemBuilder: (context, index) {
        final friend = _friends[index];
        final isOnline = _onlineUserIds.contains(friend['id'].toString());

        // --- SỬA LỖI RED SCREEN TẠI ĐÂY ---
        // Kiểm tra null trước khi truy cập
        String fullName = friend['fullName'] ?? "Unknown";
        String firstChar = fullName.isNotEmpty ? fullName[0].toUpperCase() : "?";

        return ListTile(
          leading: Stack(
            children: [
              CircleAvatar(backgroundColor: Colors.blueGrey, child: Text(firstChar, style: const TextStyle(color: Colors.white))),
              if (isOnline) Positioned(right: 0, bottom: 0, child: Container(width: 12, height: 12, decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle, border: Border.all(color: Colors.black))))
            ],
          ),
          title: Text(fullName, style: const TextStyle(color: Colors.white)),
          subtitle: Text(isOnline ? "Online" : "Offline", style: TextStyle(color: isOnline ? Colors.greenAccent : Colors.grey)),
          onTap: () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => ChatScreen(
              myUserId: _myUserId,
              friendId: friend['id'],
              friendName: fullName,
              isFriendOnline: isOnline
            )));
          },
        );
      },
    );
  }

  Widget _buildPendingTab() {
    if (_pendingRequests.isEmpty) return const Center(child: Text("Không có lời mời.", style: TextStyle(color: Colors.white54)));

    return ListView.builder(
      itemCount: _pendingRequests.length,
      itemBuilder: (context, index) {
        final req = _pendingRequests[index];
        return Card(
          color: Colors.white10,
          child: ListTile(
            title: Text(req['senderName'] ?? "Unknown", style: const TextStyle(color: Colors.white)),
            subtitle: const Text("Muốn kết bạn", style: TextStyle(color: Colors.grey)),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(icon: const Icon(Icons.check, color: Colors.green), onPressed: () => _handleResponse(req['requestId'], true)),
                IconButton(icon: const Icon(Icons.close, color: Colors.red), onPressed: () => _handleResponse(req['requestId'], false)),
              ],
            ),
          ),
        );
      },
    );
  }
}