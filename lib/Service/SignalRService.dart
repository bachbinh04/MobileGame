import 'package:signalr_netcore/hub_connection.dart';
import 'package:signalr_netcore/hub_connection_builder.dart';
import 'package:signalr_netcore/http_connection_options.dart';
import 'package:signalr_netcore/itransport.dart';
import '../Config/config_url.dart';

class SignalRService {
  // Biến static giữ kết nối duy nhất
  static HubConnection? hubConnection;

  static Future<void> initSignalR(int myUserId) async {
    // 1. Nếu đang kết nối tốt rồi thì không làm gì cả (Tránh spam kết nối)
    if (hubConnection?.state == HubConnectionState.Connected) {
      print("⚠️ SignalR đã kết nối rồi, không init lại.");
      return;
    }

    // 2. Xử lý URL (Giữ nguyên logic của bạn vì nó đang hoạt động đúng với Server)
    String rawUrl = Config_URL.baseUrl.trim();
    if (rawUrl.endsWith('/api/')) {
      rawUrl = rawUrl.substring(0, rawUrl.length - 5);
    } else if (rawUrl.endsWith('/api')) {
      rawUrl = rawUrl.substring(0, rawUrl.length - 4);
    }
    if (rawUrl.endsWith('/')) {
      rawUrl = rawUrl.substring(0, rawUrl.length - 1);
    }
    final serverUrl = "$rawUrl/gamehub?userId=$myUserId";

    // 3. TẠO KẾT NỐI (Đã thêm cấu hình cho Somee)
    if (hubConnection == null) {
      hubConnection = HubConnectionBuilder()
          .withUrl(
        serverUrl,
        options: HttpConnectionOptions(
          // QUAN TRỌNG: Somee Free chặn WebSockets, phải ép dùng LongPolling
          transport: HttpTransportType.LongPolling,
          // Thêm dòng này để ổn định kết nối hơn trên điện thoại
          skipNegotiation: false,
        ),
      )
          .withAutomaticReconnect()
          .build();
    }

    // 4. Đăng ký sự kiện đóng kết nối (Chỉ đăng ký 1 lần khi tạo mới)
    // Lưu ý: Logic này chỉ chạy khi hubConnection vừa được tạo
    if (hubConnection!.state == HubConnectionState.Disconnected) {
      hubConnection!.onclose(({Exception? error}) {
        print("❌ SignalR Connection Closed. Error: $error");
      });
    }

    // 5. BẮT ĐẦU KẾT NỐI
    if (hubConnection!.state == HubConnectionState.Disconnected) {
      try {
        await hubConnection!.start();
        print("✅ KẾT NỐI THÀNH CÔNG! (User ID: $myUserId)");
        print("🔗 URL: $serverUrl");
      } catch (e) {
        print("❌ LỖI KẾT NỐI: $e");
      }
    }
  }

  // Gửi tin nhắn
  static Future<void> sendMessage(String receiverId, String message) async {
    if (hubConnection?.state == HubConnectionState.Connected) {
      try {
        await hubConnection!.invoke("SendMessageToUser", args: [receiverId, message]);
      } catch (e) {
        print("❌ Lỗi gửi tin: $e");
      }
    } else {
      print("⚠️ Chưa kết nối SignalR, không thể gửi tin.");
    }
  }

  // Gửi FcmToken
  static Future<void> sendFcmToken(String token) async {
    if (hubConnection?.state == HubConnectionState.Connected) {
      try {
        await hubConnection!.invoke("UpdateFcmToken", args: [token]);
        print("✅ Đã gửi FCM Token lên Server");
      } catch (e) {
        print("❌ Lỗi gửi FCM Token: $e");
      }
    }
  }

  // Ngắt kết nối (Quan trọng cho việc nhận thông báo)
  static Future<void> disconnect() async {
    if (hubConnection != null) {
      await hubConnection!.stop();
      hubConnection = null; // Reset về null để lần sau init lại từ đầu
      print("🛑 Đã ngắt kết nối SignalR (User Offline)");
    }
  }
}