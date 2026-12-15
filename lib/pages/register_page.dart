import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../widgets/common.dart';

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});
  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _hp = TextEditingController();
  final _alamat = TextEditingController();
  final _user = TextEditingController();
  final _pass = TextEditingController();
  final _pass2 = TextEditingController();
  bool _hide = true, _loading = false;

  @override
  void dispose() {
    for (final c in [_nama, _hp, _alamat, _user, _pass, _pass2]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final db = DatabaseHelper.instance;
      if (await db.usernameAda(_user.text)) {
        if (mounted) snack(context, 'Username sudah dipakai, coba yang lain', error: true);
        return;
      }
      await db.daftarPelanggan(
        nama: _nama.text,
        noHp: _hp.text,
        alamat: _alamat.text,
        username: _user.text,
        password: _pass.text,
      );
      if (!mounted) return;
      snack(context, 'Akun berhasil dibuat, silakan masuk');
      Navigator.pop(context, _user.text.trim().toLowerCase());
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Buat Akun Pelanggan')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: Form(
            key: _form,
            child: ListView(padding: const EdgeInsets.all(20), children: [
              const IconBadge(Icons.person_add_alt_1_rounded, size: 60),
              const SizedBox(height: 14),
              const Text('Daftar dalam hitungan detik, lalu pesan laundry kapan saja.'),
              const SizedBox(height: 20),
              TextFormField(
                controller: _nama,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Nama lengkap', prefixIcon: Icon(Icons.person_rounded)),
                validator: (v) => (v == null || v.trim().length < 3) ? 'Nama minimal 3 karakter' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _hp,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Nomor HP', prefixIcon: Icon(Icons.phone_rounded)),
                validator: (v) => RegExp(r'^[0-9+]{9,15}$').hasMatch((v ?? '').trim())
                    ? null
                    : 'Nomor HP 9-15 digit',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _alamat,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Alamat', prefixIcon: Icon(Icons.place_rounded)),
                validator: (v) => (v == null || v.trim().length < 5) ? 'Alamat wajib diisi' : null,
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _user,
                decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.alternate_email_rounded)),
                validator: (v) => RegExp(r'^[a-zA-Z0-9_.]{4,20}$').hasMatch((v ?? '').trim())
                    ? null
                    : '4-20 karakter: huruf, angka, _ atau .',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: _pass,
                obscureText: _hide,
                decoration: InputDecoration(
                  labelText: 'Password',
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
                decoration: const InputDecoration(labelText: 'Ulangi password', prefixIcon: Icon(Icons.lock_outline_rounded)),
                validator: (v) => v != _pass.text ? 'Password tidak sama' : null,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: _loading ? null : _simpan,
                child: _loading
                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white))
                    : const Text('Daftar'),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
