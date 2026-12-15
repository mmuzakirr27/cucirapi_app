import 'package:shared_preferences/shared_preferences.dart';

import '../models/user.dart';
import 'database_helper.dart';

class AppSession {
  static User? user;
  static bool promoShown = false;

  static Future<void> save(User u) async {
    user = u;
    promoShown = false; // popup promo muncul lagi tiap login
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('uid', u.id!);
  }

  static Future<User?> restore() async {
    final prefs = await SharedPreferences.getInstance();
    final id = prefs.getInt('uid');
    if (id == null) return null;
    user = await DatabaseHelper.instance.getUserById(id);
    return user;
  }

  static Future<void> refresh() async {
    if (user?.id == null) return;
    user = await DatabaseHelper.instance.getUserById(user!.id!);
  }

  static Future<void> clear() async {
    user = null;
    promoShown = false;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('uid');
  }
}
