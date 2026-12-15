import 'package:flutter/material.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../models/karyawan.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import 'form_karyawan_page.dart';

/// CRUD karyawan (SQLite): daftar + cari + tambah/ubah/hapus.
class KelolaKaryawanPage extends StatefulWidget {
  const KelolaKaryawanPage({super.key});
  @override
  State<KelolaKaryawanPage> createState() => _KelolaKaryawanPageState();
}

class _KelolaKaryawanPageState extends State<KelolaKaryawanPage> {
  String _q = '';
  List<Karyawan> _list = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final r = await DatabaseHelper.instance.getKaryawan(_q);
    if (!mounted) return;
    setState(() {
      _list = r;
      _loading = false;
    });
  }

  Future<void> _buka([Karyawan? k]) async {
    final r = await Navigator.push<bool>(context,
        MaterialPageRoute(builder: (_) => FormKaryawanPage(karyawan: k)));
    if (r == true) {
      _load();
      if (mounted)
        snack(context,
            k == null ? 'Karyawan ditambahkan' : 'Data karyawan diperbarui');
    }
  }

  Future<void> _hapus(Karyawan k) async {
    if (!await konfirmasi(context, 'Hapus karyawan?',
        '${k.nama} dan akun loginnya akan dihapus.')) return;
    try {
      await DatabaseHelper.instance.deleteKaryawan(k);
      _load();
      if (mounted) snack(context, 'Karyawan dihapus');
    } catch (e) {
      if (mounted) snack(context, pesanError(e), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Karyawan')),
      body: Column(children: [
        SearchField(
          hint: 'Cari nama, jabatan, username',
          onChanged: (v) {
            _q = v;
            _load();
          },
        ),
        Expanded(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _list.isEmpty
                  ? const EmptyState(Icons.badge_rounded,
                      'Belum ada karyawan.\nKetuk "Tambah" untuk menambah.')
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
                      itemCount: _list.length,
                      itemBuilder: (_, i) {
                        final k = _list[i];
                        return Kartu(
                          onTap: () => _buka(k),
                          child: Row(children: [
                            Avatar(nama: k.nama, foto: k.fotoPath, radius: 26),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(k.nama,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800)),
                                    Text('${k.jabatan}  -  @${k.username}',
                                        style: const TextStyle(
                                            color: AppColors.muted,
                                            fontSize: 13)),
                                    Text(rupiah(k.gaji),
                                        style: const TextStyle(
                                            color: AppColors.primary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700)),
                                  ]),
                            ),
                            Column(children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color:
                                      (k.aktif ? AppColors.ok : AppColors.muted)
                                          .withValues(alpha: .12),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(k.aktif ? 'Aktif' : 'Nonaktif',
                                    style: TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: k.aktif
                                            ? AppColors.ok
                                            : AppColors.muted)),
                              ),
                              IconButton(
                                onPressed: () => _hapus(k),
                                icon: const Icon(Icons.delete_outline_rounded,
                                    color: AppColors.danger),
                              ),
                            ]),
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
