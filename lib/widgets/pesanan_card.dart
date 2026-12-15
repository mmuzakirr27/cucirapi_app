import 'package:flutter/material.dart';

import '../helpers/format.dart';
import '../models/pesanan.dart';
import '../theme/app_theme.dart';
import 'common.dart';

class PesananCard extends StatelessWidget {
  final Pesanan pesanan;
  final bool tampilPelanggan;
  final VoidCallback onTap;
  const PesananCard({super.key, required this.pesanan, required this.onTap, this.tampilPelanggan = true});

  @override
  Widget build(BuildContext context) {
    final p = pesanan;
    return Kartu(
      onTap: onTap,
      child: Row(children: [
        IconBadge(p.metode == 'Antar Jemput' ? Icons.delivery_dining_rounded : Icons.local_laundry_service_rounded),
        const SizedBox(width: 14),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(p.kode, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
            const SizedBox(height: 2),
            Text(tampilPelanggan ? p.pelangganNama : p.metode,
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
            Text(tanggal(p.tanggal), style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ]),
        ),
        Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          Text(rupiah(p.total),
              style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.primary)),
          const SizedBox(height: 6),
          StatusChip(p.status),
          if (p.status != 'Dibatalkan' || p.isLunas) ...[
            const SizedBox(height: 4),
            BayarChip(p.statusBayar, compact: true),
          ],
        ]),
      ]),
    );
  }
}
