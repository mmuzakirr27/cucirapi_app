import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../models/user.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'form_pelanggan_page.dart';

class KelolaPelangganPage extends StatefulWidget {
  const KelolaPelangganPage({super.key});
  @override
  State<KelolaPelangganPage> createState() => _KelolaPelangganPageState();
}

class _KelolaPelangganPageState extends State<KelolaPelangganPage> {
  String _q = '';
  List<User> _list = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DatabaseHelper.instance.getPelanggan(_q);
    if (mounted) setState(() => _list = r);
  }

  Future<void> _buka([User? u]) async {
    final r = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => FormPelangganPage(pelanggan: u)));
    if (r == true) {
      _load();
      if (mounted) {
        snack(context,
            u == null ? 'Pelanggan ditambahkan' : 'Data pelanggan diperbarui');
      }
    }
  }

  Future<void> _hapus(User u) async {
    if (!await konfirmasi(context, 'Hapus pelanggan?',
        '${u.nama} beserta ${u.jumlahPesanan} pesanannya akan dihapus permanen.')) {
      return;
    }
    await DatabaseHelper.instance.deleteUser(u.id!);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pelanggan')),
      body: Column(children: [
        SearchField(
          hint: 'Cari nama, username, no HP',
          onChanged: (v) {
            _q = v;
            _load();
          },
        ),
        Expanded(
          child: _list.isEmpty
              ? const EmptyState(Icons.groups_rounded, 'Belum ada pelanggan.')
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                  itemCount: _list.length,
                  itemBuilder: (_, i) {
                    final u = _list[i];
                    return Kartu(
                      onTap: () => _buka(u),
                      child: Row(children: [
                        Avatar(nama: u.nama, foto: u.fotoPath, radius: 24),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(u.nama,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w800)),
                                Text('${u.noHp}  -  @${u.username}',
                                    style: const TextStyle(
                                        color: AppColors.muted, fontSize: 13)),
                                Text(
                                    '${u.jumlahPesanan} pesanan  •  ${u.poin} poin',
                                    style: const TextStyle(
                                        color: AppColors.primary,
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700)),
                              ]),
                        ),
                        IconButton(
                          onPressed: () => _hapus(u),
                          icon: const Icon(Icons.delete_outline_rounded,
                              color: AppColors.danger),
                        ),
                      ]),
                    );
                  },
                ),
        ),
      ]),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _buka(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah'),
      ),
    );
  }
}
