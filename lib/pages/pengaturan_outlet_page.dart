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

  List<Outlet> _outlets = [];
  Outlet _selected = const Outlet();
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

  void _isiForm(Outlet o) {
    _selected = o;
    _nama.text = o.nama;
    _alamat.text = o.alamat;
    _noWa.text = o.noWa;
    _ongkir.text = '${o.ongkir}';
  }

  Future<void> _load() async {
    final outlets = await DatabaseHelper.instance.getOutlets();
    final aktif = await DatabaseHelper.instance.getPengaturanOutlet();
    if (!mounted) return;
    _outlets = outlets.isEmpty ? [aktif] : outlets;
    _isiForm(aktif);
    setState(() => _loading = false);
  }

  Future<void> _pilihOutlet(Outlet o) async {
    await DatabaseHelper.instance.pilihOutletAktif(o.id);
    await _load();
    if (mounted) snack(context, '${o.nama} diaktifkan');
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final outlet = Outlet(
        id: _selected.id,
        nama: _nama.text.trim(),
        alamat: _alamat.text.trim(),
        noWa: _noWa.text.trim(),
        ongkir: int.tryParse(_ongkir.text.trim()) ?? 0,
        aktif: true,
      );
      await DatabaseHelper.instance.simpanPengaturanOutlet(outlet);
      await _load();
      if (!mounted) return;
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
                  if (_outlets.length > 1) ...[
                    judulSeksi('Pilih Outlet Aktif (${_outlets.length})'),
                    for (final o in _outlets)
                      Kartu(
                        onTap: () => _pilihOutlet(o),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        child: Row(children: [
                          IconBadge(
                            o.id == _selected.id
                                ? Icons.check_circle_rounded
                                : Icons.store_rounded,
                            color: o.id == _selected.id
                                ? AppColors.ok
                                : AppColors.muted,
                            size: 40,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(o.nama,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                Text(
                                    '${o.alamat}  •  Ongkir ${rupiah(o.ongkir)}',
                                    style: const TextStyle(
                                        color: AppColors.muted, fontSize: 12)),
                              ],
                            ),
                          ),
                          if (o.id == _selected.id)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppColors.ok.withValues(alpha: .12),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Text('Aktif',
                                  style: TextStyle(
                                      color: AppColors.ok,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700)),
                            ),
                        ]),
                      ),
                    const SizedBox(height: 4),
                  ],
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
