import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../models/karyawan.dart';
import '../models/pengeluaran.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class KelolaPengeluaranPage extends StatefulWidget {
  const KelolaPengeluaranPage({super.key});
  @override
  State<KelolaPengeluaranPage> createState() => _KelolaPengeluaranPageState();
}

class _KelolaPengeluaranPageState extends State<KelolaPengeluaranPage> {
  String _q = '';
  String? _kategori;
  List<Pengeluaran> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DatabaseHelper.instance.getPengeluaran(
      q: _q,
      kategori: _kategori,
    );
    if (!mounted) return;
    setState(() {
      _list = r;
      _loading = false;
    });
  }

  int get _total => _list.fold(0, (s, e) => s + e.nominal);

  IconData _ikon(String k) {
    switch (k) {
      case 'Detergen & Pewangi':
        return Icons.local_laundry_service_rounded;
      case 'Listrik & Air':
        return Icons.bolt_rounded;
      case 'Gaji Karyawan':
        return Icons.badge_rounded;
      case 'Operasional':
        return Icons.store_rounded;
      default:
        return Icons.receipt_long_rounded;
    }
  }

  Future<void> _form([Pengeluaran? p]) async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _PengeluaranForm(pengeluaran: p),
    );
    if (ok == true) {
      _load();
      if (mounted) {
        snack(context,
            p == null ? 'Pengeluaran ditambahkan' : 'Pengeluaran diperbarui');
      }
    }
  }

  Future<void> _hapus(Pengeluaran p) async {
    if (!await konfirmasi(context, 'Hapus pengeluaran?',
        '${p.judul} (${rupiah(p.nominal)}) akan dihapus.')) {
      return;
    }
    await DatabaseHelper.instance.deletePengeluaran(p.id!);
    _load();
    if (mounted) snack(context, 'Pengeluaran dihapus');
  }

  Future<void> _tarikGaji() async {
    final now = DateTime.now();
    final karyawan = await DatabaseHelper.instance.getKaryawan();
    final aktif = karyawan.where((k) => k.aktif && k.gaji > 0).toList();
    if (!mounted) return;

    if (aktif.isEmpty) {
      snack(context, 'Tidak ada karyawan aktif dengan nominal gaji > 0',
          error: true);
      return;
    }

    final totalGaji = aktif.fold<int>(0, (s, k) => s + k.gaji);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text('Tarik Gaji Karyawan?'),
        content: Text(
          'Akan mencatat gaji ${aktif.length} karyawan aktif untuk bulan '
          '${two(now.month)}/${now.year} senilai total${rupiah(totalGaji)}.\n\n'
          'Karyawan yang gajinya sudah ditarik bulan ini tidak akan didobel.',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal')),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Tarik Gaji'),
          ),
        ],
      ),
    );
    if (ok != true) return;

    final jml = await DatabaseHelper.instance.tarikGajiKaryawan(now);
    _load();
    if (!mounted) return;
    if (jml == 0) {
      snack(
          context, 'Gaji semua karyawan aktif bulan ini sudah pernah ditarik');
    } else {
      snack(context, 'Berhasil menarik gaji $jml karyawan ke pengeluaran');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengeluaran'),
        actions: [
          IconButton(
            onPressed: _tarikGaji,
            icon: const Icon(Icons.payments_rounded),
            tooltip: 'Tarik gaji karyawan bulan ini',
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(children: [
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Total Pengeluaran (filter)',
                          style:
                              TextStyle(color: Colors.white70, fontSize: 12.5)),
                      const SizedBox(height: 4),
                      Text(rupiah(_total),
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 24,
                              fontWeight: FontWeight.w800)),
                    ]),
              ),
              FilledButton.tonalIcon(
                onPressed: _tarikGaji,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 42),
                ),
                icon: const Icon(Icons.badge_rounded, size: 18),
                label: const Text('Tarik Gaji', style: TextStyle(fontSize: 13)),
              ),
            ]),
          ),
        ),
        SearchField(
          hint: 'Cari judul, catatan, nama karyawan',
          onChanged: (v) {
            _q = v;
            _load();
          },
        ),
        SizedBox(
          height: 44,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  showCheckmark: false,
                  label: const Text('Semua'),
                  selected: _kategori == null,
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(
                    color: _kategori == null ? Colors.white : AppColors.ink,
                    fontWeight: FontWeight.w700,
                  ),
                  onSelected: (_) {
                    setState(() => _kategori = null);
                    _load();
                  },
                ),
              ),
              for (final k in kategoriPengeluaranList)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    showCheckmark: false,
                    label: Text(k),
                    selected: _kategori == k,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: _kategori == k ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700,
                    ),
                    onSelected: (_) {
                      setState(() => _kategori = k);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _list.isEmpty
                  ? const EmptyState(Icons.money_off_rounded,
                      'Belum ada catatan pengeluaran.\nKetuk "Tambah" atau "Tarik Gaji".')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 110),
                      itemCount: _list.length,
                      itemBuilder: (_, i) {
                        final p = _list[i];
                        return Kartu(
                          onTap: () => _form(p),
                          child: Row(children: [
                            IconBadge(_ikon(p.kategori),
                                color: AppColors.danger),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(p.judul,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text(
                                      '${p.kategori}  •${tanggal(p.tanggal, jam: false)}'
                                      '${p.karyawanNama != null ? '  •  ${p.karyawanNama}' : ''}',
                                      style: const TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12.5),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(rupiah(p.nominal),
                                        style: const TextStyle(
                                            color: AppColors.danger,
                                            fontWeight: FontWeight.w800,
                                            fontSize: 14)),
                                  ]),
                            ),
                            IconButton(
                              onPressed: () => _hapus(p),
                              icon: const Icon(Icons.delete_outline_rounded,
                                  color: AppColors.danger),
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

class _PengeluaranForm extends StatefulWidget {
  final Pengeluaran? pengeluaran;
  const _PengeluaranForm({this.pengeluaran});
  @override
  State<_PengeluaranForm> createState() => _PengeluaranFormState();
}

class _PengeluaranFormState extends State<_PengeluaranForm> {
  final _form = GlobalKey<FormState>();
  late final _judul =
      TextEditingController(text: widget.pengeluaran?.judul ?? '');
  late final _nominal = TextEditingController(
      text: widget.pengeluaran == null ? '' : '${widget.pengeluaran!.nominal}');
  late final _catatan =
      TextEditingController(text: widget.pengeluaran?.catatan ?? '');
  late String _kategori =
      widget.pengeluaran?.kategori ?? kategoriPengeluaranList.first;
  late DateTime _tgl = widget.pengeluaran != null
      ? (DateTime.tryParse(widget.pengeluaran!.tanggal) ?? DateTime.now())
      : DateTime.now();
  int? _karyawanId;
  List<Karyawan> _karyawan = [];

  @override
  void initState() {
    super.initState();
    _karyawanId = widget.pengeluaran?.karyawanId;
    DatabaseHelper.instance.getKaryawan().then((v) {
      if (mounted) setState(() => _karyawan = v);
    });
  }

  @override
  void dispose() {
    _judul.dispose();
    _nominal.dispose();
    _catatan.dispose();
    super.dispose();
  }

  Future<void> _pilihTanggal() async {
    final d = await showDatePicker(
      context: context,
      initialDate: _tgl,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (d != null) setState(() => _tgl = d);
  }

  Future<void> _simpan() async {
    if (!_form.currentState!.validate()) return;
    final p = Pengeluaran(
      id: widget.pengeluaran?.id,
      judul: _judul.text.trim(),
      kategori: _kategori,
      nominal: int.parse(_nominal.text.trim()),
      tanggal: _tgl.toIso8601String(),
      catatan: _catatan.text.trim(),
      karyawanId: _kategori == 'Gaji Karyawan' ? _karyawanId : null,
    );
    await DatabaseHelper.instance.simpanPengeluaran(p);
    if (mounted) Navigator.pop(context, true);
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
                Text(
                    widget.pengeluaran == null
                        ? 'Tambah Pengeluaran'
                        : 'Edit Pengeluaran',
                    style: const TextStyle(
                        fontSize: 19, fontWeight: FontWeight.w800)),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _judul,
                  decoration: const InputDecoration(
                      labelText: 'Judul pengeluaran',
                      prefixIcon: Icon(Icons.edit_note_rounded)),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: _kategori,
                  decoration: const InputDecoration(
                      labelText: 'Kategori',
                      prefixIcon: Icon(Icons.category_rounded)),
                  items: [
                    for (final k in kategoriPengeluaranList)
                      DropdownMenuItem(value: k, child: Text(k)),
                  ],
                  onChanged: (v) => setState(() => _kategori = v!),
                ),
                if (_kategori == 'Gaji Karyawan' && _karyawan.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  DropdownButtonFormField<int?>(
                    initialValue: _karyawanId,
                    decoration: const InputDecoration(
                        labelText: 'Karyawan (opsional)',
                        prefixIcon: Icon(Icons.badge_rounded)),
                    items: [
                      const DropdownMenuItem<int?>(
                          value: null, child: Text('- Tidak dipilih -')),
                      for (final k in _karyawan)
                        DropdownMenuItem<int?>(
                          value: k.id,
                          child: Text('${k.nama} (${rupiah(k.gaji)})'),
                        ),
                    ],
                    onChanged: (v) {
                      setState(() {
                        _karyawanId = v;
                        if (v != null && _nominal.text.isEmpty) {
                          final k = _karyawan.firstWhere((e) => e.id == v);
                          _nominal.text = '${k.gaji}';
                          if (_judul.text.isEmpty) {
                            _judul.text = 'Gaji ${k.nama}';
                          }
                        }
                      });
                    },
                  ),
                ],
                const SizedBox(height: 12),
                TextFormField(
                  controller: _nominal,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(
                      labelText: 'Nominal (Rp)',
                      prefixIcon: Icon(Icons.payments_rounded)),
                  validator: (v) => (int.tryParse(v ?? '') ?? 0) <= 0
                      ? 'Nominal harus > 0'
                      : null,
                ),
                const SizedBox(height: 12),
                InkWell(
                  onTap: _pilihTanggal,
                  borderRadius: BorderRadius.circular(14),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                        labelText: 'Tanggal',
                        prefixIcon: Icon(Icons.calendar_today_rounded)),
                    child: Text(tanggal(_tgl.toIso8601String(), jam: false)),
                  ),
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _catatan,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Catatan (opsional)',
                      prefixIcon: Icon(Icons.sticky_note_2_rounded)),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                      onPressed: _simpan, child: const Text('Simpan')),
                ),
              ]),
        ),
      ),
    );
  }
}
