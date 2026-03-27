import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'ApiService.dart';

class AuthService {
  // Client ID (Đảm bảo ID này đúng với project trên Google Cloud của bạn)
  static const String _webClientId = '159709634016-p19lbss0h6mgg8sonrkq3dot337jule0.apps.googleusercontent.com';

  final GoogleSignIn _googleSignIn = GoogleSignIn.instance;
  static bool _initialized = false;

  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await _googleSignIn.initialize(serverClientId: _webClientId);
    _initialized = true;
  }

  // ==================================================
  // XỬ LÝ AUTH (Chung cho cả Login và Register)
  // ==================================================
  Future<Map<String, dynamic>> handleAuthAction({required bool isRegister}) async {
    try {
      await _ensureInitialized();

      // 1. Mở Popup Google
      final GoogleSignInAccount? account = await _googleSignIn.authenticate();

      if (account == null) {
        return {'success': false, 'message': 'Bạn đã hủy thao tác'};
      }

      // 2. Gửi thông tin sang Backend
      final result = await ApiService.googleAuth(
        email: account.email,
        fullName: account.displayName ?? 'No Name',
        googleId: account.id,
        isRegister: isRegister,
      );

      // Nếu Backend từ chối
      if (!result['success']) {
        await _googleSignIn.disconnect();
        return result;
      }

      // 3. Thành công -> Lưu dữ liệu vào máy
      final userData = result['data'];
      final prefs = await SharedPreferences.getInstance();

      // --- LƯU EMAIL ---
      if (userData['email'] != null) {
        await prefs.setString('user_email', userData['email']);
      }

      // --- LƯU USER ID (QUAN TRỌNG ĐỂ GỬI ĐIỂM) ---
      if (userData['id'] != null) {
        // Parse an toàn: Dù server trả về số hay chuỗi đều nhận được
        int id = int.tryParse(userData['id'].toString()) ?? 0;
        await prefs.setInt('user_id', id);
      }

      // --- 👇 BỔ SUNG: LƯU ROLE (QUAN TRỌNG ĐỂ HIỆN NÚT ADMIN) ---
      if (userData['role'] != null) {
        await prefs.setString('user_role', userData['role']);
      }

      // --- LƯU DATA RUBIK ---
      if (userData['localData'] != null) {
        await prefs.setString('rubik_data', userData['localData']);
      }

      return {
        'success': true,
        'message': isRegister ? 'Đăng ký thành công!' : 'Đăng nhập thành công!',
        'data': userData
      };

    } catch (error) {
      String errStr = error.toString().toLowerCase();
      if (errStr.contains('canceled') || errStr.contains('sign_in_canceled')) {
        return {
          'success': false,
          'message': 'Đã hủy đăng nhập (hoặc chưa cấu hình SHA-1)'
        };
      }

      return {'success': false, 'message': 'Lỗi Auth: $error'};
    }
  }

  // ==================================================
  // ĐĂNG XUẤT
  // ==================================================
  Future<void> signOut() async {
    try {
      await _googleSignIn.disconnect();
    } catch (_) {}

    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}