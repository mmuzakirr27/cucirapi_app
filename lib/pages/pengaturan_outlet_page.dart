import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../helpers/pdf_helper.dart';
import '../models/outlet.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Pengaturan profil & tarif outlet (nama, alamat, no WA toko, ongkir antar jemput).
class PengaturanOutletPage extends StatefulWidget {
  const PengaturanOutletPage({super.key});

  @override
  State<PengaturanOutletPage> createState() => _PengaturanOutletPageState();
}

class _PengaturanOutletPageState extends State<PengaturanOutletPage> {
  final _form = GlobalKey<FormState>();
  final _nama = TextEditingController();
  final _alamat = TextEditingController();
  final _noWa = TextEditingController();
  final _ongkir = TextEditingController();

  bool _loading = true;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _nama.dispose();
    _alamat.dispose();
    _noWa.dispose();
    _ongkir.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final outlet = await DatabaseHelper.instance.getPengaturanOutlet();
    if (!mounted) return;
    _nama.text = outlet.nama;
    _alamat.text = outlet.alamat;
    _noWa.text = outlet.noWa;
    _ongkir.text = '${outlet.ongkir}';
    setState(() => _loading = false);
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final outlet = Outlet(
        nama: _nama.text.trim(),
        alamat: _alamat.text.trim(),
        noWa: _noWa.text.trim(),
        ongkir: int.tryParse(_ongkir.text.trim()) ?? 0,
      );
      await DatabaseHelper.instance.simpanPengaturanOutlet(outlet);
      if (!mounted) return;
      setState(() {});
      snack(context, 'Pengaturan outlet berhasil disimpan');
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ongkirVal = int.tryParse(_ongkir.text.trim()) ?? 0;
    final waFormatted = PdfHelper.formatNomorWa(_noWa.text);

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan Outlet')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Form(
              key: _form,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Kartu(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(Icons.storefront_rounded, size: 46),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _nama.text.trim().isEmpty
                                    ? 'Cucirapi Laundry'
                                    : _nama.text.trim(),
                                style: const TextStyle(
                                    fontSize: 17, fontWeight: FontWeight.w800),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _alamat.text.trim().isEmpty
                                    ? 'Alamat belum diisi'
                                    : _alamat.text.trim(),
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 13),
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 8,
                                runSpacing: 4,
                                children: [
                                  Text(
                                    'WA: ${waFormatted.isEmpty ? '-' : waFormatted}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.primary),
                                  ),
                                  Text(
                                    '•  Ongkir: ${rupiah(ongkirVal)}',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.ok),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  judulSeksi('Informasi & Tarif Outlet'),
                  TextFormField(
                    controller: _nama,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Nama Outlet',
                      prefixIcon: Icon(Icons.store_rounded),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) => (v == null || v.trim().length < 3)
                        ? 'Nama outlet minimal 3 karakter'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _alamat,
                    maxLines: 2,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Alamat Outlet',
                      prefixIcon: Icon(Icons.place_rounded),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) => (v == null || v.trim().length < 3)
                        ? 'Alamat outlet wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _noWa,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      labelText: 'Nomor WA Toko',
                      hintText: 'Contoh: 081234567890',
                      prefixIcon: Icon(Icons.chat_rounded),
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) =>
                        RegExp(r'^[0-9+]{9,15}$').hasMatch((v ?? '').trim())
                            ? null
                            : 'Nomor WA harus 9-15 digit',
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _ongkir,
                    keyboardType: TextInputType.number,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    decoration: const InputDecoration(
                      labelText: 'Ongkir Antar Jemput (Rp)',
                      prefixIcon: Icon(Icons.delivery_dining_rounded),
                      prefixText: 'Rp ',
                    ),
                    onChanged: (_) => setState(() {}),
                    validator: (v) {
                      final n = int.tryParse((v ?? '').trim());
                      if (n == null || n < 0) return 'Ongkir tidak valid';
                      return null;
                    },
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Nama, alamat, dan nomor WA toko akan tampil di struk PDF/WhatsApp. Tarif ongkir diterapkan otomatis pada pesanan Antar Jemput baru.',
                    style: TextStyle(color: AppColors.muted, fontSize: 12.5),
                  ),
                  const SizedBox(height: 22),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: _saving ? null : _simpan,
                      icon: _saving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2.2, color: Colors.white),
                            )
                          : const Icon(Icons.save_rounded),
                      label: const Text('Simpan Pengaturan'),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
