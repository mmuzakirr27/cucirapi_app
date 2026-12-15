import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../models/user.dart';
import '../widgets/common.dart';

class FormPelangganPage extends StatefulWidget {
  final User? pelanggan;
  const FormPelangganPage({super.key, this.pelanggan});
  @override
  State<FormPelangganPage> createState() => _FormPelangganPageState();
}

class _FormPelangganPageState extends State<FormPelangganPage> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.pelanggan?.nama);
  late final _hp = TextEditingController(text: widget.pelanggan?.noHp);
  late final _alamat = TextEditingController(text: widget.pelanggan?.alamat);
  late final _user = TextEditingController(text: widget.pelanggan?.username);
  final _pass = TextEditingController();
  bool _saving = false;

  bool get _edit => widget.pelanggan != null;

  @override
  void dispose() {
    for (final c in [_nama, _hp, _alamat, _user, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = DatabaseHelper.instance;
      if (_edit) {
        final u = widget.pelanggan!;
        await db.updatePelanggan(
          User(id: u.id, username: u.username, nama: _nama.text.trim(), noHp: _hp.text.trim(), alamat: _alamat.text.trim(), role: 'pelanggan'),
          passwordBaru: _pass.text.isEmpty ? null : _pass.text,
        );
      } else {
        if (await db.usernameAda(_user.text)) {
          if (mounted) snack(context, 'Username sudah dipakai', error: true);
          return;
        }
        await db.daftarPelanggan(
            nama: _nama.text, noHp: _hp.text, alamat: _alamat.text, username: _user.text, password: _pass.text);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(_edit ? 'Ubah Pelanggan' : 'Tambah Pelanggan')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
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
            validator: (v) => RegExp(r'^[0-9+]{9,15}$').hasMatch((v ?? '').trim()) ? null : 'Nomor HP 9-15 digit',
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
            enabled: !_edit,
            decoration: const InputDecoration(labelText: 'Username', prefixIcon: Icon(Icons.alternate_email_rounded)),
            validator: (v) => RegExp(r'^[a-zA-Z0-9_.]{4,20}$').hasMatch((v ?? '').trim())
                ? null
                : '4-20 karakter: huruf, angka, _ atau .',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _pass,
            obscureText: true,
            decoration: InputDecoration(
              labelText: _edit ? 'Password baru (opsional)' : 'Password',
              prefixIcon: const Icon(Icons.lock_rounded),
            ),
            validator: (v) {
              if (_edit && (v == null || v.isEmpty)) return null;
              return (v == null || v.length < 6) ? 'Password minimal 6 karakter' : null;
            },
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _saving ? null : _simpan,
            child: Text(_edit ? 'Simpan perubahan' : 'Tambah pelanggan'),
          ),
        ]),
      ),
    );
  }
}
