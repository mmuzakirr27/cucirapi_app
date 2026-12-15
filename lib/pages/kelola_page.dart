import 'package:flutter/material.dart';

import '../helpers/csv_helper.dart';
import '../helpers/database_helper.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'kelola_karyawan_page.dart';
import 'kelola_layanan_page.dart';
import 'kelola_pelanggan_page.dart';
import 'kelola_pengeluaran_page.dart';
import 'kelola_promo_page.dart';
import 'laporan_keuangan_page.dart';
import 'pengaturan_outlet_page.dart';

class KelolaPage extends StatelessWidget {
  final User user;
  const KelolaPage({super.key, required this.user});

  Future<void> _ekspor(BuildContext context) async {
    final data = await DatabaseHelper.instance.getPesanan();
    if (!context.mounted) return;
    if (data.isEmpty) {
      snack(context, 'Belum ada data pesanan untuk diekspor', error: true);
      return;
    }
    final msg = await CsvHelper.bagikan(data);
    if (context.mounted) snack(context, msg);
  }

  @override
  Widget build(BuildContext context) {
    final menu = <List<Object>>[
      [
        Icons.local_laundry_service_rounded,
        'Layanan',
        'Harga & estimasi',
        () => const KelolaLayananPage()
      ],
      if (user.isAdmin)
        [
          Icons.badge_rounded,
          'Karyawan',
          'Data & akun staf',
          () => const KelolaKaryawanPage()
        ],
      [
        Icons.groups_rounded,
        'Pelanggan',
        'Data pelanggan',
        () => const KelolaPelangganPage()
      ],
      [
        Icons.local_offer_rounded,
        'Promo',
        'Banner & kode diskon',
        () => const KelolaPromoPage()
      ],
      if (user.isAdmin)
        [
          Icons.money_off_rounded,
          'Pengeluaran',
          'Biaya & gaji staf',
          () => const KelolaPengeluaranPage()
        ],
      if (user.isAdmin)
        [
          Icons.bar_chart_rounded,
          'Laporan Keuangan',
          'Omzet, biaya & laba',
          () => const LaporanKeuanganPage()
        ],
      if (user.isAdmin)
        [
          Icons.storefront_rounded,
          'Pengaturan Outlet',
          'Nama, alamat, WA & ongkir',
          () => const PengaturanOutletPage()
        ],
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola')),
      body: GridView.count(
        padding: const EdgeInsets.all(16),
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.1,
        children: [
          for (final m in menu)
            _Tile(
              icon: m[0] as IconData,
              judul: m[1] as String,
              sub: m[2] as String,
              onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) => (m[3] as Widget Function())())),
            ),
          _Tile(
            icon: Icons.ios_share_rounded,
            judul: 'Laporan CSV',
            sub: 'Ekspor semua pesanan',
            warna: AppColors.ok,
            onTap: () => _ekspor(context),
          ),
        ],
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  final IconData icon;
  final String judul, sub;
  final Color warna;
  final VoidCallback onTap;
  const _Tile(
      {required this.icon,
      required this.judul,
      required this.sub,
      required this.onTap,
      this.warna = AppColors.primary});

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Ink(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: AppColors.line)),
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              IconBadge(icon, color: warna, size: 48),
              const Spacer(),
              Text(judul,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: AppColors.ink)),
              Text(sub,
                  style:
                      const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ]),
          ),
        ),
      );
}
