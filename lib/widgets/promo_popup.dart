import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../helpers/database_helper.dart';
import '../helpers/format.dart';
import '../models/promo.dart';
import '../theme/app_theme.dart';

/// Banner popup promosi yang muncul setelah login.
class PromoPopup {
  static Future<void> tampil(BuildContext context) async {
    final promos = await DatabaseHelper.instance.getPromo(hanyaAktif: true);
    if (promos.isEmpty || !context.mounted) return;
    await showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Tutup',
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 380),
      pageBuilder: (_, __, ___) => _PromoDialog(promos: promos),
      transitionBuilder: (_, a, __, child) => FadeTransition(
        opacity: a,
        child: ScaleTransition(
            scale: CurvedAnimation(parent: a, curve: Curves.easeOutBack),
            child: child),
      ),
    );
  }
}

class _PromoDialog extends StatefulWidget {
  final List<Promo> promos;
  const _PromoDialog({required this.promos});
  @override
  State<_PromoDialog> createState() => _PromoDialogState();
}

class _PromoDialogState extends State<_PromoDialog> {
  final _pc = PageController(viewportFraction: 1);
  int _i = 0;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final promos = widget.promos;
    return Center(
      child: Material(
        type: MaterialType.transparency,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 22),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Align(
                alignment: Alignment.centerRight,
                child: IconButton.filled(
                  onPressed: () => Navigator.pop(context),
                  style: IconButton.styleFrom(backgroundColor: Colors.white24),
                  icon: const Icon(Icons.close_rounded, color: Colors.white),
                ),
              ),
              SizedBox(
                height: 380,
                child: PageView.builder(
                  controller: _pc,
                  itemCount: promos.length,
                  onPageChanged: (v) => setState(() => _i = v),
                  itemBuilder: (_, i) => _PromoCard(promo: promos[i]),
                ),
              ),
              const SizedBox(height: 14),
              if (promos.length > 1)
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  for (var d = 0; d < promos.length; d++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      width: d == _i ? 22 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                          color: d == _i ? AppColors.accent : Colors.white54,
                          borderRadius: BorderRadius.circular(8)),
                    ),
                ]),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: AppColors.primary),
                  icon: const Icon(Icons.content_copy_rounded, size: 20),
                  label: const Text('Salin kode & mulai pesan'),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: promos[_i].kode));
                    Navigator.pop(context);
                  },
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

class _PromoCard extends StatelessWidget {
  final Promo promo;
  const _PromoCard({required this.promo});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      decoration: BoxDecoration(
        gradient: AppColors.gradientPromo,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
              color: AppColors.primary.withValues(alpha: .45),
              blurRadius: 30,
              offset: const Offset(0, 14))
        ],
      ),
      child: Stack(children: [
        Positioned(
          right: -30,
          top: -30,
          child: Icon(Icons.water_drop_rounded,
              size: 190, color: Colors.white.withValues(alpha: .10)),
        ),
        Positioned(
          left: -20,
          bottom: -40,
          child: Icon(Icons.auto_awesome_rounded,
              size: 150, color: Colors.white.withValues(alpha: .08)),
        ),
        Padding(
          padding: const EdgeInsets.all(26),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(20)),
              child: const Text('PROMO SPESIAL',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                      letterSpacing: 1)),
            ),
            const Spacer(),
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('${promo.diskonPersen}',
                  style: const TextStyle(
                      color: Colors.white,
                      fontSize: 84,
                      fontWeight: FontWeight.w900,
                      height: 1)),
              const Padding(
                padding: EdgeInsets.only(top: 8, left: 4),
                child: Text('% OFF',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800)),
              ),
            ]),
            const SizedBox(height: 10),
            Text(promo.judul,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(promo.deskripsi,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    color: Colors.white70, fontSize: 13.5, height: 1.35)),
            const Spacer(),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .16),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white54),
              ),
              child: Row(children: [
                const Icon(Icons.local_offer_rounded,
                    color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Text(promo.kode,
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 2,
                        fontSize: 17)),
                const Spacer(),
                if (promo.berlakuSampai != null)
                  Text('s/d ${tanggal(promo.berlakuSampai!, jam: false)}',
                      style:
                          const TextStyle(color: Colors.white70, fontSize: 12)),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}
