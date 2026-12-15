import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/pesanan.dart';
import 'format.dart';

/// Struk pesanan (PDF 80mm) -> cetak / download / QR / bagikan ke WhatsApp.
class PdfHelper {
  static String qrData(Pesanan p) =>
      'CUCIRAPI|${p.kode}|${p.total}|${p.statusBayar}';

  /// Normalisasi nomor HP Indonesia menjadi format WhatsApp (`62...`).
  static String formatNomorWa(String hp) {
    final digits = hp.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.isEmpty) return '';
    if (digits.startsWith('0')) return '62${digits.substring(1)}';
    if (digits.startsWith('62')) return digits;
    if (digits.startsWith('8')) return '62$digits';
    return digits;
  }

  /// Ringkasan teks struk untuk dikirim lewat WhatsApp.
  static String buatTeksStruk(Pesanan p) {
    final b = StringBuffer()
      ..writeln('*STRUK CUCIRAPI*')
      ..writeln('Kode: ${p.kode}')
      ..writeln('Tanggal: ${tanggal(p.tanggal)}')
      ..writeln('Pelanggan: ${p.pelangganNama}')
      ..writeln('Metode: ${p.metode}')
      ..writeln('Status: ${p.status}')
      ..writeln('------------------------');
    for (final it in p.items) {
      b.writeln(
          '• ${it.nama} (${qtyText(it.qty)} ${it.satuan} x ${rupiah(it.harga)}) = ${rupiah(it.subtotal)}');
    }
    b
      ..writeln('------------------------')
      ..writeln('Subtotal: ${rupiah(p.subtotal)}');
    if (p.diskon > 0) {
      b.writeln('Diskon ${p.promoKode ?? ''}: -${rupiah(p.diskon)}');
    }
    if (p.ongkir > 0) {
      b.writeln('Ongkir jemput: ${rupiah(p.ongkir)}');
    }
    b
      ..writeln('*TOTAL: ${rupiah(p.total)}*')
      ..writeln('Status Bayar: ${p.statusBayar}');
    if (p.metodeBayar != null && p.metodeBayar!.isNotEmpty) {
      b.writeln('Metode Bayar: ${p.metodeBayar}');
    }
    if (p.jumlahBayar > 0) {
      b.writeln('Dibayar: ${rupiah(p.jumlahBayar)}');
      if (!p.isLunas) {
        b.writeln('Sisa Tagihan: ${rupiah(p.sisaBayar)}');
      } else if (p.kembalian > 0) {
        b.writeln('Kembalian: ${rupiah(p.kembalian)}');
      }
    }
    b.write('\nTerima kasih telah mencuci di Cucirapi!');
    return b.toString();
  }

  static Uri buatUriWhatsApp(Pesanan p) {
    final wa = formatNomorWa(p.pelangganHp);
    final text = Uri.encodeComponent(buatTeksStruk(p));
    return Uri.parse(
      wa.isEmpty ? 'https://wa.me/?text=$text' : 'https://wa.me/$wa?text=$text',
    );
  }

  static Future<Uint8List> buatStruk(Pesanan p) async {
    final logo = pw.MemoryImage(
      (await rootBundle.load('assets/images/logo_banner.png'))
          .buffer
          .asUint8List(),
    );
    final doc = pw.Document(title: 'Struk ${p.kode}');

    pw.Widget baris(
      String a,
      String b, {
      bool tebal = false,
      double size = 9,
    }) {
      final st = pw.TextStyle(
        fontSize: size,
        fontWeight: tebal ? pw.FontWeight.bold : pw.FontWeight.normal,
      );
      return pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [
            pw.Text(a, style: st),
            pw.Text(b, style: st),
          ],
        ),
      );
    }

    doc.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.roll80.copyWith(
          marginLeft: 6 * PdfPageFormat.mm,
          marginRight: 6 * PdfPageFormat.mm,
          marginTop: 6 * PdfPageFormat.mm,
          marginBottom: 6 * PdfPageFormat.mm,
        ),
        build: (_) => pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(
              child: pw.SizedBox(
                width: 180,
                height: 78,
                child: pw.Image(logo),
              ),
            ),
            pw.SizedBox(height: 6),
            pw.Center(
              child: pw.Text(
                'Struk Pesanan',
                style: const pw.TextStyle(fontSize: 9),
              ),
            ),
            pw.Divider(thickness: .6),
            baris('Kode', p.kode, tebal: true),
            baris('Tanggal', tanggal(p.tanggal)),
            baris('Pelanggan', p.pelangganNama),
            baris('Metode', p.metode),
            baris('Status', p.status),
            pw.Divider(thickness: .6),
            for (final it in p.items) ...[
              pw.Text(
                it.nama,
                style: const pw.TextStyle(
                  fontSize: 9,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              baris(
                '${qtyText(it.qty)} ${it.satuan} x ${rupiah(it.harga)}',
                rupiah(it.subtotal),
              ),
            ],
            pw.Divider(thickness: .6),
            baris('Subtotal', rupiah(p.subtotal)),
            if (p.diskon > 0)
              baris('Diskon ${p.promoKode ?? ''}', '-${rupiah(p.diskon)}'),
            if (p.ongkir > 0) baris('Ongkir jemput', rupiah(p.ongkir)),
            baris('TOTAL', rupiah(p.total), tebal: true, size: 11),
            pw.Divider(thickness: .6),
            baris('Status Bayar', p.statusBayar, tebal: true),
            if (p.metodeBayar != null && p.metodeBayar!.isNotEmpty)
              baris('Metode Bayar', p.metodeBayar!),
            if (p.jumlahBayar > 0) baris('Dibayar', rupiah(p.jumlahBayar)),
            if (!p.isLunas && p.jumlahBayar > 0)
              baris('Sisa Tagihan', rupiah(p.sisaBayar)),
            if (p.kembalian > 0) baris('Kembalian', rupiah(p.kembalian)),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Column(
                children: [
                  pw.BarcodeWidget(
                    barcode: pw.Barcode.qrCode(),
                    data: qrData(p),
                    width: 68,
                    height: 68,
                    drawText: false,
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    p.kode,
                    style: const pw.TextStyle(fontSize: 8),
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Center(
              child: pw.Text(
                'Terima kasih telah mencuci di Cucirapi',
                style: const pw.TextStyle(fontSize: 8),
              ),
            ),
          ],
        ),
      ),
    );
    return doc.save();
  }

  static Future<void> cetak(Pesanan p) async {
    final bytes = await buatStruk(p);
    await Printing.layoutPdf(
      onLayout: (_) async => bytes,
      name: 'Struk-${p.kode}',
    );
  }

  static Future<String> download(Pesanan p) async {
    final bytes = await buatStruk(p);
    final filename = 'Struk-${p.kode}.pdf';
    if (kIsWeb) {
      await Printing.sharePdf(bytes: bytes, filename: filename);
      return 'Struk $filename berhasil diunduh';
    }
    final file = await _simpanFilePdf(bytes, filename);
    return 'Struk disimpan di ${file.path}';
  }

  static Future<void> kirimWhatsApp(Pesanan p) async {
    final uri = buatUriWhatsApp(p);
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw Exception('Tidak dapat membuka WhatsApp');
    }
  }

  static Future<void> bagikan(Pesanan p) async {
    final bytes = await buatStruk(p);
    final filename = 'Struk-${p.kode}.pdf';
    try {
      if (kIsWeb) {
        await Share.shareXFiles(
          [
            XFile.fromData(
              bytes,
              mimeType: 'application/pdf',
              name: filename,
            ),
          ],
          text: buatTeksStruk(p),
        );
      } else {
        final dir = await getTemporaryDirectory();
        final file = File(path.join(dir.path, filename));
        await file.writeAsBytes(bytes, flush: true);
        await Share.shareXFiles(
          [XFile(file.path, mimeType: 'application/pdf')],
          text: buatTeksStruk(p),
          subject: 'Struk Pesanan ${p.kode}',
        );
      }
    } catch (_) {
      await Printing.sharePdf(bytes: bytes, filename: filename);
    }
  }

  static Future<File> _simpanFilePdf(Uint8List bytes, String filename) async {
    if (Platform.isAndroid) {
      final publicDownload = Directory('/storage/emulated/0/Download');
      if (await publicDownload.exists()) {
        try {
          final f = File(path.join(publicDownload.path, filename));
          await f.writeAsBytes(bytes, flush: true);
          return f;
        } catch (_) {
          // Lanjut ke direktori unduhan/dokumen aplikasi jika scoped storage menolak.
        }
      }
    }
    final dir =
        await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final file = File(path.join(dir.path, filename));
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}