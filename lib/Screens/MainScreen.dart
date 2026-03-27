// import 'package:flutter/material.dart';
// import 'package:http/http.dart' as http;
// import 'dart:convert';
// import 'package:shared_preferences/shared_preferences.dart';
//
// import 'package:nhom1_anhbinhdaituoi/Screens/Rubik/RubikGameScreen.dart';
//
// class MainScreen extends StatefulWidget
// {
//   const MainScreen({super.key});
//
//   @override
//   State<MainScreen> createState() => _MainScreenState();
// }
//
// class _MainScreenState extends State<MainScreen>
// {
//   // URL API của bạn (để dùng chung cho gọn)
//   final String baseUrl = "https://firstshinyrock35.conveyor.cloud";
//
//   @override
//   void initState()
//   {
//     super.initState();
//     // GỌI HÀM TỰ ĐỘNG ĐIỂM DANH NGAY LẬP TỨC
//     WidgetsBinding.instance.addPostFrameCallback((_)
//     {
//       _autoAttendance();
//     });
//   }
//
//   // --- 1. LOGIC TỰ ĐỘNG ĐIỂM DANH (GIỮ NGUYÊN) ---
//   Future<void> _autoAttendance() async
//   {
//     SharedPreferences prefs = await SharedPreferences.getInstance();
//     String? token = prefs.getString('jwt_token');
//
//     if (token == null) return;
//
//     try
//     {
//       final response = await http.post(
//         Uri.parse('$baseUrl/api/dailycheck/auto-confirm'),
//         headers: {
//           'Authorization': 'Bearer $token',
//           'Content-Type': 'application/json',
//         },
//       );
//
//       print("AutoCheckIn Status: ${response.statusCode}");
//
//       if (response.statusCode == 200)
//       {
//         final data = json.decode(response.body);
//         String msg = data['message'] ?? "Đã xử lý điểm danh";
//
//         if (!mounted) return;
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(
//             content: Text("✅ $msg"),
//             backgroundColor: Colors.green,
//             duration: const Duration(seconds: 3),
//           ),
//         );
//       }
//       else if (response.statusCode == 401)
//       {
//         _handleLogout(context);
//       }
//       else
//       {
//         // Ẩn lỗi đỏ nếu không cần thiết, hoặc hiện nhẹ nhàng
//         print("AutoCheckIn Lỗi: ${response.statusCode}");
//       }
//     }
//     catch (e)
//     {
//       print("Lỗi mạng AutoCheckIn: $e");
//     }
//   }
//
//   // --- 2. LOGIC CHECK OUT (MỚI THÊM) ---
//   Future<void> _handleCheckOut() async
//   {
//     // Hiện hộp thoại xác nhận trước
//     showDialog(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         title: const Text("Xác nhận về"),
//         content: const Text("Bạn muốn kết thúc ca làm việc (Check-out) ngay bây giờ?"),
//         actions: [
//           TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Hủy")),
//           ElevatedButton(
//             style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
//             onPressed: () async {
//               Navigator.pop(ctx); // Đóng hộp thoại
//               await _callCheckOutApi(); // Gọi API
//             },
//             child: const Text("Check Out", style: TextStyle(color: Colors.white)),
//           )
//         ],
//       ),
//     );
//   }
//
//   Future<void> _callCheckOutApi() async {
//     SharedPreferences prefs = await SharedPreferences.getInstance();
//     String? token = prefs.getString('jwt_token');
//     if (token == null) return;
//
//     try {
//       final response = await http.post(
//         Uri.parse('$baseUrl/api/dailycheck/checkout'), // API CheckOut
//         headers: {
//           'Authorization': 'Bearer $token',
//           'Content-Type': 'application/json',
//         },
//       );
//
//       if (!mounted) return;
//
//       if (response.statusCode == 200) {
//         final data = json.decode(response.body);
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("👋 ${data['message']}"), backgroundColor: Colors.blueAccent),
//         );
//       } else {
//         var msg = "Lỗi Check-out";
//         try {
//           msg = json.decode(response.body)['message'];
//         } catch (_) {}
//         ScaffoldMessenger.of(context).showSnackBar(
//           SnackBar(content: Text("⚠️ $msg"), backgroundColor: Colors.red),
//         );
//       }
//     } catch (e) {
//       ScaffoldMessenger.of(context).showSnackBar(
//         SnackBar(content: Text("Lỗi kết nối: $e"), backgroundColor: Colors.red),
//       );
//     }
//   }
//
//   // --- 3. LOGIC ĐĂNG XUẤT (GIỮ NGUYÊN) ---
//   Future<void> _handleLogout(BuildContext context) async
//   {
//     SharedPreferences prefs = await SharedPreferences.getInstance();
//     await prefs.clear();
//
//     if (context.mounted)
//     {
//       Navigator.pushAndRemoveUntil(
//         context,
//         MaterialPageRoute(builder: (context) => const LoginScreen()),
//             (Route<dynamic> route) => false,
//       );
//     }
//   }
//
//   void _showLogoutDialog(BuildContext context)
//   {
//     showDialog(
//       context: context,
//       builder: (ctx) => AlertDialog(
//         title: const Text("Đăng xuất"),
//         content: const Text("Bạn có chắc chắn muốn đăng xuất không?"),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.of(ctx).pop(),
//             child: const Text("Hủy"),
//           ),
//           TextButton(
//             onPressed: ()
//             {
//               Navigator.of(ctx).pop();
//               _handleLogout(context);
//             },
//             child: const Text("Đồng ý", style: TextStyle(color: Colors.red)),
//           ),
//         ],
//       ),
//     );
//   }
//
//   @override
//   Widget build(BuildContext context)
//   {
//     return Scaffold(
//       appBar: AppBar(
//         title: const Text('Trang Chủ'),
//         centerTitle: true,
//         backgroundColor: Colors.blueAccent,
//         foregroundColor: Colors.white,
//         actions: [
//           // [MỚI] Nút Check Out nằm bên trái nút Đăng xuất
//           IconButton(
//             icon: const Icon(Icons.output_rounded), // Icon cửa ra
//             tooltip: 'Check Out (Về)',
//             onPressed: _handleCheckOut,
//           ),
//
//           const SizedBox(width: 5), // Khoảng cách nhỏ
//
//           // Nút Đăng xuất cũ
//           IconButton(
//             icon: const Icon(Icons.logout),
//             tooltip: 'Đăng xuất',
//             onPressed: () => _showLogoutDialog(context),
//           ),
//         ],
//       ),
//       body: Center(
//         child: Column(
//           mainAxisAlignment: MainAxisAlignment.center,
//           children: [
//             // Các nút bấm SubScreen của bạn giữ nguyên ở đây
//             SizedBox(
//               width: 250,
//               height: 60,
//               child: ElevatedButton.icon(
//                 onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ())),
//                 icon: const Icon(Icons.dashboard, size: 28),
//                 label: const Text('Vào Phần 1', style: TextStyle(fontSize: 20)),
//                 style: ElevatedButton.styleFrom(backgroundColor: Colors.orange, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
//               ),
//             ),
//             const SizedBox(height: 40),
//             SizedBox(
//               width: 250,
//               height: 60,
//               child: ElevatedButton.icon(
//                 onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SubScreen2())),
//                 icon: const Icon(Icons.star, size: 28),
//                 label: const Text('Vào Phần 2', style: TextStyle(fontSize: 20)),
//                 style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
//               ),
//             ),
//             const SizedBox(height: 40),
//             SizedBox(
//               width: 250,
//               height: 60,
//               child: ElevatedButton.icon(
//                 onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SubScreen3())),
//                 icon: const Icon(Icons.settings, size: 28),
//                 label: const Text('Vào Phần 3', style: TextStyle(fontSize: 20)),
//                 style: ElevatedButton.styleFrom(backgroundColor: Colors.purple, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15))),
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }