import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../helpers/location_helper.dart';
import '../helpers/pdf_helper.dart';
import '../models/pesanan.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';

class DetailPesananPage extends StatefulWidget {
  final User user;
  final int pesananId;
  const DetailPesananPage({super.key, required this.user, required this.pesananId});
  @override
  State<DetailPesananPage> createState() => _DetailPesananPageState();
}

class _DetailPesananPageState extends State<DetailPesananPage> {
  Pesanan? _p;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await DatabaseHelper.instance.getPesananById(widget.pesananId);
    if (!mounted) return;
    if (p == null) {
      Navigator.pop(context);
      return;
    }
    setState(() => _p = p);
  }

  Future<void> _ubahStatus(String s) async {
    try {
      await DatabaseHelper.instance.updateStatus(
        _p!.id!,
        s,
        staffUserId: widget.user.isStaf ? widget.user.id : null,
      );
      await _load();
      if (mounted) snack(context, 'Status diubah menjadi $s');
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    }
  }

  void _pilihStatus() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Ubah status pesanan', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final s in statusList)
                ChoiceChip(
                  avatar: Icon(ikonStatus(s), size: 18, color: _p!.status == s ? Colors.white : warnaStatus(s)),
                  label: Text(s),
                  selected: _p!.status == s,
                  showCheckmark: false,
                  selectedColor: warnaStatus(s),
                  labelStyle: TextStyle(color: _p!.status == s ? Colors.white : AppColors.ink, fontWeight: FontWeight.w600),
                  onSelected: (_) {
                    Navigator.pop(ctx);
                    _ubahStatus(s);
                  },
                ),
            ]),
          ]),
        ),
      ),
    );
  }

  void _struk() {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          ListTile(
            leading: const IconBadge(Icons.print_rounded, size: 40),
            title: const Text('Cetak / pratinjau struk'),
            onTap: () async {
              Navigator.pop(ctx);
              try {
                await PdfHelper.cetak(_p!);
              } catch (e) {
                if (mounted) snack(context, pesanError(e), error: true);
              }
            },
          ),
          ListTile(
            leading: const IconBadge(Icons.ios_share_rounded, size: 40),
            title: const Text('Bagikan struk (PDF)'),
            onTap: () async {
              Navigator.pop(ctx);
              try {
                await PdfHelper.bagikan(_p!);
              } catch (e) {
                if (mounted) snack(context, pesanError(e), error: true);
              }
            },
          ),
          const SizedBox(height: 8),
        ]),
      ),
    );
  }

  Future<void> _hapus() async {
    if (!await konfirmasi(context, 'Hapus pesanan?', 'Pesanan ${_p!.kode} akan dihapus permanen.')) return;
    await DatabaseHelper.instance.deletePesanan(_p!.id!);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _batal() async {
    if (!await konfirmasi(context, 'Batalkan pesanan?', 'Pesanan hanya bisa dibatalkan sebelum diproses.',
        aksi: 'Batalkan')) {
      return;
    }
    await _ubahStatus('Dibatalkan');
  }

  Widget _info(IconData i, String k, String v) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(i, size: 19, color: AppColors.muted),
          const SizedBox(width: 10),
          SizedBox(width: 84, child: Text(k, style: const TextStyle(color: AppColors.muted))),
          Expanded(child: Text(v, style: const TextStyle(fontWeight: FontWeight.w600))),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final p = _p;
    if (p == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: CircularProgressIndicator()));
    }
    final u = widget.user;
    final idx = alurStatus.indexOf(p.status);

    return Scaffold(
      appBar: AppBar(
        title: Text(p.kode),
        actions: [
          if (u.isAdmin)
            IconButton(onPressed: _hapus, icon: const Icon(Icons.delete_outline_rounded), tooltip: 'Hapus'),
        ],
      ),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Kartu(
          child: p.status == 'Dibatalkan'
              ? const Row(children: [
                  Icon(Icons.cancel_rounded, color: AppColors.danger),
                  SizedBox(width: 10),
                  Text('Pesanan ini dibatalkan', style: TextStyle(fontWeight: FontWeight.w700, color: AppColors.danger)),
                ])
              : Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  for (var i = 0; i < alurStatus.length; i++)
                    Expanded(
                      child: Column(children: [
                        CircleAvatar(
                          radius: 17,
                          backgroundColor: i <= idx ? AppColors.primary : AppColors.line,
                          child: Icon(ikonStatus(alurStatus[i]), size: 17, color: i <= idx ? Colors.white : AppColors.muted),
                        ),
                        const SizedBox(height: 6),
                        Text(alurStatus[i],
                            textAlign: TextAlign.center,
                            style: TextStyle(
                                fontSize: 10.5,
                                color: i <= idx ? AppColors.ink : AppColors.muted,
                                fontWeight: i == idx ? FontWeight.w800 : FontWeight.w500)),
                      ]),
                    ),
                ]),
        ),
        Kartu(
          child: Column(children: [
            _info(Icons.person_rounded, 'Pelanggan', p.pelangganNama),
            _info(Icons.phone_rounded, 'No HP', p.pelangganHp.isEmpty ? '-' : p.pelangganHp),
            _info(Icons.event_rounded, 'Tanggal', tanggal(p.tanggal)),
            _info(Icons.badge_rounded, 'Petugas', p.karyawanNama ?? '-'),
            _info(p.metode == 'Antar Jemput' ? Icons.delivery_dining_rounded : Icons.storefront_rounded, 'Metode', p.metode),
            if (p.alamat.isNotEmpty) _info(Icons.place_rounded, 'Alamat', p.alamat),
            if (p.punyaLokasi) ...[
              _info(Icons.my_location_rounded, 'Koordinat',
                  '${p.latitude!.toStringAsFixed(5)}, ${p.longitude!.toStringAsFixed(5)}'),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.map_rounded),
                  label: const Text('Buka di Google Maps'),
                  onPressed: () async {
                    try {
                      await LocationHelper.bukaMaps(p.latitude!, p.longitude!);
                    } catch (e) {
                      if (mounted) snack(context, pesanError(e), error: true);
                    }
                  },
                ),
              ),
            ],
            if (p.catatan.isNotEmpty) _info(Icons.sticky_note_2_rounded, 'Catatan', p.catatan),
          ]),
        ),
        if (p.fotoPath != null && p.fotoPath!.isNotEmpty)
          Kartu(
            padding: const EdgeInsets.all(8),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: FotoView(path: p.fotoPath, height: 190, width: double.infinity),
            ),
          ),
        Kartu(
          child: Column(children: [
            for (final it in p.items)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Row(children: [
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(it.nama, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text('${qtyText(it.qty)} ${it.satuan} x ${rupiah(it.harga)}',
                          style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
                    ]),
                  ),
                  Text(rupiah(it.subtotal), style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            const Divider(height: 22),
            _baris('Subtotal', rupiah(p.subtotal)),
            if (p.diskon > 0) _baris('Diskon ${p.promoKode ?? ''}', '-${rupiah(p.diskon)}', warna: AppColors.ok),
            if (p.ongkir > 0) _baris('Ongkir jemput', rupiah(p.ongkir)),
            const SizedBox(height: 4),
            _baris('Total', rupiah(p.total), tebal: true),
          ]),
        ),
      ]),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(color: Colors.white, border: Border(top: BorderSide(color: AppColors.line))),
          child: Row(children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: _struk,
                icon: const Icon(Icons.receipt_long_rounded),
                label: const Text('Struk'),
              ),
            ),
            if (u.isStaf && p.status != 'Dibatalkan' && p.status != 'Selesai') ...[
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: _pilihStatus,
                  icon: const Icon(Icons.sync_alt_rounded),
                  label: const Text('Ubah Status'),
                ),
              ),
            ] else if (!u.isStaf && p.status == 'Diterima') ...[
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                  onPressed: _batal,
                  icon: const Icon(Icons.close_rounded),
                  label: const Text('Batalkan'),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }

  Widget _baris(String k, String v, {bool tebal = false, Color? warna}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(k, style: TextStyle(fontWeight: tebal ? FontWeight.w800 : FontWeight.w500, fontSize: tebal ? 17 : 14)),
          Text(v,
              style: TextStyle(
                  fontWeight: tebal ? FontWeight.w800 : FontWeight.w600,
                  fontSize: tebal ? 19 : 14,
                  color: warna ?? (tebal ? AppColors.primary : AppColors.ink))),
        ]),
      );
}
