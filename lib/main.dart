import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

import 'Screens/Game/StartScreen.dart';
import 'Service/SignalRService.dart'; // Đảm bảo import đúng đường dẫn Service của bạn

/// Local notification plugin
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

/// Cấu hình Channel cho Android (Quan trọng để hiện thông báo)
const AndroidNotificationChannel chatChannel = AndroidNotificationChannel(
  'chat_channel_id', // ID duy nhất
  'Tin nhắn trò chuyện', // Tên hiển thị trong cài đặt
  description: 'Thông báo khi có tin nhắn mới',
  importance: Importance.max, // Max để hiện popup (heads-up)
  playSound: true,
);

/// 1. XỬ LÝ KHI APP TẮT HOẶC CHẠY NGẦM (BACKGROUND)
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  print("🌙 Nhận thông báo ngầm: ${message.notification?.title}");
  // Lưu ý: Ở chế độ này, System Tray của Android tự hiển thị thông báo, ta không cần code thêm UI.
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Load biến môi trường (nếu có dùng)
  try {
    await dotenv.load(fileName: ".env");
  } catch (e) {
    print("⚠️ Không tìm thấy file .env (có thể bỏ qua nếu không dùng)");
  }

  // Khởi tạo Firebase
  await Firebase.initializeApp();

  // Khởi tạo Local Notification (Cho foreground)
  await _initLocalNotification();

  // Đăng ký hàm xử lý Background
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  // Xin quyền thông báo (Android 13+ và iOS)
  NotificationSettings settings = await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );
  print('🔔 Quyền thông báo: ${settings.authorizationStatus}');

  // 2. XỬ LÝ KHI APP ĐANG MỞ (FOREGROUND)
  // Khi app đang mở, Firebase không tự hiện thông báo -> Ta dùng LocalNotification để hiện
  FirebaseMessaging.onMessage.listen(_handleForegroundMessage);

  runApp(const MyApp());
}

// Hàm khởi tạo Local Notification
Future<void> _initLocalNotification() async {
  const AndroidInitializationSettings androidInit =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  // Cấu hình cho iOS (nếu sau này cần)
  const DarwinInitializationSettings iosInit = DarwinInitializationSettings();

  const InitializationSettings initSettings = InitializationSettings(
    android: androidInit,
    iOS: iosInit,
  );

  await flutterLocalNotificationsPlugin.initialize(initSettings);

  // Tạo Channel trên Android
  await flutterLocalNotificationsPlugin
      .resolvePlatformSpecificImplementation<
      AndroidFlutterLocalNotificationsPlugin>()
      ?.createNotificationChannel(chatChannel);
}

// Hàm xử lý hiển thị thông báo khi App đang mở
void _handleForegroundMessage(RemoteMessage message) {
  print("☀️ Nhận thông báo Foreground: ${message.notification?.body}");

  final notification = message.notification;
  final android = notification?.android;

  // Nếu có nội dung thông báo, hiện popup lên
  if (notification != null && android != null) {
    flutterLocalNotificationsPlugin.show(
      notification.hashCode,
      notification.title,
      notification.body,
      NotificationDetails(
        android: AndroidNotificationDetails(
          chatChannel.id,
          chatChannel.name,
          channelDescription: chatChannel.description,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher', // Đảm bảo icon này tồn tại
        ),
      ),
    );
  }
}

// --- CLASS MYAPP ĐÃ ĐƯỢC CHUYỂN THÀNH STATEFUL ĐỂ QUẢN LÝ KẾT NỐI ---

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> with WidgetsBindingObserver {

  @override
  void initState() {
    super.initState();
    // Đăng ký lắng nghe trạng thái App (Ẩn/Hiện)
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    // Hủy lắng nghe khi App bị hủy hoàn toàn
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // 👇 HÀM QUAN TRỌNG NHẤT ĐỂ SỬA LỖI THÔNG BÁO 👇
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.detached) {
      // Khi người dùng ẩn App (Home) hoặc Tắt App
      print("🛑 App đã ẩn -> Ngắt kết nối SignalR để Server gửi thông báo đẩy.");
      SignalRService.disconnect();
    } else if (state == AppLifecycleState.resumed) {
      // Khi người dùng mở lại App
      print("🟢 App đã mở lại -> (Các màn hình con sẽ tự kết nối lại)");
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Geometry Battle',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: const StartScreen(),
    );
  }
}