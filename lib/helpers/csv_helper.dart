import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/pengeluaran.dart';
import '../models/pesanan.dart';
import 'database_helper.dart';
import 'format.dart';

/// Ekspor laporan pesanan & keuangan ke CSV lalu dibagikan.
class CsvHelper {
  static String _c(Object? v) {
    final s = (v ?? '').toString().replaceAll('"', '""');
    return '"$s"';
  }

  static Future<String> buatCsv(List<Pesanan> data) async {
    final b = StringBuffer(
        'Kode,Tanggal,Pelanggan,No HP,Petugas,Status,Metode,Alamat,Latitude,Longitude,Layanan,Subtotal,Diskon,Ongkir,Total,Status Bayar,Metode Bayar,Jumlah Bayar\n');
    for (final p in data) {
      final items = await DatabaseHelper.instance.getItems(p.id!);
      final layanan =
          items.map((i) => '${i.nama} ${qtyText(i.qty)}${i.satuan}').join('; ');
      b.writeln([
        p.kode,
        tanggal(p.tanggal),
        p.pelangganNama,
        p.pelangganHp,
        p.karyawanNama ?? '-',
        p.status,
        p.metode,
        p.alamat,
        p.latitude ?? '',
        p.longitude ?? '',
        layanan,
        items.fold<int>(0, (s, i) => s + i.subtotal),
        p.diskon,
        p.ongkir,
        p.total,
        p.statusBayar,
        p.metodeBayar ?? '-',
        p.jumlahBayar,
      ].map(_c).join(','));
    }
    return b.toString();
  }

  /// Mengembalikan pesan hasil untuk ditampilkan ke pengguna.
  static Future<String> bagikan(List<Pesanan> data) async {
    final csv = await buatCsv(data);
    final nama = 'laporan_cucirapi_${ymd(DateTime.now())}.csv';
    try {
      if (kIsWeb) {
        await Share.shareXFiles([
          XFile.fromData(Uint8List.fromList(utf8.encode(csv)),
              mimeType: 'text/csv', name: nama)
        ]);
      } else {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/$nama');
        await f.writeAsString(csv);
        await Share.shareXFiles([XFile(f.path, mimeType: 'text/csv')],
            text: 'Laporan pesanan Cucirapi');
      }
      return 'Laporan CSV (${data.length} pesanan) siap dibagikan';
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csv));
      return 'Berbagi file tidak didukung di perangkat ini, isi CSV disalin ke clipboard';
    }
  }

  static Future<String> bagikanLaporanKeuangan({
    required String periode,
    required int omzet,
    required int totalPengeluaran,
    required int labaBersih,
    required List<Pesanan> pesanan,
    required List<Pengeluaran> pengeluaran,
  }) async {
    final b = StringBuffer();
    b.writeln('LAPORAN KEUANGAN CUCIRAPI');
    b.writeln('Periode,${_c(periode)}');
    b.writeln('Omzet,$omzet');
    b.writeln('Total Pengeluaran,$totalPengeluaran');
    b.writeln('Laba Bersih,$labaBersih');
    b.writeln('');
    b.writeln('RINCIAN PENGELUARAN');
    b.writeln('Tanggal,Judul,Kategori,Karyawan,Nominal,Catatan');
    for (final pg in pengeluaran) {
      b.writeln([
        tanggal(pg.tanggal, jam: false),
        pg.judul,
        pg.kategori,
        pg.karyawanNama ?? '-',
        pg.nominal,
        pg.catatan,
      ].map(_c).join(','));
    }
    b.writeln('');
    b.writeln('RINCIAN PESANAN (NON-BATAL)');
    b.writeln('Kode,Tanggal,Pelanggan,Status,Total,Status Bayar');
    for (final p in pesanan) {
      b.writeln([
        p.kode,
        tanggal(p.tanggal, jam: false),
        p.pelangganNama,
        p.status,
        p.total,
        p.statusBayar,
      ].map(_c).join(','));
    }

    final csv = b.toString();
    final nama = 'laporan_keuangan_cucirapi_${ymd(DateTime.now())}.csv';
    try {
      if (kIsWeb) {
        await Share.shareXFiles([
          XFile.fromData(Uint8List.fromList(utf8.encode(csv)),
              mimeType: 'text/csv', name: nama)
        ]);
      } else {
        final dir = await getTemporaryDirectory();
        final f = File('${dir.path}/$nama');
        await f.writeAsString(csv);
        await Share.shareXFiles([XFile(f.path, mimeType: 'text/csv')],
            text: 'Laporan Keuangan Cucirapi ($periode)');
      }
      return 'Laporan keuangan CSV siap dibagikan';
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: csv));
      return 'Berbagi file tidak didukung, isi laporan CSV disalin ke clipboard';
    }
  }
}
