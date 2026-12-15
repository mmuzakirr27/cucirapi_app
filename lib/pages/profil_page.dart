import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../helpers/session_helper.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/promo_popup.dart';
import 'login_page.dart';

class ProfilPage extends StatelessWidget {
  final User user;
  final VoidCallback onChanged;
  const ProfilPage({super.key, required this.user, required this.onChanged});

  Future<void> _foto(BuildContext context) async {
    final f = await pilihFoto(context);
    if (f == null) return;
    await DatabaseHelper.instance.updateProfil(user.id!, fotoPath: f);
    await AppSession.refresh();
    onChanged();
  }

  Future<void> _keluar(BuildContext context) async {
    if (!await konfirmasi(
        context, 'Keluar?', 'Kamu harus login lagi untuk masuk.',
        aksi: 'Keluar')) {
      return;
    }
    await AppSession.clear();
    if (!context.mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => const LoginPage()), (_) => false);
  }

  void _sheet(BuildContext context, Widget w) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        builder: (_) => w,
      );

  @override
  Widget build(BuildContext context) {
    Widget menu(IconData i, String t, VoidCallback f,
            {Color c = AppColors.primary}) =>
        Kartu(
          onTap: f,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(children: [
            IconBadge(i, color: c, size: 40),
            const SizedBox(width: 14),
            Expanded(
                child: Text(t,
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: c == AppColors.danger ? c : AppColors.ink))),
            const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
          ]),
        );

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Kartu(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            GestureDetector(
              onTap: () => _foto(context),
              child: Stack(children: [
                Avatar(nama: user.nama, foto: user.fotoPath, radius: 46),
                const Positioned(
                  right: 0,
                  bottom: 0,
                  child: CircleAvatar(
                    radius: 15,
                    backgroundColor: AppColors.primary,
                    child: Icon(Icons.camera_alt_rounded,
                        size: 15, color: Colors.white),
                  ),
                ),
              ]),
            ),
            const SizedBox(height: 12),
            Text(user.nama,
                style:
                    const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            Text('@${user.username}  -  ${user.labelRole}',
                style: const TextStyle(color: AppColors.muted)),
            if (user.noHp.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(user.noHp, style: const TextStyle(color: AppColors.muted)),
            ],
            if (user.isPelanggan) ...[
              const SizedBox(height: 10),
              Chip(
                avatar: const Icon(Icons.stars_rounded,
                    color: AppColors.warn, size: 18),
                label: Text('${user.poin} Poin Loyalitas',
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 4),
        menu(Icons.edit_rounded, 'Ubah data profil',
            () => _sheet(context, _ProfilForm(user: user, onSaved: onChanged))),
        menu(Icons.lock_reset_rounded, 'Ganti password',
            () => _sheet(context, _PasswordForm(user: user))),
        menu(Icons.local_offer_rounded, 'Lihat promo',
            () => PromoPopup.tampil(context)),
        menu(Icons.logout_rounded, 'Keluar', () => _keluar(context),
            c: AppColors.danger),
      ]),
    );
  }
}

class _ProfilForm extends StatefulWidget {
  final User user;
  final VoidCallback onSaved;
  const _ProfilForm({required this.user, required this.onSaved});
  @override
  State<_ProfilForm> createState() => _ProfilFormState();
}

class _ProfilFormState extends State<_ProfilForm> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.user.nama);
  late final _hp = TextEditingController(text: widget.user.noHp);
  late final _alamat = TextEditingController(text: widget.user.alamat);

  @override
  void dispose() {
    _nama.dispose();
    _hp.dispose();
    _alamat.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    await DatabaseHelper.instance.updateProfil(widget.user.id!,
        nama: _nama.text.trim(),
        noHp: _hp.text.trim(),
        alamat: _alamat.text.trim());
    await AppSession.refresh();
    widget.onSaved();
    if (mounted) {
      Navigator.pop(context);
      snack(context, 'Profil diperbarui');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ubah data profil',
                    style:
                        TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _nama,
                  decoration: const InputDecoration(
                      labelText: 'Nama',
                      prefixIcon: Icon(Icons.person_rounded)),
                  validator: (v) => (v == null || v.trim().length < 3)
                      ? 'Nama minimal 3 karakter'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _hp,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                      labelText: 'Nomor HP',
                      prefixIcon: Icon(Icons.phone_rounded)),
                  validator: (v) =>
                      RegExp(r'^[0-9+]{9,15}$').hasMatch((v ?? '').trim())
                          ? null
                          : 'Nomor HP 9-15 digit',
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _alamat,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Alamat',
                      prefixIcon: Icon(Icons.place_rounded)),
                ),
                const SizedBox(height: 18),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: _simpan, child: const Text('Simpan'))),
              ]),
        ),
      ),
    );
  }
}

class _PasswordForm extends StatefulWidget {
  final User user;
  const _PasswordForm({required this.user});
  @override
  State<_PasswordForm> createState() => _PasswordFormState();
}

class _PasswordFormState extends State<_PasswordForm> {
  final _form = GlobalKey<FormState>();
  final _lama = TextEditingController();
  final _baru = TextEditingController();
  final _baru2 = TextEditingController();

  @override
  void dispose() {
    _lama.dispose();
    _baru.dispose();
    _baru2.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    final ok = await DatabaseHelper.instance
        .ubahPassword(widget.user.id!, _lama.text, _baru.text);
    if (!mounted) return;
    if (!ok) {
      snack(context, 'Password lama salah', error: true);
      return;
    }
    Navigator.pop(context);
    snack(context, 'Password berhasil diganti');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Ganti password',
                    style:
                        TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _lama,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Password lama',
                      prefixIcon: Icon(Icons.lock_outline_rounded)),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _baru,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Password baru',
                      prefixIcon: Icon(Icons.lock_rounded)),
                  validator: (v) =>
                      (v == null || v.length < 6) ? 'Minimal 6 karakter' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _baru2,
                  obscureText: true,
                  decoration: const InputDecoration(
                      labelText: 'Ulangi password baru',
                      prefixIcon: Icon(Icons.lock_rounded)),
                  validator: (v) =>
                      v != _baru.text ? 'Password tidak sama' : null,
                ),
                const SizedBox(height: 18),
                SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                        onPressed: _simpan, child: const Text('Simpan'))),
              ]),
        ),
      ),
    );
  }
}
