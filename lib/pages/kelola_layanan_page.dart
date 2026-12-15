import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../models/layanan.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// CRUD layanan + form dalam bottom sheet (mudah dijangkau jempol).
class KelolaLayananPage extends StatefulWidget {
  const KelolaLayananPage({super.key});
  @override
  State<KelolaLayananPage> createState() => _KelolaLayananPageState();
}

class _KelolaLayananPageState extends State<KelolaLayananPage> {
  String _q = '';
  List<Layanan> _list = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DatabaseHelper.instance.getLayanan(q: _q);
    if (mounted) setState(() => _list = r);
  }

  Future<void> _form([Layanan? l]) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _LayananForm(layanan: l),
    );
    if (ok == true) {
      _load();
      if (mounted) snack(context, l == null ? 'Layanan ditambahkan' : 'Layanan diperbarui');
    }
  }

  Future<void> _hapus(Layanan l) async {
    if (!await konfirmasi(context, 'Hapus layanan?', '${l.nama} akan dihapus (riwayat pesanan tetap aman).')) return;
    await DatabaseHelper.instance.deleteLayanan(l.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Layanan')),
      body: Column(children: [
        SearchField(
          hint: 'Cari layanan',
          onChanged: (v) {
            _q = v;
            _load();
          },
        ),
        Expanded(
          child: _list.isEmpty
              ? const EmptyState(Icons.local_laundry_service_rounded, 'Layanan tidak ditemukan.')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: _list.length,
                  itemBuilder: (_, i) {
                    final l = _list[i];
                    return Kartu(
                      onTap: () => _form(l),
                      child: Row(children: [
                        IconBadge(l.satuan == 'kg' ? Icons.local_laundry_service_rounded : Icons.dry_cleaning_rounded,
                            color: l.aktif ? AppColors.primary : AppColors.muted),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(l.nama, style: const TextStyle(fontWeight: FontWeight.w800)),
                            Text('${rupiah(l.harga)} / ${l.satuan}  -  ${l.estimasiHari} hari${l.aktif ? '' : '  (nonaktif)'}',
                                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                          ]),
                        ),
                        IconButton(
                          onPressed: () => _hapus(l),
                          icon: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
                        ),
                      ]),
                    );
                  },
                ),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _form(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
    );
  }
}

class _LayananForm extends StatefulWidget {
  final Layanan? layanan;
  const _LayananForm({this.layanan});
  @override
  State<_LayananForm> createState() => _LayananFormState();
}

class _LayananFormState extends State<_LayananForm> {
  final _form = GlobalKey<FormState>();
  late final _nama = TextEditingController(text: widget.layanan?.nama);
  late final _harga = TextEditingController(text: widget.layanan == null ? '' : '${widget.layanan!.harga}');
  late final _est = TextEditingController(text: '${widget.layanan?.estimasiHari ?? 2}');
  late String _satuan = widget.layanan?.satuan ?? 'kg';
  late bool _aktif = widget.layanan?.aktif ?? true;

  @override
  void dispose() {
    _nama.dispose();
    _harga.dispose();
    _est.dispose();
    super.dispose();
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    await DatabaseHelper.instance.simpanLayanan(Layanan(
      id: widget.layanan?.id,
      nama: _nama.text.trim(),
      satuan: _satuan,
      harga: int.parse(_harga.text),
      estimasiHari: int.parse(_est.text),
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
            Text(widget.layanan == null ? 'Tambah layanan' : 'Ubah layanan',
                style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            const SizedBox(height: 16),
            TextFormField(
              controller: _nama,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Nama layanan', prefixIcon: Icon(Icons.local_laundry_service_rounded)),
              validator: (v) => (v == null || v.trim().length < 3) ? 'Nama minimal 3 karakter' : null,
            ),
            const SizedBox(height: 12),
            Row(children: [
              for (final s in ['kg', 'pcs'])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(s == 'kg' ? 'Per kg' : 'Per pcs'),
                    selected: _satuan == s,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(color: _satuan == s ? Colors.white : AppColors.ink, fontWeight: FontWeight.w600),
                    onSelected: (_) => setState(() => _satuan = s),
                  ),
                ),
            ]),
            const SizedBox(height: 12),
            Row(children: [
              Expanded(
                flex: 3,
                child: TextFormField(
                  controller: _harga,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Harga harus > 0' : null,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _est,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(labelText: 'Hari'),
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0 ? 'Min 1' : null,
                ),
              ),
            ]),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _aktif,
              onChanged: (v) => setState(() => _aktif = v),
              title: const Text('Layanan aktif'),
            ),
            const SizedBox(height: 8),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: _simpan, child: const Text('Simpan'))),
          ]),
        ),
      ),
    );
  }
}
