import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../models/pesanan.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/pesanan_card.dart';
import 'detail_pesanan_page.dart';

/// Daftar pesanan + pencarian + filter status.
class RiwayatPesananPage extends StatefulWidget {
  final User user;
  const RiwayatPesananPage({super.key, required this.user});
  @override
  State<RiwayatPesananPage> createState() => _RiwayatPesananPageState();
}

class _RiwayatPesananPageState extends State<RiwayatPesananPage> {
  String _q = '', _status = 'Semua';
  List<Pesanan> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final isBelumLunas = _status == 'Belum Lunas';
    final r = await DatabaseHelper.instance.getPesanan(
      pelangganId: widget.user.isPelanggan ? widget.user.id : null,
      q: _q,
      status: (_status == 'Semua' || isBelumLunas) ? null : _status,
      statusBayar: isBelumLunas ? 'Belum Lunas' : null,
    );
    if (!mounted) return;
    setState(() {
      _list = isBelumLunas
          ? r.where((p) => p.status != 'Dibatalkan').toList()
          : r;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.user;
    return Scaffold(
      appBar: AppBar(title: Text(u.isPelanggan ? 'Pesanan Saya' : 'Semua Pesanan')),
      body: Column(children: [
        SearchField(
          hint: u.isPelanggan ? 'Cari kode pesanan' : 'Cari kode, nama, atau no HP',
          onChanged: (v) {
            _q = v;
            _load();
          },
        ),
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            children: [
              for (final s in ['Semua', 'Belum Lunas', ...statusList])
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: ChoiceChip(
                    label: Text(s),
                    selected: _status == s,
                    showCheckmark: false,
                    selectedColor: AppColors.primary,
                    labelStyle: TextStyle(
                        color: _status == s ? Colors.white : AppColors.ink,
                        fontWeight: FontWeight.w600),
                    onSelected: (_) {
                      setState(() => _status = s);
                      _load();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _list.isEmpty
                  ? const EmptyState(Icons.inbox_rounded, 'Tidak ada pesanan yang cocok.')
                  : RefreshIndicator(
                      onRefresh: _load,
                      child: ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                        itemCount: _list.length,
                        itemBuilder: (_, i) => PesananCard(
                          pesanan: _list[i],
                          tampilPelanggan: u.isStaf,
                          onTap: () async {
                            await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => DetailPesananPage(user: u, pesananId: _list[i].id!)));
                            _load();
                          },
                        ),
                      ),
                    ),
        ),
      ]),
    );
  }
}
