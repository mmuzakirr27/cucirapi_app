import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../helpers/location_helper.dart';
import '../helpers/session_helper.dart';
import '../models/karyawan.dart';
import '../models/layanan.dart';
import '../models/pesanan.dart';
import '../models/promo.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

/// Form pesanan baru: relasi pelanggan + layanan, GPS, kamera, kode promo, tukar poin.
class FormPesananPage extends StatefulWidget {
  final User user;
  const FormPesananPage({super.key, required this.user});
  @override
  State<FormPesananPage> createState() => _FormPesananPageState();
}

class _FormPesananPageState extends State<FormPesananPage> {
  static const _nilaiPerPoin = 500; // 1 poin = potongan Rp500

  int _ongkirJemput = 5000;
  List<Layanan> _layanan = [];
  final Map<int, double> _qty = {};
  User? _pelanggan;
  Karyawan? _petugas;
  String _metode = 'Antar Sendiri';
  String _metodeBayar = metodeBayarList.first;
  final _alamat = TextEditingController();
  final _catatan = TextEditingController();
  final _kode = TextEditingController();
  double? _lat, _lng;
  String? _foto;
  Promo? _promo;
  bool _pakaiPoin = false;
  bool _gps = false, _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.user.isPelanggan) {
      _pelanggan = widget.user;
      _alamat.text = widget.user.alamat;
      DatabaseHelper.instance.getUserById(widget.user.id!).then((u) {
        if (mounted && u != null) setState(() => _pelanggan = u);
      });
    } else if (widget.user.isKaryawan && widget.user.id != null) {
      DatabaseHelper.instance.getKaryawanByUserId(widget.user.id!).then((k) {
        if (mounted && k != null && k.aktif) setState(() => _petugas = k);
      });
    }
    DatabaseHelper.instance.getLayanan(hanyaAktif: true).then((v) {
      if (mounted) setState(() => _layanan = v);
    });
    DatabaseHelper.instance.getPengaturanOutlet().then((o) {
      if (mounted) setState(() => _ongkirJemput = o.ongkir);
    });
  }

  @override
  void dispose() {
    _alamat.dispose();
    _catatan.dispose();
    _kode.dispose();
    super.dispose();
  }

  int get _estimasiHariMaks {
    var maks = 0;
    for (final l in _layanan) {
      if ((_qty[l.id] ?? 0) > 0 && l.estimasiHari > maks) {
        maks = l.estimasiHari;
      }
    }
    return maks;
  }

  DateTime? get _estimasiSelesaiDate {
    final hari = _estimasiHariMaks;
    if (hari <= 0) return null;
    return Pesanan.hitungEstimasiSelesai(DateTime.now(), [hari]);
  }

  int get _subtotal {
    var s = 0;
    for (final l in _layanan) {
      s += ((_qty[l.id] ?? 0) * l.harga).round();
    }
    return s;
  }

  int get _ongkir => _metode == 'Antar Jemput' ? _ongkirJemput : 0;
  int get _diskonPromo =>
      _promo == null ? 0 : (_subtotal * _promo!.diskonPersen / 100).round();
  int get _tagihanSebelumPoin =>
      (_subtotal - _diskonPromo + _ongkir).clamp(0, 999999999);
  int get _maksPoinBisaDipakai {
    final saldo = _pelanggan?.poin ?? 0;
    final maksDariTagihan = _tagihanSebelumPoin ~/ _nilaiPerPoin;
    return saldo < maksDariTagihan ? saldo : maksDariTagihan;
  }

  int get _poinDipakai => _pakaiPoin ? _maksPoinBisaDipakai : 0;
  int get _potonganPoin => _poinDipakai * _nilaiPerPoin;
  int get _diskon => _diskonPromo + _potonganPoin;
  int get _total => (_subtotal - _diskon + _ongkir).clamp(0, 999999999);

  Future<void> _pilihPelanggan() async {
    final u = await showModalBottomSheet<User>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PilihPelanggan(),
    );
    if (u != null) {
      setState(() {
        _pelanggan = u;
        _pakaiPoin = false;
        if (_alamat.text.isEmpty) _alamat.text = u.alamat;
      });
    }
  }

  Future<void> _pilihPetugas() async {
    final k = await showModalBottomSheet<Karyawan>(
      context: context,
      isScrollControlled: true,
      builder: (_) => const _PilihKaryawan(),
    );
    if (k != null) {
      setState(() => _petugas = k);
    }
  }

  Future<void> _ambilLokasi() async {
    setState(() => _gps = true);
    try {
      final pos = await LocationHelper.posisi();
      setState(() {
        _lat = pos.latitude;
        _lng = pos.longitude;
      });
      if (mounted) snack(context, 'Lokasi berhasil diambil');
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _gps = false);
    }
  }

  Future<void> _terapkanPromo() async {
    if (_kode.text.trim().isEmpty) return;
    final p = await DatabaseHelper.instance.getPromoByKode(_kode.text);
    if (!mounted) return;
    if (p == null) {
      setState(() => _promo = null);
      snack(context, 'Kode promo tidak valid atau sudah berakhir', error: true);
    } else {
      setState(() => _promo = p);
      snack(context, 'Promo ${p.kode} diterapkan (${p.diskonPersen}%)');
    }
  }

  Future<void> _simpan() async {
    if (_pelanggan == null) {
      snack(context, 'Pilih pelanggan terlebih dahulu', error: true);
      return;
    }
    if (_subtotal <= 0) {
      snack(context, 'Pilih minimal satu layanan', error: true);
      return;
    }
    if (_metode == 'Antar Jemput' && _alamat.text.trim().isEmpty) {
      snack(context, 'Alamat jemput wajib diisi', error: true);
      return;
    }
    setState(() => _saving = true);
    try {
      final items = [
        for (final l in _layanan)
          if ((_qty[l.id] ?? 0) > 0)
            PesananItem(
                layananId: l.id,
                estimasiHari: l.estimasiHari,
                nama: l.nama,
                satuan: l.satuan,
                qty: _qty[l.id]!,
                harga: l.harga)
      ];
      final estimasi = Pesanan.hitungEstimasiSelesai(
        DateTime.now(),
        items.map((e) => e.estimasiHari ?? 2),
      );
      final p = Pesanan(
        pelangganId: _pelanggan!.id!,
        karyawanId: _petugas?.id,
        karyawanNama: _petugas?.nama,
        estimasiSelesai: estimasi.toIso8601String(),
        metode: _metode,
        alamat: _alamat.text.trim(),
        catatan: _catatan.text.trim(),
        latitude: _lat,
        longitude: _lng,
        fotoPath: _foto,
        promoKode: _promo?.kode,
        diskon: _diskon,
        ongkir: _ongkir,
        total: _total,
        metodeBayar: _metodeBayar,
        poinDipakai: _poinDipakai,
        items: items,
      );
      await DatabaseHelper.instance.insertPesanan(p, oleh: widget.user.nama);
      if (widget.user.isPelanggan) await AppSession.refresh();
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final staf = widget.user.isStaf;
    return Scaffold(
      appBar: AppBar(title: const Text('Pesanan Baru')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        if (staf) ...[
          judulSeksi('Pelanggan'),
          Kartu(
            onTap: _pilihPelanggan,
            child: Row(children: [
              _pelanggan == null
                  ? const IconBadge(Icons.person_search_rounded)
                  : Avatar(
                      nama: _pelanggan!.nama,
                      foto: _pelanggan!.fotoPath,
                      radius: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Text(_pelanggan?.nama ?? 'Pilih pelanggan',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _pelanggan == null
                            ? AppColors.muted
                            : AppColors.ink)),
              ),
              const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
          judulSeksi('Petugas (opsional)'),
          Kartu(
            onTap: _pilihPetugas,
            child: Row(children: [
              _petugas == null
                  ? const IconBadge(Icons.badge_rounded)
                  : Avatar(
                      nama: _petugas!.nama,
                      foto: _petugas!.fotoPath,
                      radius: 22),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _petugas?.nama ?? 'Pilih petugas pengerjaan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: _petugas == null ? AppColors.muted : AppColors.ink,
                      ),
                    ),
                    if (_petugas != null && _petugas!.jabatan.isNotEmpty)
                      Text(
                        _petugas!.jabatan,
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12.5),
                      ),
                  ],
                ),
              ),
              if (_petugas != null)
                IconButton(
                  onPressed: () => setState(() => _petugas = null),
                  icon: const Icon(Icons.close_rounded, color: AppColors.muted),
                  tooltip: 'Kosongkan petugas',
                )
              else
                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
            ]),
          ),
        ],
        judulSeksi('Pilih layanan'),
        if (_layanan.isEmpty)
          const EmptyState(
              Icons.local_laundry_service_rounded, 'Belum ada layanan aktif.')
        else
          for (final l in _layanan)
            Kartu(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(children: [
                const IconBadge(Icons.local_laundry_service_rounded, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.nama,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                            '${rupiah(l.harga)} / ${l.satuan}  -  ${l.estimasiHari} hari',
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                      ]),
                ),
                IconButton(
                  onPressed: (_qty[l.id] ?? 0) <= 0
                      ? null
                      : () => setState(() {
                            final step = l.satuan == 'kg' ? .5 : 1.0;
                            final n = (_qty[l.id] ?? 0) - step;
                            _qty[l.id!] = n < 0 ? 0 : n;
                          }),
                  icon: const Icon(Icons.remove_circle_outline_rounded),
                ),
                SizedBox(
                  width: 34,
                  child: Text(qtyText(_qty[l.id] ?? 0),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, fontSize: 16)),
                ),
                IconButton(
                  onPressed: () => setState(() => _qty[l.id!] =
                      (_qty[l.id] ?? 0) + (l.satuan == 'kg' ? .5 : 1.0)),
                  icon: const Icon(Icons.add_circle_rounded,
                      color: AppColors.primary),
                ),
              ]),
            ),
        if (_estimasiSelesaiDate != null)
          Kartu(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(children: [
              const IconBadge(Icons.event_available_rounded,
                  color: AppColors.ok, size: 38),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Estimasi selesai',
                        style:
                            TextStyle(color: AppColors.muted, fontSize: 12)),
                    Text(
                      '${tanggal(_estimasiSelesaiDate!.toIso8601String(), jam: false)} ($_estimasiHariMaks hari)',
                      style: const TextStyle(
                          fontWeight: FontWeight.w800, color: AppColors.ink),
                    ),
                  ],
                ),
              ),
            ]),
          ),
        judulSeksi('Pengantaran'),
        Row(children: [
          for (final m in ['Antar Sendiri', 'Antar Jemput'])
            Expanded(
              child: Padding(
                padding: EdgeInsets.only(right: m == 'Antar Sendiri' ? 8 : 0),
                child: ChoiceChip(
                  showCheckmark: false,
                  selected: _metode == m,
                  selectedColor: AppColors.primary,
                  avatar: Icon(
                      m == 'Antar Jemput'
                          ? Icons.delivery_dining_rounded
                          : Icons.storefront_rounded,
                      size: 20,
                      color: _metode == m ? Colors.white : AppColors.primary),
                  label: Text(m),
                  labelStyle: TextStyle(
                      color: _metode == m ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w700),
                  onSelected: (_) => setState(() => _metode = m),
                ),
              ),
            ),
        ]),
        if (_metode == 'Antar Jemput') ...[
          const SizedBox(height: 10),
          Text(
            'Ongkir antar jemput outlet: ${rupiah(_ongkirJemput)}',
            style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.w600,
                fontSize: 12.5),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _alamat,
            maxLines: 2,
            decoration: const InputDecoration(
                labelText: 'Alamat jemput',
                prefixIcon: Icon(Icons.place_rounded)),
          ),
          const SizedBox(height: 10),
          Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _gps ? null : _ambilLokasi,
                icon: _gps
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.my_location_rounded),
                label:
                    Text(_lat == null ? 'Ambil lokasi GPS' : 'Perbarui lokasi'),
              ),
            ),
            if (_lat != null) ...[
              const SizedBox(width: 10),
              IconButton.filledTonal(
                onPressed: () => LocationHelper.bukaMaps(_lat!, _lng!),
                icon: const Icon(Icons.map_rounded),
                tooltip: 'Lihat di Maps',
              ),
            ],
          ]),
          if (_lat != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                  'Koordinat: ${_lat!.toStringAsFixed(5)}, ${_lng!.toStringAsFixed(5)}',
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ),
        ],
        judulSeksi('Foto kondisi cucian (opsional)'),
        Kartu(
          padding: const EdgeInsets.all(10),
          onTap: () async {
            final f = await pilihFoto(context);
            if (f != null) setState(() => _foto = f);
          },
          child: _foto == null
              ? const SizedBox(
                  height: 90,
                  child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconBadge(Icons.camera_alt_rounded, size: 42),
                        SizedBox(width: 12),
                        Text('Ketuk untuk ambil foto',
                            style: TextStyle(color: AppColors.muted)),
                      ]),
                )
              : ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: FotoView(
                      path: _foto, height: 170, width: double.infinity),
                ),
        ),
        judulSeksi('Metode pembayaran'),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final mb in metodeBayarList)
            ChoiceChip(
              showCheckmark: false,
              selected: _metodeBayar == mb,
              selectedColor: AppColors.primary,
              avatar: Icon(
                ikonMetodeBayar(mb),
                size: 18,
                color: _metodeBayar == mb ? Colors.white : AppColors.primary,
              ),
              label: Text(mb),
              labelStyle: TextStyle(
                color: _metodeBayar == mb ? Colors.white : AppColors.ink,
                fontWeight: FontWeight.w700,
              ),
              onSelected: (_) => setState(() => _metodeBayar = mb),
            ),
        ]),
        judulSeksi('Kode promo'),
        Row(children: [
          Expanded(
            child: TextField(
              controller: _kode,
              textCapitalization: TextCapitalization.characters,
              decoration: const InputDecoration(
                  labelText: 'Masukkan kode',
                  prefixIcon: Icon(Icons.local_offer_rounded)),
            ),
          ),
          const SizedBox(width: 10),
          FilledButton.tonal(
            style: FilledButton.styleFrom(minimumSize: const Size(88, 56)),
            onPressed: _terapkanPromo,
            child: const Text('Pakai'),
          ),
        ]),
        if (_pelanggan != null) ...[
          judulSeksi('Poin loyalitas'),
          Kartu(
            child: SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Tukar poin (${_pelanggan!.poin} poin)',
                  style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                _pelanggan!.poin <= 0
                    ? 'Belum ada poin. Kumpulkan 1 poin per Rp10.000 saat pesanan selesai.'
                    : '1 poin = ${rupiah(_nilaiPerPoin)} (hemat ${rupiah(_maksPoinBisaDipakai * _nilaiPerPoin)})',
                style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
              ),
              value: _pakaiPoin && _maksPoinBisaDipakai > 0,
              onChanged: _maksPoinBisaDipakai <= 0
                  ? null
                  : (v) => setState(() => _pakaiPoin = v),
            ),
          ),
        ],
        judulSeksi('Catatan'),
        TextField(
          controller: _catatan,
          maxLines: 2,
          decoration: const InputDecoration(
              labelText: 'Catatan untuk petugas',
              prefixIcon: Icon(Icons.sticky_note_2_rounded)),
        ),
        const SizedBox(height: 24),
      ]),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.line))),
          child: Row(children: [
            Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                        _diskon > 0
                            ? 'Total (hemat ${rupiah(_diskon)})'
                            : 'Total',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12.5)),
                    Text(rupiah(_total),
                        style: const TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary)),
                  ]),
            ),
            SizedBox(
              width: 170,
              child: FilledButton(
                onPressed: _saving ? null : _simpan,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.4, color: Colors.white))
                    : const Text('Simpan Pesanan'),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _PilihPelanggan extends StatefulWidget {
  const _PilihPelanggan();
  @override
  State<_PilihPelanggan> createState() => _PilihPelangganState();
}

class _PilihPelangganState extends State<_PilihPelanggan> {
  List<User> _list = [];
  @override
  void initState() {
    super.initState();
    _cari('');
  }

  Future<void> _cari(String q) async {
    final r = await DatabaseHelper.instance.getPelanggan(q);
    if (mounted) setState(() => _list = r);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * .75,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(children: [
          SearchField(hint: 'Cari nama / no HP pelanggan', onChanged: _cari),
          Expanded(
            child: _list.isEmpty
                ? const EmptyState(Icons.groups_rounded,
                    'Pelanggan tidak ditemukan.\nTambahkan lewat menu Kelola > Pelanggan.')
                : ListView.builder(
                    itemCount: _list.length,
                    itemBuilder: (_, i) => ListTile(
                      leading:
                          Avatar(nama: _list[i].nama, foto: _list[i].fotoPath),
                      title: Text(_list[i].nama,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      subtitle:
                          Text('${_list[i].noHp}  •  ${_list[i].poin} poin'),
                      onTap: () => Navigator.pop(context, _list[i]),
                    ),
                  ),
          ),
        ]),
      ),
    );
  }
}

class _PilihKaryawan extends StatefulWidget {
  const _PilihKaryawan();
  @override
  State<_PilihKaryawan> createState() => _PilihKaryawanState();
}

class _PilihKaryawanState extends State<_PilihKaryawan> {
  List<Karyawan> _list = [];
  @override
  void initState() {
    super.initState();
    _cari('');
  }

  Future<void> _cari(String q) async {
    final r = await DatabaseHelper.instance.getKaryawan(q, true);
    if (mounted) setState(() => _list = r);
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MediaQuery.of(context).size.height * .7,
      child: Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Column(children: [
          SearchField(hint: 'Cari nama / jabatan petugas', onChanged: _cari),
          Expanded(
            child: _list.isEmpty
                ? const EmptyState(Icons.badge_rounded,
                    'Belum ada karyawan aktif.\nTambahkan lewat menu Kelola > Karyawan.')
                : ListView.builder(
                    itemCount: _list.length,
                    itemBuilder: (_, i) {
                      final k = _list[i];
                      return ListTile(
                        leading:
                            Avatar(nama: k.nama, foto: k.fotoPath),
                        title: Text(k.nama,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${k.jabatan}${k.noHp.isEmpty ? '' : '  •  ${k.noHp}'}'),
                        onTap: () => Navigator.pop(context, k),
                      );
                    },
                  ),
          ),
        ]),
      ),
    );
  }
}
