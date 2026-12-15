import '../helpers/format.dart';

class Promo {
  int? id;
  String judul, deskripsi, kode;
  int diskonPersen;
  String? berlakuSampai; // yyyy-MM-dd
  bool aktif;

  Promo({
    this.id,
    this.judul = '',
    this.deskripsi = '',
    this.kode = '',
    this.diskonPersen = 10,
    this.berlakuSampai,
    this.aktif = true,
  });

  bool get berlaku =>
      aktif &&
      (berlakuSampai == null ||
          berlakuSampai!.isEmpty ||
          berlakuSampai!.compareTo(ymd(DateTime.now())) >= 0);

  factory Promo.fromMap(Map<String, Object?> m) => Promo(
        id: m['id'] as int?,
        judul: m['judul'] as String,
        deskripsi: (m['deskripsi'] ?? '') as String,
        kode: m['kode'] as String,
        diskonPersen: m['diskon_persen'] as int,
        berlakuSampai: m['berlaku_sampai'] as String?,
        aktif: (m['aktif'] ?? 1) == 1,
      );

  Map<String, Object?> toMap() => {
        'judul': judul,
        'deskripsi': deskripsi,
        'kode': kode.toUpperCase(),
        'diskon_persen': diskonPersen,
        'berlaku_sampai': berlakuSampai,
        'aktif': aktif ? 1 : 0,
      };
}
