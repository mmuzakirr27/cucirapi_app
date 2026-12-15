import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../models/pesanan.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/pesanan_card.dart';
import '../widgets/promo_popup.dart';
import 'detail_pesanan_page.dart';

class DashboardPage extends StatefulWidget {
  final User user;
  final VoidCallback onLihatPesanan;
  const DashboardPage({super.key, required this.user, required this.onLihatPesanan});
  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  Map<String, int> _stat = {};
  List<Pesanan> _terbaru = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final pid = widget.user.isPelanggan ? widget.user.id : null;
    final db = DatabaseHelper.instance;
    final s = await db.statistik(pelangganId: pid);
    final t = await db.getPesanan(pelangganId: pid, limit: 5);
    if (!mounted) return;
    setState(() {
      _stat = s;
      _terbaru = t;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    final stat = <List<Object>>[
      [Icons.receipt_long_rounded, 'Total pesanan', '${_stat['total'] ?? 0}', AppColors.primary],
      [Icons.local_laundry_service_rounded, 'Sedang diproses', '${_stat['proses'] ?? 0}', AppColors.warn],
      [Icons.check_circle_rounded, 'Selesai', '${_stat['selesai'] ?? 0}', AppColors.ok],
      if (u.isStaf)
        [Icons.payments_rounded, 'Pendapatan', rupiah(_stat['pendapatan'] ?? 0), const Color(0xFF0891B2)]
      else
        [Icons.payments_rounded, 'Total belanja', rupiah(_stat['pendapatan'] ?? 0), const Color(0xFF0891B2)],
    ];

    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(padding: const EdgeInsets.only(bottom: 110), children: [
          Container(
            padding: EdgeInsets.fromLTRB(20, MediaQuery.of(context).padding.top + 16, 20, 30),
            decoration: const BoxDecoration(
              gradient: AppColors.gradient,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                const AppLogo(width: 118),
                const Spacer(),
                IconButton.filled(
                  onPressed: () => PromoPopup.tampil(context),
                  style: IconButton.styleFrom(backgroundColor: Colors.white24),
                  icon: const Icon(Icons.local_offer_rounded, color: Colors.white),
                  tooltip: 'Lihat promo',
                ),
              ]),
              const SizedBox(height: 22),
              Text('Halo, ${u.nama.split(' ').first}',
                  style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              Text(
                u.isStaf ? 'Ringkasan operasional hari ini' : 'Pantau cucianmu di sini',
                style: const TextStyle(color: Colors.white70),
              ),
            ]),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: _loading
                ? const Padding(padding: EdgeInsets.all(40), child: Center(child: CircularProgressIndicator()))
                : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 12,
                      crossAxisSpacing: 12,
                      childAspectRatio: 1.55,
                      children: [
                        for (final s in stat)
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.line),
                            ),
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              IconBadge(s[0] as IconData, color: s[3] as Color, size: 38),
                              const Spacer(),
                              FittedBox(
                                child: Text(s[2] as String,
                                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: AppColors.ink)),
                              ),
                              Text(s[1] as String,
                                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                            ]),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Material(
                      borderRadius: BorderRadius.circular(20),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(20),
                        onTap: () => PromoPopup.tampil(context),
                        child: Ink(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              gradient: AppColors.gradientPromo, borderRadius: BorderRadius.circular(20)),
                          child: const Row(children: [
                            Icon(Icons.auto_awesome_rounded, color: Colors.white, size: 30),
                            SizedBox(width: 12),
                            Expanded(
                              child: Text('Cek promo terbaru dan hemat di setiap cucian',
                                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                            ),
                            Icon(Icons.chevron_right_rounded, color: Colors.white),
                          ]),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    judulSeksi('Pesanan terbaru',
                        aksi: TextButton(onPressed: widget.onLihatPesanan, child: const Text('Lihat semua'))),
                    if (_terbaru.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 24),
                        child: EmptyState(Icons.inbox_rounded, 'Belum ada pesanan.\nKetuk "Pesanan Baru" untuk mulai.'),
                      )
                    else
                      for (final p in _terbaru)
                        PesananCard(
                          pesanan: p,
                          tampilPelanggan: u.isStaf,
                          onTap: () async {
                            await Navigator.push(context,
                                MaterialPageRoute(builder: (_) => DetailPesananPage(user: u, pesananId: p.id!)));
                            _load();
                          },
                        ),
                  ]),
          ),
        ]),
      ),
    );
  }
}
