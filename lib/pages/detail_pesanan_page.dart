import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
    final wa = PdfHelper.formatNomorWa(_p!.pelangganHp);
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
            leading: const IconBadge(Icons.download_rounded, size: 40),
            title: const Text('Download struk (PDF)'),
            subtitle: const Text('Simpan struk PDF dengan QR Code ke perangkat'),
            onTap: () async {
              Navigator.pop(ctx);
              try {
                final msg = await PdfHelper.download(_p!);
                if (mounted) snack(context, msg);
              } catch (e) {
                if (mounted) snack(context, pesanError(e), error: true);
              }
            },
          ),
          ListTile(
            leading: const IconBadge(Icons.chat_rounded, color: AppColors.ok, size: 40),
            title: const Text('Share ke WhatsApp (wa.me)'),
            subtitle: Text(
              wa.isEmpty
                  ? 'Pilih kontak di WhatsApp'
                  : 'Kirim ringkasan struk ke wa.me/$wa',
            ),
            onTap: () async {
              Navigator.pop(ctx);
              try {
                await PdfHelper.kirimWhatsApp(_p!);
              } catch (e) {
                if (mounted) snack(context, pesanError(e), error: true);
              }
            },
          ),
          ListTile(
            leading: const IconBadge(Icons.ios_share_rounded, size: 40),
            title: const Text('Bagikan struk (PDF)'),
            subtitle: const Text('Kirim file PDF struk ke WhatsApp atau aplikasi lain'),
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

  Future<void> _bukaPelunasan() async {
    final p = _p;
    if (p == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => _DialogPelunasan(
        pesanan: p,
        isStaf: widget.user.isStaf,
      ),
    );
    if (ok == true) {
      await _load();
      if (mounted) {
        final updated = _p;
        snack(
          context,
          updated?.isLunas == true
              ? 'Pembayaran lunas!'
              : 'Metode pembayaran disimpan (${updated?.metodeBayar ?? '-'})',
        );
      }
    }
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
            const Divider(height: 22),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Pembayaran', style: TextStyle(fontWeight: FontWeight.w600)),
              BayarChip(p.statusBayar),
            ]),
            if (p.metodeBayar != null && p.metodeBayar!.isNotEmpty) ...[
              const SizedBox(height: 6),
              _baris('Metode bayar', p.metodeBayar!),
            ],
            if (p.jumlahBayar > 0) _baris('Sudah dibayar', rupiah(p.jumlahBayar)),
            if (!p.isLunas && p.jumlahBayar > 0)
              _baris('Sisa tagihan', rupiah(p.sisaBayar), warna: AppColors.warn),
            if (p.kembalian > 0)
              _baris('Kembalian', rupiah(p.kembalian), warna: AppColors.ok),
            if (p.status != 'Dibatalkan' && !p.isLunas) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: AppColors.ok),
                  onPressed: _bukaPelunasan,
                  icon: const Icon(Icons.payments_rounded),
                  label: Text(
                    u.isStaf ? 'Catat Pembayaran Kasir' : 'Bayar / Pilih Metode',
                  ),
                ),
              ),
            ],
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
            if (u.isStaf && p.status != 'Dibatalkan') ...[
              if (!p.isLunas) ...[
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.ok),
                    onPressed: _bukaPelunasan,
                    icon: const Icon(Icons.payments_rounded),
                    label: Text(p.status == 'Selesai' ? 'Terima Bayar' : 'Kasir'),
                  ),
                ),
              ],
              if (p.status != 'Selesai') ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: p.isLunas ? 2 : 1,
                  child: FilledButton.icon(
                    onPressed: _pilihStatus,
                    icon: const Icon(Icons.sync_alt_rounded),
                    label: Text(p.isLunas ? 'Ubah Status' : 'Status'),
                  ),
                ),
              ],
            ] else if (!u.isStaf && p.status != 'Dibatalkan') ...[
              if (!p.isLunas) ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: p.status == 'Diterima' ? 1 : 2,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.ok),
                    onPressed: _bukaPelunasan,
                    icon: const Icon(Icons.payments_rounded),
                    label: Text(p.status == 'Diterima' ? 'Bayar' : 'Bayar Sekarang'),
                  ),
                ),
              ],
              if (p.status == 'Diterima') ...[
                const SizedBox(width: 8),
                Expanded(
                  flex: p.isLunas ? 2 : 1,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
                    onPressed: _batal,
                    icon: const Icon(Icons.close_rounded),
                    label: Text(p.isLunas ? 'Batalkan' : 'Batal'),
                  ),
                ),
              ],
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

class _DialogPelunasan extends StatefulWidget {
  final Pesanan pesanan;
  final bool isStaf;
  const _DialogPelunasan({required this.pesanan, required this.isStaf});

  @override
  State<_DialogPelunasan> createState() => _DialogPelunasanState();
}

class _DialogPelunasanState extends State<_DialogPelunasan> {
  late String _metode;
  late final TextEditingController _nominalCtrl;
  String? _error;
  bool _saving = false;

  int get _sisaAwal =>
      widget.pesanan.sisaBayar > 0 ? widget.pesanan.sisaBayar : widget.pesanan.total;

  @override
  void initState() {
    super.initState();
    _metode = widget.pesanan.metodeBayar != null &&
            metodeBayarList.contains(widget.pesanan.metodeBayar)
        ? widget.pesanan.metodeBayar!
        : metodeBayarList.first;
    _nominalCtrl = TextEditingController(text: '$_sisaAwal');
  }

  @override
  void dispose() {
    _nominalCtrl.dispose();
    super.dispose();
  }

  int get _nominal => int.tryParse(_nominalCtrl.text.trim()) ?? 0;

  Future<void> _simpan() async {
    late final int totalDibayar;
    late final String statusBayar;

    if (widget.isStaf) {
      final nominal = _nominal;
      if (nominal <= 0) {
        setState(() => _error = 'Masukkan nominal pembayaran lebih dari 0');
        return;
      }
      if (_metode != 'Tunai' && nominal > _sisaAwal) {
        setState(() => _error = 'Nominal $_metode tidak boleh melebihi sisa tagihan');
        return;
      }
      totalDibayar = widget.pesanan.jumlahBayar + nominal;
      statusBayar = totalDibayar >= widget.pesanan.total ? 'Lunas' : 'Belum Lunas';
    } else if (_metode == 'Tunai') {
      totalDibayar = widget.pesanan.jumlahBayar;
      statusBayar = widget.pesanan.statusBayar;
    } else {
      totalDibayar = widget.pesanan.total;
      statusBayar = 'Lunas';
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await DatabaseHelper.instance.updatePembayaran(
        widget.pesanan.id!,
        statusBayar: statusBayar,
        metodeBayar: _metode,
        jumlahBayar: totalDibayar,
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = pesanError(e);
        });
      }
    }
  }

  String get _teksTombol {
    if (widget.isStaf) return 'Catat Bayar';
    if (_metode == 'QRIS') return 'Bayar via QRIS';
    if (_metode == 'Transfer') return 'Konfirmasi Transfer';
    return 'Pilih Tunai';
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.pesanan;
    final totalBaru = p.jumlahBayar + _nominal;
    final lunas = totalBaru >= p.total;
    final kembalian = totalBaru > p.total ? totalBaru - p.total : 0;
    final sisaBaru = p.total > totalBaru ? p.total - totalBaru : 0;

    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(widget.isStaf ? 'Pembayaran Kasir' : 'Bayar Tagihan'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${p.kode} • ${p.pelangganNama}',
              style: const TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.line),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Total Tagihan', style: TextStyle(fontSize: 13)),
                      Text(rupiah(p.total),
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                    ],
                  ),
                  if (p.jumlahBayar > 0) ...[
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Sudah Dibayar', style: TextStyle(fontSize: 13)),
                        Text(rupiah(p.jumlahBayar),
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, color: AppColors.ok)),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Sisa Tagihan', style: TextStyle(fontSize: 13)),
                        Text(rupiah(_sisaAwal),
                            style: const TextStyle(
                                fontWeight: FontWeight.w800, color: AppColors.primary)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            const Text('Metode Pembayaran',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in metodeBayarList)
                  ChoiceChip(
                    avatar: Icon(
                      ikonMetodeBayar(m),
                      size: 16,
                      color: _metode == m ? Colors.white : AppColors.primary,
                    ),
                    label: Text(m),
                    selected: _metode == m,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                      color: _metode == m ? Colors.white : AppColors.ink,
                      fontWeight: FontWeight.w600,
                    ),
                    onSelected: (_) => setState(() {
                      _metode = m;
                      _error = null;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (widget.isStaf) ...[
              TextField(
                controller: _nominalCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  labelText: 'Nominal Diterima',
                  prefixText: 'Rp ',
                  errorText: _error,
                  suffixIcon: TextButton(
                    onPressed: () {
                      _nominalCtrl.text = '$_sisaAwal';
                      setState(() => _error = null);
                    },
                    child: const Text('Pas'),
                  ),
                ),
                onChanged: (_) => setState(() => _error = null),
              ),
              const SizedBox(height: 10),
              if (_nominal > 0)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                    color: (lunas ? AppColors.ok : AppColors.warn).withValues(alpha: .12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    lunas
                        ? (kembalian > 0
                            ? 'Lunas • Kembalian: ${rupiah(kembalian)}'
                            : 'Status akan menjadi Lunas')
                        : 'Sisa setelah bayar: ${rupiah(sisaBaru)} (Belum Lunas)',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: lunas ? AppColors.ok : AppColors.warn,
                    ),
                  ),
                ),
            ] else ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.line),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(children: [
                      Icon(ikonMetodeBayar(_metode), size: 20, color: AppColors.primary),
                      const SizedBox(width: 8),
                      Text(
                        _metode == 'QRIS'
                            ? 'Pembayaran QRIS Cucirapi'
                            : _metode == 'Transfer'
                                ? 'Transfer Bank Cucirapi'
                                : 'Bayar Tunai di Kasir / Kurir',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                    ]),
                    const SizedBox(height: 6),
                    Text(
                      _metode == 'QRIS'
                          ? 'Scan kode QRIS di meja kasir atau aplikasi pembayaran Anda sebesar ${rupiah(_sisaAwal)}, lalu tekan "$_teksTombol".'
                          : _metode == 'Transfer'
                              ? 'Transfer ke BCA 1234567890 a.n. Cucirapi Laundry sebesar ${rupiah(_sisaAwal)}, lalu tekan "$_teksTombol".'
                              : 'Silakan bayar tunai sebesar ${rupiah(_sisaAwal)} langsung ke kasir atau kurir saat pengambilan/pengantaran. Status menjadi Lunas setelah diterima kasir.',
                      style: const TextStyle(fontSize: 12.5, color: AppColors.muted),
                    ),
                  ],
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: 8),
                Text(_error!, style: const TextStyle(color: AppColors.danger, fontSize: 12.5)),
              ],
            ],
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.pop(context, false),
          child: const Text('Batal'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.ok,
            minimumSize: const Size(110, 44),
          ),
          onPressed: _saving ? null : _simpan,
          child: _saving
              ? const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : Text(_teksTombol),
        ),
      ],
    );
  }
}
