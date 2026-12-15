import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/pesanan.dart';
import 'format.dart';

/// Struk pesanan (PDF 80mm) -> cetak / pratinjau / bagikan.
class PdfHelper {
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
                style: pw.TextStyle(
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
            pw.SizedBox(height: 10),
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

  static Future<void> bagikan(Pesanan p) async {
    final bytes = await buatStruk(p);
    await Printing.sharePdf(bytes: bytes, filename: 'Struk-${p.kode}.pdf');
  }
}