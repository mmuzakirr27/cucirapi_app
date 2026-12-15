import 'package:flutter/material.dart';

import '../helpers/session_helper.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'login_page.dart';
import 'main_navigation_page.dart';

/// Loading screen: logo Cucirapi + animasi, lalu cek sesi login.
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 1300))
    ..forward();

  @override
  void initState() {
    super.initState();
    _mulai();
  }

  Future<void> _mulai() async {
    final minimal = Future.delayed(const Duration(milliseconds: 2500));
    User? user;
    try {
      user = await AppSession.restore();
    } catch (_) {}
    await minimal;
    if (!mounted) return;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      transitionDuration: const Duration(milliseconds: 500),
      pageBuilder: (_, __, ___) =>
          user == null ? const LoginPage() : const MainNavigationPage(),
      transitionsBuilder: (_, a, __, child) =>
          FadeTransition(opacity: a, child: child),
    ));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final anim = CurvedAnimation(parent: _c, curve: Curves.easeOutBack);
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.gradient),
        child: Center(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _c, curve: Curves.easeIn),
            child: ScaleTransition(
              scale: Tween<double>(begin: .7, end: 1).animate(anim),
              child: const Column(mainAxisSize: MainAxisSize.min, children: [
                AppLogo(width: 300),
                SizedBox(height: 36),
                SizedBox(
                  width: 30,
                  height: 30,
                  child: CircularProgressIndicator(
                      strokeWidth: 3, color: AppColors.accent),
                ),
                SizedBox(height: 14),
                Text('Menyiapkan cucian bersihmu...',
                    style: TextStyle(color: Colors.white70, fontSize: 13)),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
