import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../helpers/session_helper.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'main_navigation_page.dart';
import 'register_page.dart';
import 'reset_password_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  bool _hide = true, _loading = false;

  @override
  void dispose() {
    _user.dispose();
    _pass.dispose();
    super.dispose();
  }

  Future<void> _masuk() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final u = await DatabaseHelper.instance.login(_user.text, _pass.text);
      if (!mounted) return;
      if (u == null) {
        snack(context, 'Username atau password salah', error: true);
        return;
      }
      await AppSession.save(u);
      if (!mounted) return;
      Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const MainNavigationPage()), (_) => false);
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _daftar() async {
    final username = await Navigator.push<String>(
        context, MaterialPageRoute(builder: (_) => const RegisterPage()));
    if (username != null) {
      _user.text = username;
      _pass.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        child: Column(children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 56, 24, 60),
            decoration: const BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(44)),
            ),
            child: const Column(children: [
              AppLogo(width: 270),
              SizedBox(height: 14),
              Text('Cucian beres, hidup lebih ringan',
                  style: TextStyle(color: Colors.white70, fontSize: 14)),
            ]),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Form(
                  key: _form,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Selamat datang',
                        style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800, color: AppColors.ink)),
                    const SizedBox(height: 4),
                    const Text('Masuk untuk mengelola dan memantau cucianmu',
                        style: TextStyle(color: AppColors.muted)),
                    const SizedBox(height: 22),
                    TextFormField(
                      controller: _user,
                      textInputAction: TextInputAction.next,
                      decoration: const InputDecoration(
                          labelText: 'Username', prefixIcon: Icon(Icons.alternate_email_rounded)),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Username wajib diisi' : null,
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: _pass,
                      obscureText: _hide,
                      onFieldSubmitted: (_) => _masuk(),
                      decoration: InputDecoration(
                        labelText: 'Password',
                        prefixIcon: const Icon(Icons.lock_rounded),
                        suffixIcon: IconButton(
                          onPressed: () => setState(() => _hide = !_hide),
                          icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                        ),
                      ),
                      validator: (v) =>
                          (v == null || v.isEmpty) ? 'Password wajib diisi' : null,
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () => Navigator.push(context,
                            MaterialPageRoute(builder: (_) => const ResetPasswordPage())),
                        child: const Text('Lupa / ganti password?'),
                      ),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _loading ? null : _masuk,
                        child: _loading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                            : const Text('Masuk'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _daftar,
                        icon: const Icon(Icons.person_add_alt_1_rounded),
                        label: const Text('Buat akun pelanggan'),
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Center(
                      child: Text('Akun demo admin: admin / admin123',
                          style: TextStyle(color: AppColors.muted, fontSize: 12)),
                    ),
                  ]),
                ),
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
