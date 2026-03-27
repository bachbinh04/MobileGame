import 'dart:convert';
import 'package:flutter/material.dart';
import '../../Service/ApiClient.dart';
import '../Game/SongData.dart';

class AdminSongLeaderboardScreen extends StatefulWidget {
  final SongData songData;

  const AdminSongLeaderboardScreen({super.key, required this.songData});

  @override
  State<AdminSongLeaderboardScreen> createState() => _AdminSongLeaderboardScreenState();
}

class _AdminSongLeaderboardScreenState extends State<AdminSongLeaderboardScreen> {
  final ApiClient _apiClient = ApiClient();
  List<dynamic> _leaderboard = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchLeaderboard();
  }

  Future<void> _fetchLeaderboard() async {
    try {
      // Gọi API: api/score/leaderboard/{songId}
      final response = await _apiClient.get('score/leaderboard/${widget.songData.id}');
      if (response.statusCode == 200) {
        setState(() {
          _leaderboard = jsonDecode(response.body);
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      appBar: AppBar(
        title: Text("BXH: ${widget.songData.name}", style: const TextStyle(color: Colors.white, fontSize: 16)),
        backgroundColor: widget.songData.color,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _leaderboard.isEmpty
          ? const Center(child: Text("Chưa có ai chơi bài này.", style: TextStyle(color: Colors.white54)))
          : ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _leaderboard.length,
        itemBuilder: (context, index) {
          final item = _leaderboard[index];
          final isTop1 = index == 0;
          return Card(
            color: isTop1 ? Colors.amber.withOpacity(0.2) : Colors.white10,
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: isTop1 ? Colors.amber : Colors.grey,
                child: Text("#${index + 1}", style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
              ),
              title: Text(item['userName'] ?? "Unknown", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              trailing: Text("${item['score']} pts", style: TextStyle(color: isTop1 ? Colors.amber : Colors.greenAccent, fontWeight: FontWeight.bold, fontSize: 18)),
            ),
          );
        },
      ),
    );
  }
}