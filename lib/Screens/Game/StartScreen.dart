import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Các màn hình game
import 'package:nhom1_anhbinhdaituoi/Screens/Game/MenuTypeGameScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/FriendListScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/LeaderboardScreen.dart';
import 'package:nhom1_anhbinhdaituoi/Screens/Game/SearchUserScreen.dart';

// Màn hình Admin

// Services & Config
import 'package:nhom1_anhbinhdaituoi/Service/AuthService.dart';
import '../../Config/config_url.dart';
import '../../Service/ApiService.dart';
import '../../Service/SignalRService.dart';
import 'AdminDashboardScreen.dart';

class StartScreen extends StatefulWidget
{
  const StartScreen({super.key});

  @override
  State<StartScreen> createState() => _StartScreenState();
}

class _StartScreenState extends State<StartScreen>
{
  final AuthService _authService = AuthService();
  Map<String, dynamic>? _userProfile;
  bool _isLoading = false;

  @override
  void initState()
  {
    super.initState();
    _loadConfig();
    _loadLocalNickname();
  }

  Future<void> _loadConfig() async
  {
    await Config_URL.loadSavedUrl();
    setState(() {});
  }

  // Tải biệt danh đã lưu cục bộ (nếu có)
  Future<void> _loadLocalNickname() async {
    final prefs = await SharedPreferences.getInstance();
    String? localName = prefs.getString('user_nickname');
    if (localName != null && _userProfile != null) {
      setState(() {
        _userProfile!['fullName'] = localName;
      });
    }
  }

  // Hộp thoại đổi biệt danh
  void _showEditNicknameDialog() {
    if (_userProfile == null) return;

    final TextEditingController nameController = TextEditingController(text: _userProfile!['fullName']);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2C2C2C),
        title: const Text("ĐỔI BIỆT DANH", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: TextField(
          controller: nameController,
          style: const TextStyle(color: Colors.white),
          autofocus: true,
          decoration: InputDecoration(
            hintText: "Nhập tên bạn muốn hiện...",
            hintStyle: const TextStyle(color: Colors.white24),
            filled: true,
            fillColor: Colors.black38,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy", style: TextStyle(color: Colors.grey))),
          ElevatedButton(
            onPressed: () async {
              String newName = nameController.text.trim();
              if (newName.isNotEmpty) {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('user_nickname', newName);

                setState(() {
                  _userProfile!['fullName'] = newName;
                });

                Navigator.pop(context);
                _showMsg("Đã cập nhật biệt danh!", Colors.green);
              }
            },
            child: const Text("Lưu"),
          ),
        ],
      ),
    );
  }

  // --- HỘP THOẠI CẤU HÌNH SERVER ---
  void _showConfigDialog()
  {
    final currentLink = Config_URL.baseUrl.replaceAll('/api', '');
    final TextEditingController urlController = TextEditingController(text: currentLink);

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: Colors.grey[900],
          title: const Text("Cài đặt ứng dụng", style: TextStyle(color: Colors.white)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text("Cấu hình Server URL:", style: TextStyle(color: Colors.white70)),
                const SizedBox(height: 10),
                TextField(
                  controller: urlController,
                  style: const TextStyle(color: Colors.white),
                  decoration: InputDecoration(
                    hintText: "https://...",
                    filled: true,
                    fillColor: Colors.black54,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton.icon(
                  onPressed: _showBackgroundPicker,
                  icon: const Icon(Icons.image_outlined),
                  label: const Text("Thay đổi hình nền Game"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueGrey[700],
                    minimumSize: const Size(double.infinity, 45),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Hủy", style: TextStyle(color: Colors.redAccent)),
            ),
            ElevatedButton(
              onPressed: () async {
                await Config_URL.setUrl(urlController.text);
                if(mounted) {
                  Navigator.pop(context);
                  setState(() {});
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: const Text("Đã lưu cấu hình")),
                  );
                }
              },
              child: const Text("Lưu"),
            ),
          ],
        );
      },
    );
  }

  // CHỌN HÌNH NỀN
  void _showBackgroundPicker() {
    final List<Map<String, String>> backgrounds = [
      {'name': 'Mặc định (Tối)', 'path': ''},
      {'name': 'Wuthering Waves', 'path': 'Wuthering-Waves-Aemeath-1.webp'},
      {'name': 'Nền Game 1', 'path': 'z7374421755629_6ebd2e85148f29a790a4fb2aadf42e82.jpg'},
      {'name': 'Nền Game 2', 'path': '605228524_884313867488174_6420960294706458042_n.jpg'},
      {'name': 'Nền Game 3', 'path': '605784764_884667204119507_6368943597416523202_n.jpg'},
      {'name': 'Nền Game 4', 'path': '607064658_1485819892521167_6303212819675843137_n.jpg'},
      {'name': 'Nền Game 5', 'path': '611707359_1342881744191836_1461379864549284658_n.jpg'},
      {'name': 'Nền Game 6', 'path': '605842766_122210468522350683_6030985474594599463_n.jpg'},
    ];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2C2C2C),
          title: const Text("CHỌN HÌNH NỀN GAME", style: TextStyle(color: Colors.white)),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: backgrounds.length,
              itemBuilder: (context, index) {
                final bg = backgrounds[index];
                return ListTile(
                  leading: bg['path']!.isEmpty
                      ? const Icon(Icons.block, color: Colors.grey)
                      : ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: Image.asset('assets/images/${bg['path']}', width: 50, height: 30, fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => const Icon(Icons.image_not_supported, color: Colors.red),
                    ),
                  ),
                  title: Text(bg['name']!, style: const TextStyle(color: Colors.white)),
                  onTap: () async {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('game_bg_image', bg['path']!);
                    if (mounted) {
                      Navigator.pop(context);
                      _showMsg("Đã chọn nền: ${bg['name']}", Colors.green);
                    }
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  // --- TÍNH NĂNG GÓP Ý ---
  void _showFeedbackDialog() {
    if (_userProfile == null) {
      _showMsg("Bạn cần đăng nhập để gửi góp ý!", Colors.orange);
      return;
    }

    final TextEditingController feedbackController = TextEditingController();
    bool isSending = false;

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              backgroundColor: const Color(0xFF2C2C2C),
              title: const Row(children: [Icon(Icons.mail_outline, color: Colors.cyanAccent), SizedBox(width: 10), Text("HÒM THƯ GÓP Ý", style: TextStyle(color: Colors.white))]),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text("Hãy cho chúng tôi biết ý kiến của bạn để game tốt hơn nhé!", style: TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 15),
                    TextField(
                      controller: feedbackController,
                      maxLines: 5,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        hintText: "Nhập nội dung...",
                        hintStyle: const TextStyle(color: Colors.white24),
                        filled: true,
                        fillColor: Colors.black45,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
                      ),
                    ),
                  ],
                ),
              ),

              actions: [
                TextButton(onPressed: () => Navigator.pop(context), child: const Text("Hủy", style: TextStyle(color: Colors.grey))),
                ElevatedButton(
                  onPressed: isSending ? null : () async {
                    if (feedbackController.text.trim().isEmpty) return;
                    setStateDialog(() => isSending = true);

                    int myId = int.tryParse(_userProfile!['id'].toString()) ?? 0;
                    bool success = await ApiService.sendFeedback(myId, feedbackController.text.trim());

                    if (mounted) {
                      Navigator.pop(context);
                      _showMsg(success ? "Đã gửi góp ý! Cảm ơn bạn ❤️" : "Gửi thất bại, thử lại sau.", success ? Colors.green : Colors.red);
                    }
                  },
                  child: isSending ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2)) : const Text("Gửi đi"),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // --- TÍNH NĂNG THÔNG BÁO ---
  void _showNotificationDialog() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2C2C2C),
          title: const Row(children: [Icon(Icons.notifications_active, color: Colors.amber), SizedBox(width: 10), Text("THÔNG BÁO", style: TextStyle(color: Colors.white))]),
          content: SizedBox(
            width: double.maxFinite,
            height: 300,
            child: FutureBuilder<List<dynamic>>(
              future: ApiService.getSystemNotifications(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
                if (snapshot.hasError || !snapshot.hasData || snapshot.data!.isEmpty) {
                  return const Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.notifications_off, size: 50, color: Colors.white24), SizedBox(height: 10), Text("Chưa có thông báo nào", style: TextStyle(color: Colors.white54))]));
                }

                final list = snapshot.data!;
                return ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final item = list[index];
                    return Card(
                      color: Colors.white10,
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const Icon(Icons.info, color: Colors.blueAccent),
                        title: Text(item['title'] ?? 'Thông báo', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text(item['content'] ?? '', style: const TextStyle(color: Colors.white70)),
                        trailing: Text(item['createdAt'] != null ? item['createdAt'].toString().substring(0, 10) : "", style: const TextStyle(color: Colors.grey, fontSize: 10)),
                      ),
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Đóng")),
          ],
        );
      },
    );
  }

  // --- HƯỚNG DẪN CHƠI ---
  void _showGameGuide() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF2C2C2C),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Row(
            children: const [
              Icon(Icons.menu_book, color: Colors.orangeAccent),
              SizedBox(width: 10),
              Text("HƯỚNG DẪN & WIKI", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSectionTitle("🎮 CÁCH CHƠI"),
                  _buildGuideRow(Icons.touch_app, "Tap bên TRÁI", "Nhảy lên"),
                  _buildGuideRow(Icons.swap_vert, "Tap bên PHẢI", "Đổi trọng lực (Lên/Xuống)"),
                  const Divider(color: Colors.white24),
                  _buildSectionTitle("⚠️ CHƯỚNG NGẠI VẬT"),
                  _buildGuideRow(Icons.change_history, "Gai Nhọn", "Chạm vào là mất mạng/lỗi."),
                  _buildGuideRow(Icons.square, "Khối Đen", "Vật cản cứng. Bị ép vào góc màn hình sẽ mất mạng."),
                  const Divider(color: Colors.white24),
                  _buildSectionTitle("✨ VẬT PHẨM (Buff/Debuff)"),
                  _buildItemInfo(Icons.fast_forward, Colors.teal, "Tăng Tốc", "Cộng 15 điểm."),
                  _buildItemInfo(Icons.fast_rewind, Colors.deepOrange, "Giảm Tốc", "Cộng 5 điểm."),
                  _buildItemInfo(Icons.monetization_on, Colors.amber, "Đồng Xu", "Cộng 10 điểm."),
                  _buildItemInfo(Icons.arrow_upward, Colors.orange, "Lò Xo", "Tự động nhảy cao."),
                  _buildItemInfo(Icons.swap_vertical_circle, Colors.purpleAccent, "Dịch Chuyển", "Đảo chiều."),
                  _buildItemInfo(Icons.crop_square, Colors.blue, "Nấm Lớn", "Phóng to (+20đ)."),
                  _buildItemInfo(Icons.photo_size_select_small, Colors.green, "Nấm Nhỏ", "Thu nhỏ (+10đ)."),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Đã Hiểu", style: TextStyle(color: Colors.cyanAccent, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(title, style: const TextStyle(color: Colors.yellowAccent, fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  Widget _buildGuideRow(IconData icon, String title, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: const TextStyle(color: Colors.white70, fontSize: 14),
                children: [
                  TextSpan(text: "$title: ", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
                  TextSpan(text: desc),
                ],
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildItemInfo(IconData icon, Color color, String name, String desc) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.2), shape: BoxShape.circle, border: Border.all(color: color)),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 15)),
                Text(desc, style: const TextStyle(color: Colors.white70, fontSize: 13)),
              ],
            ),
          )
        ],
      ),
    );
  }

  // --- LOGIC AUTH ---
  Future<void> _onAuthButtonPress(bool isRegister) async
  {
    setState(() => _isLoading = true);
    final result = await _authService.handleAuthAction(isRegister: isRegister);

    if (!mounted) return;

    if (result['success'] == true) {
      if (isRegister) {
        await _authService.signOut();
        _showMsg('✅ Đăng ký thành công! Hãy đăng nhập.', Colors.green);
      } else {
        setState(() => _userProfile = result['data']);
        _loadLocalNickname(); // Sau khi login, load nickname cục bộ nếu có
        _showMsg('Chào mừng ${_userProfile!['fullName']}!', Colors.green);

        if (_userProfile!['id'] != null) {
          int myId = int.tryParse(_userProfile!['id'].toString()) ?? 0;
          if (myId > 0) {
            await SignalRService.initSignalR(myId);
            try {
              FirebaseMessaging messaging = FirebaseMessaging.instance;
              await messaging.requestPermission(alert: true, sound: true);
              String? token = await messaging.getToken();
              if (token != null) {
                await SignalRService.sendFcmToken(token);
              }
            } catch (e) {
              // print("Lỗi FCM: $e");
            }
          }
        }
      }
    } else {
      _showMsg(result['message'], Colors.redAccent);
    }
    setState(() => _isLoading = false);
  }

  Future<void> _handleSignOut() async
  {
    await SignalRService.disconnect();
    await _authService.signOut();
    setState(() => _userProfile = null);
  }

  void _showMsg(String msg, Color color)
  {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), backgroundColor: color));
  }

  // 👇 SỬA Ở ĐÂY: Hàm điều hướng kiểm tra Ban
  void _navigateToGame() {
    // Kiểm tra nếu người dùng đã đăng nhập và bị Ban
    if (_userProfile != null && (_userProfile!['isBanned'] == true)) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: const Color(0xFF2C2C2C),
          title: const Row(
            children: [
              Icon(Icons.block, color: Colors.redAccent),
              SizedBox(width: 10),
              Text("TÀI KHOẢN BỊ KHÓA", style: TextStyle(color: Colors.white)),
            ],
          ),
          content: const Text(
            "Tài khoản này đã bị ban.\nXin liên hệ admin để gỡ ban.",
            style: TextStyle(color: Colors.white70),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("Đã hiểu", style: TextStyle(color: Colors.cyanAccent)),
            ),
          ],
        ),
      );
      return; // Chặn không cho đi tiếp
    }

    // Nếu không bị ban, cho phép vào game
    Navigator.push(context, MaterialPageRoute(builder: (_) => const MenuTypeGameScreen()));
  }

  void _navigateToLeaderboard() => Navigator.push(context, MaterialPageRoute(builder: (_) => const LeaderboardScreen()));

  void _navigateToSearchUser()
  {
    if (_userProfile == null) return _showMsg('Vui lòng đăng nhập!', Colors.orange);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const SearchUserScreen()));
  }

  void _navigateToFriendList()
  {
    if (_userProfile == null) return _showMsg('Vui lòng đăng nhập!', Colors.orange);
    Navigator.push(context, MaterialPageRoute(builder: (_) => const FriendListScreen()));
  }

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      backgroundColor: const Color(0xFF1E1E1E),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FloatingActionButton.small(
            heroTag: "btn_noti",
            backgroundColor: Colors.amber[900],
            onPressed: _showNotificationDialog,
            child: const Icon(Icons.notifications, color: Colors.white),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.small(
            heroTag: "btn_settings",
            backgroundColor: Colors.grey[800],
            onPressed: _showConfigDialog,
            child: const Icon(Icons.settings, color: Colors.white),
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endTop,

      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 1,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(Icons.games_outlined, size: 80, color: Colors.orangeAccent),
                            SizedBox(height: 10),
                            Text('MUSICSPEED\nTRAVELER', textAlign: TextAlign.center, style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold, color: Colors.white, letterSpacing: 2, height: 1.2)),
                          ],
                        ),
                      ),
                      Container(width: 1, height: 400, color: Colors.white12, margin: const EdgeInsets.symmetric(horizontal: 30)),
                      Expanded(
                        flex: 1,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text("Server: ${Config_URL.baseUrl.replaceAll('https://', '')}",
                                style: const TextStyle(color: Colors.white12, fontSize: 9), overflow: TextOverflow.ellipsis),
                            const SizedBox(height: 10),
                            _buildMenuButton(icon: Icons.play_arrow_rounded, label: 'CHIẾN NGAY', color: Colors.redAccent, onPressed: _navigateToGame),
                            const SizedBox(height: 15),
                            _buildMenuButton(icon: Icons.leaderboard, label: 'BẢNG XẾP HẠNG', color: Colors.indigo, onPressed: _navigateToLeaderboard),
                            const SizedBox(height: 15),
                            if (_userProfile != null) ...[
                              _buildMenuButton(icon: Icons.chat_bubble, label: 'BẠN BÈ & CHAT', color: Colors.green, onPressed: _navigateToFriendList),
                              const SizedBox(height: 15),
                            ],
                            _buildMenuButton(icon: Icons.person_search, label: 'TÌM NGƯỜI CHƠI', color: Colors.teal, onPressed: _navigateToSearchUser),
                            const SizedBox(height: 20),
                            Container(
                              padding: const EdgeInsets.all(15),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(15), border: Border.all(color: Colors.white10)),
                              child: _isLoading
                                  ? const Center(child: CircularProgressIndicator(color: Colors.orange))
                                  : (_userProfile == null ? _buildAuthButtons() : _buildUserInfo()),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 10,
            left: 10,
            child: SafeArea(
              child: Column(
                children: [
                  FloatingActionButton.small(
                    heroTag: "btn_help",
                    backgroundColor: Colors.blueAccent,
                    onPressed: _showGameGuide,
                    child: const Icon(Icons.question_mark, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  FloatingActionButton.small(
                    heroTag: "btn_feedback",
                    backgroundColor: Colors.cyan[700],
                    onPressed: _showFeedbackDialog,
                    child: const Icon(Icons.mail, color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMenuButton({required IconData icon, required String label, required Color color, required VoidCallback onPressed})
  {
    return SizedBox(
      width: double.infinity, height: 50,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        icon: Icon(icon, size: 28, color: Colors.white),
        label: Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
        style: ElevatedButton.styleFrom(backgroundColor: color, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), elevation: 5),
      ),
    );
  }

  Widget _buildAuthButtons()
  {
    return Column(
      children: [
        SizedBox(width: double.infinity, child: ElevatedButton(onPressed: () => _onAuthButtonPress(false), style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[700]), child: const Text('Đăng Nhập Google', style: TextStyle(color: Colors.white)))),
        const SizedBox(height: 8),
        SizedBox(width: double.infinity, child: OutlinedButton(onPressed: () => _onAuthButtonPress(true), style: OutlinedButton.styleFrom(side: const BorderSide(color: Colors.greenAccent)), child: const Text('Đăng Ký Mới', style: TextStyle(color: Colors.greenAccent)))),
      ],
    );
  }

  Widget _buildUserInfo()
  {
    String role = _userProfile!['role'] ?? "User";
    int myUserId = _userProfile!['id'] ?? 0;
    bool canAccessAdmin = (role == "Admin" || role == "Dev");

    return Column(
      children: [
        Row(
          children: [
            CircleAvatar(
                radius: 20,
                backgroundColor: role == "Dev" ? Colors.purple : (role == "Admin" ? Colors.blue : Colors.orange),
                child: Text((_userProfile!['fullName'] ?? 'U')[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.white))
            ),
            const SizedBox(width: 10),
            Expanded(
                child: InkWell(
                  onTap: _showEditNicknameDialog, // Nhấn vào tên để đổi biệt danh
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(_userProfile!['fullName'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
                            const SizedBox(width: 4),
                            const Icon(Icons.edit, size: 12, color: Colors.white54),
                          ],
                        ),
                        Text(role.toUpperCase(), style: TextStyle(color: role == "Dev" ? Colors.purpleAccent : (role == "Admin" ? Colors.blueAccent : Colors.greenAccent), fontSize: 10, fontWeight: FontWeight.bold))
                      ]
                  ),
                )
            ),
            IconButton(onPressed: _handleSignOut, icon: const Icon(Icons.logout, color: Colors.redAccent)),
          ],
        ),
        if (canAccessAdmin)
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => AdminDashboardScreen(
                  myUserId: myUserId,
                  myRole: role,
                )));
              },
              style: ElevatedButton.styleFrom(
                  backgroundColor: role == "Dev" ? Colors.purple[900] : Colors.red[900]
              ),
              icon: Icon(role == "Dev" ? Icons.developer_mode : Icons.admin_panel_settings, color: Colors.white),
              label: Text(role == "Dev" ? "DEV DASHBOARD" : "ADMIN PANEL", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          )
      ],
    );
  }
}