import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../widgets/common.dart';

/// Ganti password dari halaman login: verifikasi username + nomor HP terdaftar.
class ResetPasswordPage extends StatefulWidget {
  const ResetPasswordPage({super.key});
  @override
  State<ResetPasswordPage> createState() => _ResetPasswordPageState();
}

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _form = GlobalKey<FormState>();
  final _user = TextEditingController();
  final _hp = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _hide = true, _loading = false;

  @override
  void dispose() {
    for (final c in [_user, _hp, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final ok = await DatabaseHelper.instance.resetPassword(_user.text, _hp.text, _pass.text);
      if (!mounted) return;
      if (!ok) {
        snack(context, 'Username dan nomor HP tidak cocok', error: true);
        return;
      }
      snack(context, 'Password berhasil diganti, silakan masuk');
      Navigator.pop(context);
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ganti Password')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(20), children: [
              const IconBadge(Icons.lock_reset_rounded, size: 60),
              const SizedBox(height: 14),
              const Text('Verifikasi dengan username dan nomor HP yang kamu daftarkan, lalu buat password baru.'),
              const SizedBox(height: 20),
              TextFormField(
                controller: _user,
                decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.alternate_email_rounded)),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Username wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _hp,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor HP terdaftar', prefixIcon: Icon(Icons.phone_rounded)),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Nomor HP wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                decoration: InputDecoration(
                  labelText: 'Password baru',
                  prefixIcon: const Icon(Icons.lock_rounded),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _hide = !_hide),
                    icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded),
                  ),
                ),
                validator: (v) => (v == null || v.length < 6) ? 'Password minimal 6 karakter' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass2,
                obscureText: _hide,
                decoration: const InputDecoration(labelText: 'Ulangi password baru', prefixIcon: Icon(Icons.lock_outline_rounded)),
                validator: (v) => v != _pass.text ? 'Password tidak sama' : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading ? null : _simpan,
                child: _loading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('Simpan password baru'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
