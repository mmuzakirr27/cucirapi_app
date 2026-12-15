import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:cucirapi/helpers/pdf_helper.dart';
import 'package:cucirapi/main.dart';
import 'package:cucirapi/models/outlet.dart';
import 'package:cucirapi/models/pesanan.dart';
import 'package:cucirapi/models/pesanan_log.dart';
import 'package:cucirapi/theme/app_theme.dart';
import 'package:cucirapi/widgets/pesanan_card.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('CucirapiApp menampilkan SplashScreen lalu LoginPage', (
    WidgetTester tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const CucirapiApp());

    expect(find.text('Menyiapkan cucian bersihmu...'), findsOneWidget);

    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();

    expect(find.text('Selamat datang'), findsOneWidget);
    expect(find.text('Masuk'), findsOneWidget);
  });

  group('Estimasi selesai, log timeline, ulasan & outlet', () {
    test('hitungEstimasiSelesai mengambil estimasiHari terbesar', () {
      final mulai = DateTime(2026, 12, 16, 10, 0);
      final estimasi = Pesanan.hitungEstimasiSelesai(mulai, [1, 4, 2]);
      expect(estimasi, DateTime(2026, 12, 20, 10, 0));

      final defaultEst = Pesanan.hitungEstimasiSelesai(mulai, const []);
      expect(defaultEst, DateTime(2026, 12, 18, 10, 0));
    });

    test('Pesanan.fromMap membaca estimasi_selesai, rating, ulasan, ulasan_at',
        () {
      final p = Pesanan.fromMap({
        'id': 10,
        'kode': 'CR-20261216-001',
        'pelanggan_id': 2,
        'pelanggan_nama': 'Ayu',
        'pelanggan_hp': '08123456789',
        'karyawan_id': 1,
        'karyawan_nama': 'Rudi',
        'tanggal': '2026-12-16T08:00:00.000',
        'estimasi_selesai': '2026-12-19T08:00:00.000',
        'status': 'Selesai',
        'metode': 'Antar Jemput',
        'total': 40000,
        'rating': 5,
        'ulasan': 'Bersih, wangi, dan tepat waktu!',
        'ulasan_at': '2026-12-19T09:30:00.000',
      });

      expect(p.karyawanId, 1);
      expect(p.karyawanNama, 'Rudi');
      expect(p.estimasiSelesai, '2026-12-19T08:00:00.000');
      expect(p.sudahDiulas, isTrue);
      expect(p.rating, 5);
      expect(p.ulasan, 'Bersih, wangi, dan tepat waktu!');
      expect(p.ulasanAt, '2026-12-19T09:30:00.000');
    });

    test('PesananLog dan Outlet melakukan serialisasi map dengan benar', () {
      final log = PesananLog.fromMap({
        'id': 3,
        'pesanan_id': 10,
        'status': 'Dicuci',
        'catatan': 'Status diubah dari Diterima ke Dicuci',
        'oleh': 'Rudi',
        'waktu': '2026-12-16T10:00:00.000',
      });
      expect(log.id, 3);
      expect(log.pesananId, 10);
      expect(log.status, 'Dicuci');
      expect(log.oleh, 'Rudi');
      expect(log.toMap()['pesanan_id'], 10);

      final outlet = Outlet.fromMap({
        'id': 1,
        'nama': 'Cucirapi Cabang Kayutangi',
        'alamat': 'Jl. Brigjen Hasan Basri No. 12',
        'no_wa': '081299998888',
        'ongkir': 7500,
      });
      expect(outlet.nama, 'Cucirapi Cabang Kayutangi');
      expect(outlet.ongkir, 7500);
      expect(outlet.toMap()['no_wa'], '081299998888');
    });

    test('PdfHelper.buatTeksStruk menyertakan info outlet dan estimasi selesai',
        () {
      final p = Pesanan(
        id: 1,
        kode: 'CR-20261216-002',
        pelangganId: 2,
        pelangganNama: 'Dina',
        pelangganHp: '081300001111',
        tanggal: '2026-12-16T09:00:00.000',
        estimasiSelesai: '2026-12-19T09:00:00.000',
        status: 'Diterima',
        metode: 'Antar Jemput',
        ongkir: 7500,
        total: 31500,
        items: [
          PesananItem(
            nama: 'Cuci + Setrika',
            satuan: 'kg',
            qty: 3,
            harga: 8000,
          ),
        ],
      );
      const outlet = Outlet(
        nama: 'Cucirapi Pusat',
        alamat: 'Jl. A. Yani Km 5',
        noWa: '081211112222',
        ongkir: 7500,
      );

      final teks = PdfHelper.buatTeksStruk(p, outlet: outlet);
      expect(teks, contains('STRUK CUCIRAPI PUSAT'));
      expect(teks, contains('Jl. A. Yani Km 5'));
      expect(teks, contains('Estimasi Selesai: 19 Des 2026'));
      expect(teks, contains('WA Toko: 081211112222'));
    });

    testWidgets('PesananCard menampilkan nama petugas dan badge rating', (
      WidgetTester tester,
    ) async {
      final pesanan = Pesanan(
        id: 1,
        kode: 'CR-20261216-003',
        pelangganId: 2,
        pelangganNama: 'Budi',
        karyawanId: 1,
        karyawanNama: 'Andi',
        tanggal: '2026-12-16T09:00:00.000',
        status: 'Selesai',
        statusBayar: 'Lunas',
        total: 24000,
        rating: 5,
        ulasan: 'Mantap',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: PesananCard(
              pesanan: pesanan,
              onTap: () {},
            ),
          ),
        ),
      );

      expect(find.text('Petugas: Andi'), findsOneWidget);
      expect(find.text('5/5'), findsOneWidget);
    });
  });
}
