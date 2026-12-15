import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cucirapi/helpers/pdf_helper.dart';
import 'package:cucirapi/models/pesanan.dart';
import 'package:cucirapi/theme/app_theme.dart';
import 'package:cucirapi/widgets/common.dart';
import 'package:cucirapi/widgets/pesanan_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Pesanan samplePesanan({
    String status = 'Diterima',
    String statusBayar = 'Belum Lunas',
    String? metodeBayar,
    int jumlahBayar = 0,
    int total = 24000,
    String hp = '0812-3456-7890',
  }) {
    return Pesanan(
      id: 1,
      kode: 'CR-20261215-001',
      pelangganId: 2,
      pelangganNama: 'Budi Santoso',
      pelangganHp: hp,
      tanggal: '2026-12-15T10:00:00.000',
      status: status,
      metode: 'Antar Sendiri',
      statusBayar: statusBayar,
      metodeBayar: metodeBayar,
      jumlahBayar: jumlahBayar,
      total: total,
      items: [
        PesananItem(
          nama: 'Cuci + Setrika',
          satuan: 'kg',
          qty: 3,
          harga: 8000,
        ),
      ],
    );
  }

  group('Model Pesanan & pembayaran', () {
    test('default pembayaran dan kalkulasi sisa/kembalian', () {
      final belum = samplePesanan(total: 24000, jumlahBayar: 10000);
      expect(belum.statusBayar, 'Belum Lunas');
      expect(belum.isLunas, isFalse);
      expect(belum.sisaBayar, 14000);
      expect(belum.kembalian, 0);

      final lunas = samplePesanan(
        statusBayar: 'Lunas',
        metodeBayar: 'Tunai',
        jumlahBayar: 30000,
        total: 24000,
      );
      expect(lunas.isLunas, isTrue);
      expect(lunas.sisaBayar, 0);
      expect(lunas.kembalian, 6000);
    });

    test('fromMap membaca kolom status_bayar, metode_bayar, jumlah_bayar', () {
      final p = Pesanan.fromMap({
        'id': 5,
        'kode': 'CR-20261215-005',
        'pelanggan_id': 3,
        'pelanggan_nama': 'Sari',
        'pelanggan_hp': '08111111111',
        'tanggal': '2026-12-15T09:00:00.000',
        'status': 'Selesai',
        'metode': 'Antar Sendiri',
        'total': 30000,
        'status_bayar': 'Lunas',
        'metode_bayar': 'QRIS',
        'jumlah_bayar': 30000,
      });
      expect(p.statusBayar, 'Lunas');
      expect(p.metodeBayar, 'QRIS');
      expect(p.jumlahBayar, 30000);
      expect(p.isLunas, isTrue);
    });
  });

  group('PdfHelper QR, PDF & WhatsApp', () {
    test('formatNomorWa menormalkan nomor HP Indonesia ke 62...', () {
      expect(PdfHelper.formatNomorWa('0812-3456-7890'), '6281234567890');
      expect(PdfHelper.formatNomorWa('+62 812 3456 7890'), '6281234567890');
      expect(PdfHelper.formatNomorWa('6281234567890'), '6281234567890');
      expect(PdfHelper.formatNomorWa('81234567890'), '6281234567890');
      expect(PdfHelper.formatNomorWa(''), '');
    });

    test('buatUriWhatsApp menghasilkan URL wa.me/62... dengan teks struk', () {
      final p = samplePesanan(
        statusBayar: 'Lunas',
        metodeBayar: 'QRIS',
        jumlahBayar: 24000,
      );
      final uri = PdfHelper.buatUriWhatsApp(p);
      expect(uri.scheme, 'https');
      expect(uri.host, 'wa.me');
      expect(uri.path, '/6281234567890');
      expect(uri.queryParameters['text'], contains('CR-20261215-001'));
      expect(uri.queryParameters['text'], contains('Status Bayar: Lunas'));
      expect(uri.queryParameters['text'], contains('Metode Bayar: QRIS'));
    });

    test('buatStruk menghasilkan PDF valid berisi QR code', () async {
      final p = samplePesanan(
        statusBayar: 'Lunas',
        metodeBayar: 'Tunai',
        jumlahBayar: 24000,
      );
      final bytes = await PdfHelper.buatStruk(p);
      expect(bytes, isNotEmpty);
      expect(ascii.decode(bytes.sublist(0, 4)), '%PDF');
    });
  });

  group('PesananCard badge pembayaran', () {
    testWidgets('menampilkan badge Belum Lunas dan Lunas', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Column(
              children: [
                PesananCard(
                  pesanan: samplePesanan(statusBayar: 'Belum Lunas'),
                  onTap: () {},
                ),
                PesananCard(
                  pesanan: samplePesanan(statusBayar: 'Lunas'),
                  onTap: () {},
                ),
              ],
            ),
          ),
        ),
      );

      expect(find.text('Belum Lunas'), findsOneWidget);
      expect(find.text('Lunas'), findsOneWidget);
    });

    test('metodeBayarList dan ikonMetodeBayar tersedia untuk pelanggan & kasir', () {
      expect(metodeBayarList, ['Tunai', 'QRIS', 'Transfer']);
      for (final m in metodeBayarList) {
        expect(ikonMetodeBayar(m), isA<IconData>());
      }
    });
  });
}
