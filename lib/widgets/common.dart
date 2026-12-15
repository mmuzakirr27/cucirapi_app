import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../theme/app_theme.dart';

const statusList = [
  'Diterima',
  'Dicuci',
  'Disetrika',
  'Siap Diambil',
  'Selesai',
  'Dibatalkan'
];
const alurStatus = [
  'Diterima',
  'Dicuci',
  'Disetrika',
  'Siap Diambil',
  'Selesai'
];
const metodeBayarList = ['Tunai', 'QRIS', 'Transfer'];

IconData ikonMetodeBayar(String m) {
  switch (m) {
    case 'QRIS':
      return Icons.qr_code_2_rounded;
    case 'Transfer':
      return Icons.account_balance_rounded;
    default:
      return Icons.payments_rounded;
  }
}

Color warnaStatus(String s) {
  switch (s) {
    case 'Diterima':
      return AppColors.primary;
    case 'Dicuci':
      return const Color(0xFF0891B2);
    case 'Disetrika':
      return AppColors.warn;
    case 'Siap Diambil':
      return const Color(0xFF6D5BD0);
    case 'Selesai':
      return AppColors.ok;
    default:
      return AppColors.danger;
  }
}

IconData ikonStatus(String s) {
  switch (s) {
    case 'Diterima':
      return Icons.inbox_rounded;
    case 'Dicuci':
      return Icons.local_laundry_service_rounded;
    case 'Disetrika':
      return Icons.iron_rounded;
    case 'Siap Diambil':
      return Icons.shopping_bag_rounded;
    case 'Selesai':
      return Icons.check_circle_rounded;
    default:
      return Icons.cancel_rounded;
  }
}

void snack(BuildContext c, String m, {bool error = false}) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(
        content: Text(m),
        backgroundColor: error ? AppColors.danger : AppColors.ink));
}

String pesanError(Object e) => e.toString().replaceFirst('Exception: ', '');

Future<bool> konfirmasi(BuildContext c, String judul, String isi,
    {String aksi = 'Hapus'}) async {
  final r = await showDialog<bool>(
    context: c,
    builder: (ctx) => AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      title: Text(judul),
      content: Text(isi),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal')),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
              minimumSize: const Size(90, 44)),
          child: Text(aksi),
        ),
      ],
    ),
  );
  return r ?? false;
}

class AppLogo extends StatelessWidget {
  final double width;
  const AppLogo({super.key, this.width = 200});
  @override
  Widget build(BuildContext context) =>
      Image.asset('assets/images/logo_white.png',
          width: width, fit: BoxFit.contain);
}

/// Ikon bergaya "soft badge": kotak membulat tint + ikon rounded (minimalis & konsisten).
class IconBadge extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const IconBadge(this.icon,
      {super.key, this.color = AppColors.primary, this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: color.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(size * .34),
        ),
        child: Icon(icon, color: color, size: size * .52),
      );
}

class StatusChip extends StatelessWidget {
  final String status;
  const StatusChip(this.status, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = warnaStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
          color: c.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(ikonStatus(status), size: 14, color: c),
        const SizedBox(width: 5),
        Text(status,
            style:
                TextStyle(color: c, fontSize: 12, fontWeight: FontWeight.w700)),
      ]),
    );
  }
}

class BayarChip extends StatelessWidget {
  final String statusBayar;
  final bool compact;
  const BayarChip(this.statusBayar, {super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    final lunas = statusBayar == 'Lunas';
    final c = lunas ? AppColors.ok : AppColors.warn;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(
          lunas ? Icons.verified_rounded : Icons.payments_outlined,
          size: compact ? 12 : 14,
          color: c,
        ),
        SizedBox(width: compact ? 4 : 5),
        Text(
          statusBayar,
          style: TextStyle(
            color: c,
            fontSize: compact ? 11 : 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ]),
    );
  }
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String teks;
  const EmptyState(this.icon, this.teks, {super.key});
  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            IconBadge(icon, size: 72),
            const SizedBox(height: 14),
            Text(teks,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 15)),
          ]),
        ),
      );
}

class SearchField extends StatelessWidget {
  final String hint;
  final ValueChanged<String> onChanged;
  const SearchField({super.key, required this.hint, required this.onChanged});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
        child: TextField(
          onChanged: onChanged,
          decoration: InputDecoration(
              hintText: hint, prefixIcon: const Icon(Icons.search_rounded)),
        ),
      );
}

class Kartu extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  const Kartu(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.onTap});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: onTap,
            child: Ink(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.line),
              ),
              child: child,
            ),
          ),
        ),
      );
}

class FotoView extends StatelessWidget {
  final String? path;
  final double? width, height;
  final BoxFit fit;
  final Widget? placeholder;
  const FotoView(
      {super.key,
      this.path,
      this.width,
      this.height,
      this.fit = BoxFit.cover,
      this.placeholder});

  @override
  Widget build(BuildContext context) {
    final ph = placeholder ?? SizedBox(width: width, height: height);
    if (path == null || path!.isEmpty) return ph;
    if (path!.startsWith('data:image')) {
      try {
        final raw = path!.split(',').last;
        return Image.memory(
          base64Decode(raw),
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (_, __, ___) => ph,
        );
      } catch (_) {
        return ph;
      }
    }
    return kIsWeb
        ? Image.network(path!,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => ph)
        : Image.file(File(path!),
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (_, __, ___) => ph);
  }
}

/// Avatar bulat: foto atau inisial.
class Avatar extends StatelessWidget {
  final String nama;
  final String? foto;
  final double radius;
  const Avatar({super.key, required this.nama, this.foto, this.radius = 24});
  @override
  Widget build(BuildContext context) {
    final inisial = nama.trim().isEmpty ? '?' : nama.trim()[0].toUpperCase();
    final ph = Container(
      color: AppColors.primary.withValues(alpha: .12),
      alignment: Alignment.center,
      child: Text(inisial,
          style: TextStyle(
              color: AppColors.primary,
              fontWeight: FontWeight.w800,
              fontSize: radius * .8)),
    );
    return ClipOval(
        child: SizedBox(
            width: radius * 2,
            height: radius * 2,
            child: FotoView(
                path: foto,
                width: radius * 2,
                height: radius * 2,
                placeholder: ph)));
  }
}

/// Integrasi perangkat: kamera / galeri. Mengembalikan path foto.
Future<String?> pilihFoto(BuildContext context) async {
  final src = await showModalBottomSheet<ImageSource>(
    context: context,
    builder: (ctx) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(
          leading: const IconBadge(Icons.camera_alt_rounded, size: 40),
          title: const Text('Ambil dari kamera'),
          onTap: () => Navigator.pop(ctx, ImageSource.camera),
        ),
        ListTile(
          leading: const IconBadge(Icons.photo_library_rounded, size: 40),
          title: const Text('Pilih dari galeri'),
          onTap: () => Navigator.pop(ctx, ImageSource.gallery),
        ),
        const SizedBox(height: 8),
      ]),
    ),
  );
  if (src == null) return null;
  try {
    final x = await ImagePicker()
        .pickImage(source: src, imageQuality: 70, maxWidth: 1280);
    if (x == null) return null;
    if (kIsWeb) {
      final bytes = await x.readAsBytes();
      return 'data:image/jpeg;base64,${base64Encode(bytes)}';
    }
    final dir = await getApplicationDocumentsDirectory();
    final dest =
        '${dir.path}/foto_${DateTime.now().millisecondsSinceEpoch}.jpg';
    await File(x.path).copy(dest);
    return dest;
  } catch (_) {
    if (context.mounted)
      snack(context, 'Tidak dapat mengakses kamera/galeri', error: true);
    return null;
  }
}

Widget judulSeksi(String t, {Widget? aksi}) => Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      child: Row(children: [
        Expanded(
            child: Text(t,
                style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink))),
        if (aksi != null) aksi,
      ]),
    );
