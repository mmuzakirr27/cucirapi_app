import 'package:flutter/material.dart';

import '../helpers/session_helper.dart';
import '../models/user.dart';
import '../widgets/promo_popup.dart';
import 'dashboard_page.dart';
import 'form_pesanan_page.dart';
import 'kelola_page.dart';
import 'profil_page.dart';
import 'riwayat_pesanan_page.dart';

/// Navigasi bawah (Thumb Zone) + FAB "Pesanan Baru" di jangkauan jempol.
class MainNavigationPage extends StatefulWidget {
  const MainNavigationPage({super.key});
  @override
  State<MainNavigationPage> createState() => _MainNavigationPageState();
}

class _MainNavigationPageState extends State<MainNavigationPage> {
  int _i = 0;
  int _v = 0; // naik tiap ada perubahan data -> halaman di-refresh

  User get _u => AppSession.user!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (AppSession.promoShown || !mounted) return;
      AppSession.promoShown = true;
      await PromoPopup.tampil(context);
    });
  }

  Future<void> _pesananBaru() async {
    final r = await Navigator.push<bool>(
        context, MaterialPageRoute(builder: (_) => FormPesananPage(user: _u)));
    if (r == true && mounted) setState(() => _v++);
  }

  @override
  Widget build(BuildContext context) {
    final staf = _u.isStaf;
    final pages = staf
        ? <Widget>[
            DashboardPage(key: ValueKey('d$_v'), user: _u, onLihatPesanan: () => setState(() => _i = 1)),
            RiwayatPesananPage(key: ValueKey('r$_v'), user: _u),
            KelolaPage(user: _u),
            ProfilPage(user: _u, onChanged: () => setState(() {})),
          ]
        : <Widget>[
            DashboardPage(key: ValueKey('d$_v'), user: _u, onLihatPesanan: () => setState(() => _i = 1)),
            RiwayatPesananPage(key: ValueKey('r$_v'), user: _u),
            ProfilPage(user: _u, onChanged: () => setState(() {})),
          ];
    final tabs = staf
        ? const [
            [Icons.home_outlined, Icons.home_rounded, 'Beranda'],
            [Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Pesanan'],
            [Icons.apps_rounded, Icons.apps_rounded, 'Kelola'],
            [Icons.person_outline_rounded, Icons.person_rounded, 'Profil'],
          ]
        : const [
            [Icons.home_outlined, Icons.home_rounded, 'Beranda'],
            [Icons.receipt_long_outlined, Icons.receipt_long_rounded, 'Pesanan Saya'],
            [Icons.person_outline_rounded, Icons.person_rounded, 'Profil'],
          ];

    return Scaffold(
      body: pages[_i],
      floatingActionButton: _i <= 1
          ? FloatingActionButton.extended(
              onPressed: _pesananBaru,
              icon: const Icon(Icons.add_rounded),
              label: const Text('Pesanan Baru', style: TextStyle(fontWeight: FontWeight.w700)),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _i,
        onDestinationSelected: (v) => setState(() => _i = v),
        destinations: [
          for (final t in tabs)
            NavigationDestination(
              icon: Icon(t[0] as IconData),
              selectedIcon: Icon(t[1] as IconData),
              label: t[2] as String,
            ),
        ],
      ),
    );
  }
}
