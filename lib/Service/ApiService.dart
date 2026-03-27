import 'dart:convert';
import '../Service/ApiClient.dart';

class ApiService {
  static final ApiClient _client = ApiClient();

  // 1. Google Auth
  static Future<Map<String, dynamic>> googleAuth({
    required String email,
    required String fullName,
    required String googleId,
    required bool isRegister,
  }) async {
    try {
      final response = await _client.post(
        'auth/google-auth',
        body: {
          "email": email,
          "fullName": fullName,
          "googleId": googleId,
          "isRegister": isRegister,
        },
      );
      final data = jsonDecode(response.body);
      if (response.statusCode == 200) {
        return {'success': true, 'data': data};
      } else {
        return {'success': false, 'message': data['message'] ?? 'Lỗi Server'};
      }
    } catch (e) {
      return {'success': false, 'message': 'Lỗi kết nối: $e'};
    }
  }

  // 2. Sync Data (Backup dữ liệu local)
  static Future<bool> syncData({
    required String email,
    required String jsonData,
    required int score,
    int level = 1,
  }) async {
    try {
      final response = await _client.post(
        'auth/sync-data',
        body: {
          "email": email,
          "localData": jsonData,
          "currentScore": score,
          "currentLevel": level
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // 👇 2.1 QUAN TRỌNG: Gửi điểm bài hát để lưu vào bảng SongScores
  static Future<bool> submitSongScore(int userId, String songId, int score) async {
    try {
      final response = await _client.post(
        'score/submit',
        body: {
          "userId": userId,
          "songId": songId,
          "score": score
        },
      );
      return response.statusCode == 200;
    } catch (e) {
      print("Lỗi submit score: $e");
      return false;
    }
  }

  // 3. Lấy BXH
  static Future<List<dynamic>> getLeaderboard() async {
    try {
      final response = await _client.get('auth/leaderboard');
      if (response.statusCode == 200) {
        return jsonDecode(response.body) as List<dynamic>;
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  // ... (Các hàm SearchUser, AddFriend, GetFriends, GetPendingRequests, RespondRequest, GetChatHistory, SendFeedback giữ nguyên) ...

  // 4. Tìm kiếm người chơi
  static Future<List<dynamic>> searchUser(String query, int currentUserId) async {
    try {
      final response = await _client.get('user/search?name=$query&currentUserId=$currentUserId');
      if (response.statusCode == 200) return jsonDecode(response.body) as List<dynamic>;
      return [];
    } catch (e) { return []; }
  }

  static Future<bool> addFriend(int senderId, int receiverId) async {
    try {
      final response = await _client.post('user/add-friend', body: {"senderId": senderId, "receiverId": receiverId});
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>> getFriends(int userId) async {
    try {
      final response = await _client.get('user/friends?userId=$userId');
      if (response.statusCode == 200) return jsonDecode(response.body) as List<dynamic>;
      return [];
    } catch (e) { return []; }
  }

  static Future<List<dynamic>> getPendingRequests(int userId) async {
    try {
      final response = await _client.get('user/pending-requests?userId=$userId');
      if (response.statusCode == 200) return jsonDecode(response.body) as List<dynamic>;
      return [];
    } catch (e) { return []; }
  }

  static Future<bool> respondFriendRequest(int requestId, bool isAccepted) async {
    try {
      final response = await _client.post('user/respond-request', body: {"requestId": requestId, "isAccepted": isAccepted});
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>> getChatHistory(int myId, int friendId) async {
    try {
      final response = await _client.get('message/history?user1=$myId&user2=$friendId');
      if (response.statusCode == 200) return jsonDecode(response.body) as List<dynamic>;
      return [];
    } catch (e) { return []; }
  }

  static Future<bool> sendFeedback(int userId, String content) async {
    try {
      final response = await _client.post('user/feedback', body: {"userId": userId, "content": content});
      return response.statusCode == 200;
    } catch (e) { return false; }
  }

  static Future<List<dynamic>> getSystemNotifications() async {
    try {
      final response = await _client.get('user/notifications');
      if (response.statusCode == 200) return jsonDecode(response.body) as List<dynamic>;
      return [];
    } catch (e) { return []; }
  }

  // 👇 12. Tạo thông báo (Dành cho Dev/Admin) - MỚI
  static Future<bool> createNotification(String title, String content) async {
    try {
      final response = await _client.post(
        'admin/create-notification',
        body: {"title": title, "content": content},
      );
      return response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }
}