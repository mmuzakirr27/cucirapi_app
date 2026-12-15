import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../helpers/database_helper.dart';
import '../models/karyawan.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class FormKaryawanPage extends StatefulWidget {
  final Karyawan? karyawan;
  const FormKaryawanPage({super.key, this.karyawan});
  @override
  State<FormKaryawanPage> createState() => _FormKaryawanPageState();
}

class _FormKaryawanPageState extends State<FormKaryawanPage> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.karyawan?.nama);
  late final _jabatan = TextEditingController(text: widget.karyawan?.jabatan);
  late final _hp = TextEditingController(text: widget.karyawan?.noHp);
  late final _alamat = TextEditingController(text: widget.karyawan?.alamat);
  late final _gaji = TextEditingController(
      text: widget.karyawan == null ? '' : '${widget.karyawan!.gaji}');
  late final _user = TextEditingController(text: widget.karyawan?.username);
  final _pass = TextEditingController();
  late bool _aktif = widget.karyawan?.aktif ?? true;
  String? _foto;
  bool _saving = false, _hide = true;

  bool get _edit => widget.karyawan != null;

  @override
  void initState() {
    super.initState();
    _foto = widget.karyawan?.fotoPath;
  }

  @override
  void dispose() {
    for (final c in [_nama, _jabatan, _hp, _alamat, _gaji, _user, _pass]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final db = DatabaseHelper.instance;
      final k = Karyawan(
        id: widget.karyawan?.id,
        userId: widget.karyawan?.userId,
        nama: _nama.text.trim(),
        jabatan: _jabatan.text.trim(),
        noHp: _hp.text.trim(),
        alamat: _alamat.text.trim(),
        gaji: int.tryParse(_gaji.text) ?? 0,
        username: _user.text.trim().toLowerCase(),
        aktif: _aktif,
        fotoPath: _foto,
      );
      if (_edit) {
        await db.updateKaryawan(k,
            passwordBaru: _pass.text.isEmpty ? null : _pass.text);
      } else {
        if (await db.usernameAda(k.username)) {
          if (mounted) snack(context, 'Username sudah dipakai', error: true);
          return;
        }
        await db.insertKaryawan(k, _pass.text);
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
      appBar: AppBar(title: Text(_edit ? 'Ubah Karyawan' : 'Tambah Karyawan')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(20), children: [
          Center(
            child: GestureDetector(
              onTap: () async {
                final f = await pilihFoto(context);
                if (f != null) setState(() => _foto = f);
              },
              child: Stack(children: [
                Avatar(nama: _nama.text, foto: _foto, radius: 48),
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 16,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.camera_alt_rounded,
                        size: 16, color: Colors.white),
                  ),
                ),
              ]),
            ),
          ),
          const SizedBox(height: 22),
          TextFormField(
            controller: _nama,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                labelText: 'Nama lengkap',
                prefixIcon: Icon(Icons.person_rounded)),
            validator: (v) => (v == null || v.trim().length < 3)
                ? 'Nama minimal 3 karakter'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _jabatan,
            decoration: const InputDecoration(
                labelText: 'Jabatan', prefixIcon: Icon(Icons.work_rounded)),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Jabatan wajib diisi' : null,
          ),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [
            for (final j in ['Kasir', 'Operator Cuci', 'Setrika', 'Kurir'])
              ActionChip(
                  label: Text(j),
                  onPressed: () => setState(() => _jabatan.text = j)),
          ]),
          const SizedBox(height: 14),
          TextFormField(
            controller: _hp,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(
                labelText: 'Nomor HP', prefixIcon: Icon(Icons.phone_rounded)),
            validator: (v) =>
                RegExp(r'^[0-9+]{9,15}$').hasMatch((v ?? '').trim())
                    ? null
                    : 'Nomor HP 9-15 digit',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _alamat,
            maxLines: 2,
            decoration: const InputDecoration(
                labelText: 'Alamat', prefixIcon: Icon(Icons.place_rounded)),
            validator: (v) => (v == null || v.trim().length < 5)
                ? 'Alamat wajib diisi'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _gaji,
            keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(
                labelText: 'Gaji per bulan (Rp)',
                prefixIcon: Icon(Icons.payments_rounded)),
            validator: (v) {
              final n = int.tryParse(v ?? '');
              if (n == null) return 'Gaji wajib diisi (angka)';
              if (n < 0) return 'Gaji tidak boleh negatif';
              return null;
            },
          ),
          const SizedBox(height: 22),
          const Text('Akun login',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 10),
          TextFormField(
            controller: _user,
            enabled: !_edit,
            decoration: const InputDecoration(
                labelText: 'Username',
                prefixIcon: Icon(Icons.alternate_email_rounded)),
            validator: (v) =>
                RegExp(r'^[a-zA-Z0-9_.]{4,20}$').hasMatch((v ?? '').trim())
                    ? null
                    : '4-20 karakter: huruf, angka, _ atau .',
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: _pass,
            obscureText: _hide,
            decoration: InputDecoration(
              labelText: _edit
                  ? 'Password baru (kosongkan jika tidak diganti)'
                  : 'Password',
              prefixIcon: const Icon(Icons.lock_rounded),
              suffixIcon: IconButton(
                onPressed: () => setState(() => _hide = !_hide),
                icon: Icon(_hide
                    ? Icons.visibility_rounded
                    : Icons.visibility_off_rounded),
              ),
            ),
            validator: (v) {
              if (_edit && (v == null || v.isEmpty)) return null;
              return (v == null || v.length < 6)
                  ? 'Password minimal 6 karakter'
                  : null;
            },
          ),
          const SizedBox(height: 8),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            value: _aktif,
            onChanged: (v) => setState(() => _aktif = v),
            title: const Text('Karyawan aktif',
                style: TextStyle(fontWeight: FontWeight.w600)),
          ),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: _saving ? null : _simpan,
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                        strokeWidth: 2.4, color: Colors.white))
                : Text(_edit ? 'Simpan perubahan' : 'Tambah karyawan'),
          ),
          const SizedBox(height: 20),
        ]),
      ),
    );
  }
}
