import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../Service/ApiService.dart';


class SearchUserScreen extends StatefulWidget {
  const SearchUserScreen({super.key});

  @override
  State<SearchUserScreen> createState() => _SearchUserScreenState();
}

class _SearchUserScreenState extends State<SearchUserScreen> {
  final TextEditingController _searchController = TextEditingController();
  List<dynamic> _searchResults = [];
  bool _isLoading = false;
  int _myUserId = 0; // Cần lấy ID của bản thân từ SharedPref hoặc API login

  @override
  void initState() {
    super.initState();
    _loadMyId();
  }

  Future<void> _loadMyId() async {
    // Tạm thời giả định bạn đã lưu ID lúc login.
    // Nếu chưa, bạn cần sửa Login để lưu thêm 'user_id' vào SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _myUserId = prefs.getInt('user_id') ?? 0;
    });
  }

  Future<void> _handleSearch() async {
    String query = _searchController.text.trim();
    if (query.isEmpty) return;

    setState(() => _isLoading = true);
    final results = await ApiService.searchUser(query, _myUserId);
    setState(() {
      _searchResults = results;
      _isLoading = false;
    });
  }

  Future<void> _sendFriendRequest(int receiverId) async {
    bool success = await ApiService.addFriend(_myUserId, receiverId);
    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Đã gửi lời mời!"), backgroundColor: Colors.green));
      _handleSearch(); // Load lại để cập nhật trạng thái
    } else {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lỗi gửi lời mời"), backgroundColor: Colors.red));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(title: const Text("TÌM BẠN BÈ"), backgroundColor: Colors.transparent),
      body: Column(
        children: [
          // 1. Ô TÌM KIẾM
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _searchController,
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Nhập tên người chơi...",
                      hintStyle: const TextStyle(color: Colors.white54),
                      filled: true,
                      fillColor: Colors.white10,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                  onPressed: _handleSearch,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, padding: const EdgeInsets.all(15)),
                  child: const Icon(Icons.search, color: Colors.white),
                )
              ],
            ),
          ),

          // 2. DANH SÁCH KẾT QUẢ
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
              itemCount: _searchResults.length,
              itemBuilder: (context, index) {
                final user = _searchResults[index];
                String status = user['friendshipStatus']; // None, Pending, Friend

                return Card(
                  color: Colors.white.withOpacity(0.05),
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
                  child: ListTile(
                    leading: CircleAvatar(child: Text(user['fullName'][0])),
                    title: Text(user['fullName'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    subtitle: Text("Rank Points: ${user['pvPPoints']}", style: const TextStyle(color: Colors.amber)),
                    trailing: _buildActionBtn(status, user['id']),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionBtn(String status, int userId) {
    if (status == 'Friend') {
      return const Icon(Icons.check, color: Colors.green); // Đã là bạn
    } else if (status == 'Pending') {
      return const Text("Đã gửi", style: TextStyle(color: Colors.grey));
    } else {
      return IconButton(
        icon: const Icon(Icons.person_add, color: Colors.blueAccent),
        onPressed: () => _sendFriendRequest(userId),
      );
    }
  }
}