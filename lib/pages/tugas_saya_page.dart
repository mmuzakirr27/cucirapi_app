import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../models/karyawan.dart';
import '../models/pesanan.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/pesanan_card.dart';
import 'detail_pesanan_page.dart';

/// Daftar tugas pesanan yang ditugaskan ke karyawan yang sedang login.
class TugasSayaPage extends StatefulWidget {
  final User user;
  const TugasSayaPage({super.key, required this.user});

  @override
  State<TugasSayaPage> createState() => _TugasSayaPageState();
}

class _TugasSayaPageState extends State<TugasSayaPage> {
  static const _statusAktif = [
    'Diterima',
    'Dicuci',
    'Disetrika',
    'Siap Diambil',
  ];

  Karyawan? _karyawan;
  String _q = '';
  String _filter = 'Aktif';
  List<Pesanan> _list = [];
  int _aktifCount = 0;
  int _selesaiCount = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final db = DatabaseHelper.instance;
    final k = _karyawan ??
        (widget.user.id == null
            ? null
            : await db.getKaryawanByUserId(widget.user.id!));
    if (k?.id == null) {
      if (!mounted) return;
      setState(() {
        _karyawan = k;
        _list = [];
        _loading = false;
      });
      return;
    }

    final semua = await db.getPesanan(karyawanId: k!.id!, q: _q);
    final allTanpaCari = _q.trim().isEmpty
        ? semua
        : await db.getPesanan(karyawanId: k.id!);
    final aktif =
        allTanpaCari.where((p) => _statusAktif.contains(p.status)).length;
    final selesai = allTanpaCari.where((p) => p.status == 'Selesai').length;

    final filtered = semua.where((p) {
      if (_filter == 'Semua') return true;
      if (_filter == 'Aktif') return _statusAktif.contains(p.status);
      return p.status == _filter;
    }).toList();

    if (!mounted) return;
    setState(() {
      _karyawan = k;
      _aktifCount = aktif;
      _selesaiCount = selesai;
      _list = filtered;
      _loading = false;
    });
  }

  Future<void> _lanjutStatus(Pesanan p) async {
    final idx = alurStatus.indexOf(p.status);
    if (idx < 0 || idx >= alurStatus.length - 1) return;
    final next = alurStatus[idx + 1];
    try {
      await DatabaseHelper.instance.updateStatus(
        p.id!,
        next,
        staffUserId: widget.user.id,
      );
      await _load();
      if (mounted) snack(context, '${p.kode} diperbarui ke $next');
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tugas Saya')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          child: Row(children: [
            Expanded(
              child: _StatMini(
                icon: Icons.pending_actions_rounded,
                label: 'Tugas aktif',
                value: '$_aktifCount',
                color: AppColors.warn,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _StatMini(
                icon: Icons.task_alt_rounded,
                label: 'Selesai',
                value: '$_selesaiCount',
                color: AppColors.ok,
              ),
            ),
          ]),
        ),
        SearchField(
          hint: 'Cari kode, nama, atau no HP',
          onChanged: (v) {
            _q = v;
            _load();
          },
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final s in ['Aktif', 'Semua', ...alurStatus])
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: ChoiceChip(
                    label: Text(s),
                    selected: _filter == s,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: _filter == s ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) {
                      setState(() => _filter = s);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _karyawan == null
                  ? const EmptyState(Icons.assignment_ind_rounded,
                      'Akun belum terhubung dengan data karyawan.')
                  : _list.isEmpty
                      ? EmptyState(
                          Icons.assignment_turned_in_rounded,
                          _filter == 'Aktif'
                              ? 'Tidak ada tugas aktif saat ini.'
                              : 'Belum ada pesanan pada kategori ini.',
                        )
                      : RefreshIndicator(
                          onRefresh: _load,
                          child: ListView.builder(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                            itemCount: _list.length,
                            itemBuilder: (_, i) {
                              final p = _list[i];
                              final idx = alurStatus.indexOf(p.status);
                              final bisaLanjut =
                                  idx >= 0 && idx < alurStatus.length - 1;
                              return Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  PesananCard(
                                    pesanan: p,
                                    tampilPelanggan: true,
                                    onTap: () async {
                                      await Navigator.push(
                                        context,
                                        MaterialPageRoute(
                                          builder: (_) => DetailPesananPage(
                                            user: widget.user,
                                            pesananId: p.id!,
                                          ),
                                        ),
                                      );
                                      _load();
                                    },
                                  ),
                                  if (bisaLanjut)
                                    Padding(
                                      padding: const EdgeInsets.only(
                                          bottom: 12, top: 0),
                                      child: Align(
                                        alignment: Alignment.centerRight,
                                        child: FilledButton.tonalIcon(
                                          style: FilledButton.styleFrom(
                                            minimumSize: const Size(0, 40),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 14),
                                          ),
                                          onPressed: () => _lanjutStatus(p),
                                          icon: Icon(
                                            ikonStatus(alurStatus[idx + 1]),
                                            size: 18,
                                          ),
                                          label: Text(
                                            'Lanjut: ${alurStatus[idx + 1]}',
                                            style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),
        ),
      ]),
    );
  }
}

class _StatMini extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatMini({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(children: [
          IconBadge(icon, color: color, size: 38),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                Text(label,
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12)),
              ],
            ),
          ),
        ]),
      );
}
