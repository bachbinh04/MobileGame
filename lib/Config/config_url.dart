import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/foundation.dart';

class Config_URL {
  // Link API Online của bạn
  static const String _productionUrl = "http://bachbinh04.somee.com/api";
  
  // Link API Local (chỉ dùng khi test máy ảo tại nhà)
  static const String _localUrl = "http://10.0.2.2:5070/api";

  // THAY ĐỔI: Để test 2 máy 2 nơi, chúng ta sẽ ép sử dụng _productionUrl
  // Sau này khi xong có thể đổi lại thành kDebugMode ? _localUrl : _productionUrl
  static String _currentUrl = _productionUrl; 

  static String get baseUrl => _currentUrl;

  static Future<void> setUrl(String newUrl) async {
    String cleanUrl = newUrl.trim();
    if (cleanUrl.endsWith('/')) cleanUrl = cleanUrl.substring(0, cleanUrl.length - 1);
    if (!cleanUrl.endsWith('/api')) cleanUrl = "$cleanUrl/api";

    _currentUrl = cleanUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('saved_base_url', _currentUrl);
  }

  static Future<void> loadSavedUrl() async {
    final prefs = await SharedPreferences.getInstance();
    final savedUrl = prefs.getString('saved_base_url');
    if (savedUrl != null && savedUrl.isNotEmpty) {
      _currentUrl = savedUrl;
    }
  }
}
