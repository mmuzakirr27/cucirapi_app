import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../models/promo.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// CRUD promo: data inilah yang tampil di banner popup setelah login.
class KelolaPromoPage extends StatefulWidget {
  const KelolaPromoPage({super.key});
  @override
  State<KelolaPromoPage> createState() => _KelolaPromoPageState();
}

class _KelolaPromoPageState extends State<KelolaPromoPage> {
  List<Promo> _list = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DatabaseHelper.instance.getPromo();
    if (mounted) setState(() => _list = r);
  }

  Future<void> _form([Promo? p]) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PromoForm(promo: p),
    );
    if (ok == true) {
      _load();
      if (mounted) snack(context, p == null ? 'Promo ditambahkan' : 'Promo diperbarui');
    }
  }

  Future<void> _hapus(Promo p) async {
    if (!await konfirmasi(context, 'Hapus promo?', 'Promo ${p.kode} akan dihapus.')) return;
    await DatabaseHelper.instance.deletePromo(p.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Promo')),
      body: _list.isEmpty
          ? const EmptyState(Icons.local_offer_rounded, 'Belum ada promo.')
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 110),
              itemCount: _list.length,
              itemBuilder: (_, i) {
                final p = _list[i];
                final warna = p.berlaku ? AppColors.primary : AppColors.muted;
                return Kartu(
                  onTap: () => _form(p),
                  child: Row(children: [
                    IconBadge(Icons.local_offer_rounded, color: warna),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text('${p.judul}  -  ${p.diskonPersen}%', style: const TextStyle(fontWeight: FontWeight.w800)),
                        Text('Kode ${p.kode}${p.berlakuSampai == null ? '' : '  -  s/d ${tanggal(p.berlakuSampai!, jam: false)}'}',
                            style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                        Text(p.berlaku ? 'Tampil di popup' : 'Tidak aktif / kedaluwarsa',
                            style: TextStyle(color: warna, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                    IconButton(
                      onPressed: () => _hapus(p),
                      icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                    ),
                  ]),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
    );
  }
}

class _PromoForm extends StatefulWidget {
  final Promo? promo;
  const _PromoForm({this.promo});
  @override
  State<_PromoForm> createState() => _PromoFormState();
}

class _PromoFormState extends State<_PromoForm> {
  final _form = GlobalKey<FormState>();
  late final _judul = TextEditingController(text: widget.promo?.judul);
  late final _desk = TextEditingController(text: widget.promo?.deskripsi);
  late final _kode = TextEditingController(text: widget.promo?.kode);
  late final _diskon = TextEditingController(text: '${widget.promo?.diskonPersen ?? 10}');
  late String? _sampai = widget.promo?.berlakuSampai;
  late bool _aktif = widget.promo?.aktif ?? true;

  @override
  void dispose() {
    for (final c in [_judul, _desk, _kode, _diskon]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final now = DateTime.now();
    final d = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(_sampai ?? '') ?? now.add(const Duration(days: 30)),
      firstDate: now.subtract(const Duration(days: 1)),
      lastDate: now.add(const Duration(days: 730)),
    );
    if (d != null) setState(() => _sampai = ymd(d));
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    final db = DatabaseHelper.instance;
    if (await db.kodePromoAda(_kode.text, exceptId: widget.promo?.id)) {
      if (mounted) snack(context, 'Kode promo sudah dipakai', error: true);
      return;
    }
    await db.simpanPromo(Promo(
      id: widget.promo?.id,
      judul: _judul.text.trim(),
      deskripsi: _desk.text.trim(),
      kode: _kode.text.trim().toUpperCase(),
      diskonPersen: int.parse(_diskon.text),
      berlakuSampai: _sampai,
      aktif: _aktif,
    ));
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(20, 0, 20, MediaQuery.of(context).viewInsets.bottom + 20),
      child: Form(
        key: _form,
        child: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(widget.promo == null ? 'Tambah promo' : 'Ubah promo',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _judul,
              decoration: const InputDecoration(labelText: 'Judul promo'),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Judul minimal 3 karakter' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _desk,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Deskripsi singkat'),
            ),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _kode,
                  textCapitalization: TextCapitalization.characters,
                  decoration: const InputDecoration(labelText: 'Kode'),
                  validator: (v) => RegExp(r'^[a-zA-Z0-9]{4,15}$').hasMatch((v ?? '').trim()) ? null : '4-15 huruf/angka',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _diskon,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Diskon %'),
                  validator: (v) {
                    final n = int.tryParse(v ?? '') ?? 0;
                    return (n < 1 || n > 90) ? '1-90' : null;
                  },
                ),
              ),
            ]),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _pilihTanggal,
              icon: const Icon(Icons.event_rounded),
              label: Text(_sampai == null ? 'Berlaku sampai (opsional)' : 'Berlaku sampai ${tanggal(_sampai!, jam: false)}'),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
              title: const Text('Promo aktif'),
            ),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _simpan, child: const Text('Simpan'))),
          ]),
        ),
      ),
    );
  }
}
