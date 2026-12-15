import 'package:flutter/material.dart';

import '../helpers/csv_helper.dart';
import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../models/pengeluaran.dart';
import '../models/pesanan.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class LaporanKeuanganPage extends StatefulWidget {
  const LaporanKeuanganPage({super.key});
  @override
  State<LaporanKeuanganPage> createState() => _LaporanKeuanganPageState();
}

class _LaporanKeuanganPageState extends State<LaporanKeuanganPage> {
  String _periode = 'Bulan Ini';
  DateTime? _dari;
  DateTime? _sampai;
  bool _loading = true;

  int _omzet = 0;
  int _pengeluaran = 0;
  int _labaBersih = 0;
  Map<String, int> _perKategori = {};
  List<Pesanan> _pesananList = [];
  List<Pengeluaran> _pengeluaranList = [];

  @override
  void initState() {
    super.initState();
    _setPeriode('Bulan Ini');
  }

  void _setPeriode(String p) {
    final now = DateTime.now();
    DateTime? d, s;
    if (p == 'Hari Ini') {
      d = DateTime(now.year, now.month, now.day);
      s = d;
    } else if (p == 'Minggu Ini') {
      d = now.subtract(Duration(days: now.weekday - 1));
      d = DateTime(d.year, d.month, d.day);
      s = DateTime(now.year, now.month, now.day);
    } else if (p == 'Bulan Ini') {
      d = DateTime(now.year, now.month, 1);
      s = DateTime(now.year, now.month + 1, 0);
    }
    setState(() {
      _periode = p;
      _dari = d;
      _sampai = s;
    });
    _load();
  }

  Future<void> _pilihRentang() async {
    final now = DateTime.now();
    final range = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: (_dari != null && _sampai != null)
          ? DateTimeRange(start: _dari!, end: _sampai!)
          : DateTimeRange(start: DateTime(now.year, now.month, 1), end: now),
    );
    if (range == null) return;
    setState(() {
      _periode = 'Kustom';
      _dari = range.start;
      _sampai = range.end;
    });
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final r = await DatabaseHelper.instance.getLaporanKeuangan(
      dari: _dari,
      sampai: _sampai,
    );
    if (!mounted) return;
    setState(() {
      _omzet = r['omzet'] as int;
      _pengeluaran = r['pengeluaran'] as int;
      _labaBersih = r['labaBersih'] as int;
      _perKategori = r['perKategori'] as Map<String, int>;
      _pesananList = r['pesananList'] as List<Pesanan>;
      _pengeluaranList = r['pengeluaranList'] as List<Pengeluaran>;
      _loading = false;
    });
  }

  Future<void> _ekspor() async {
    final labelPeriode = (_dari != null && _sampai != null)
        ? '${ymd(_dari!)} s/d ${ymd(_sampai!)}'
        : 'Semua Periode';
    final msg = await CsvHelper.bagikanLaporanKeuangan(
      periode: labelPeriode,
      omzet: _omzet,
      totalPengeluaran: _pengeluaran,
      labaBersih: _labaBersih,
      pesanan: _pesananList,
      pengeluaran: _pengeluaranList,
    );
    if (mounted) snack(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final untung = _labaBersih >= 0;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Keuangan'),
        actions: [
          IconButton(
            onPressed: _loading ? null : _ekspor,
            icon: const Icon(Icons.ios_share_rounded),
            tooltip: 'Ekspor CSV',
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final p in [
                  'Hari Ini',
                  'Minggu Ini',
                  'Bulan Ini',
                  'Semua'
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      showCheckmark: false,
                      label: Text(p),
                      selected: _periode == p,
                      selectedColor: AppColors.primary,
                      labelStyle: TextStyle(
                        color: _periode == p ? Colors.white : AppColors.ink,
                        fontWeight: FontWeight.w700,
                      ),
                      onSelected: (_) => _setPeriode(p),
                    ),
                  ),
                ActionChip(
                  avatar: const Icon(Icons.date_range_rounded,
                      size: 18, color: AppColors.primary),
                  label: Text(
                    _periode == 'Kustom' && _dari != null && _sampai != null
                        ? '${tanggal(_dari!.toIso8601String(), jam: false)} - ${tanggal(_sampai!.toIso8601String(), jam: false)}'
                        : 'Pilih Tanggal',
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _periode == 'Kustom'
                          ? AppColors.primary
                          : AppColors.ink,
                    ),
                  ),
                  onPressed: _pilihRentang,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_loading)
            const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()))
          else ...[
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: untung
                    ? AppColors.gradient
                    : const LinearGradient(
                        colors: [AppColors.danger, Color(0xFFB91C1C)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      const Icon(Icons.account_balance_wallet_rounded,
                          color: Colors.white70, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        untung ? 'Laba Bersih' : 'Rugi Bersih',
                        style: const TextStyle(
                            color: Colors.white70, fontWeight: FontWeight.w600),
                      ),
                    ]),
                    const SizedBox(height: 8),
                    Text(
                      rupiah(_labaBersih),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${_pesananList.length} pesanan aktif/selesai  •  ${_pengeluaranList.length} catatan pengeluaran',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12.5),
                    ),
                  ]),
            ),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(
                child: Kartu(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(Icons.trending_up_rounded,
                            color: AppColors.ok, size: 38),
                        const SizedBox(height: 10),
                        const Text('Omzet',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(rupiah(_omzet),
                              style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.ok)),
                        ),
                      ]),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Kartu(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(Icons.trending_down_rounded,
                            color: AppColors.danger, size: 38),
                        const SizedBox(height: 10),
                        const Text('Pengeluaran',
                            style: TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                        const SizedBox(height: 2),
                        FittedBox(
                          child: Text(rupiah(_pengeluaran),
                              style: const TextStyle(
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.danger)),
                        ),
                      ]),
                ),
              ),
            ]),
            judulSeksi('Rincian Pengeluaran per Kategori'),
            if (_perKategori.isEmpty)
              const EmptyState(Icons.pie_chart_outline_rounded,
                  'Belum ada pengeluaran pada periode ini.')
            else
              Kartu(
                child: Column(children: [
                  for (final e in _perKategori.entries) ...[
                    Row(children: [
                      Expanded(
                        child: Text(e.key,
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                      ),
                      Text(rupiah(e.value),
                          style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              color: AppColors.danger)),
                    ]),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: _pengeluaran == 0 ? 0 : e.value / _pengeluaran,
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(8),
                      backgroundColor: AppColors.bg,
                      color: AppColors.danger,
                    ),
                    if (e.key != _perKategori.entries.last.key)
                      const SizedBox(height: 14),
                  ],
                ]),
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: _ekspor,
                icon: const Icon(Icons.ios_share_rounded),
                label: const Text('Ekspor Laporan Keuangan (CSV)'),
              ),
            ),
          ],
        ]),
      ),
    );
  }
}
