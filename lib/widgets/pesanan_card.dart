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
            if (p.karyawanNama != null && p.karyawanNama!.isNotEmpty)
              Text('Petugas: ${p.karyawanNama}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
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
          if (p.sudahDiulas) ...[
            const SizedBox(height: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.warn.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.star_rounded, size: 13, color: AppColors.warn),
                const SizedBox(width: 3),
                Text(
                  '${p.rating}/5',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: AppColors.warn,
                  ),
                ),
              ]),
            ),
          ],
        ]),
      ]),
    );
  }
}
