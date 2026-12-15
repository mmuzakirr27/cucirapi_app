import 'pesanan_log.dart';

class PesananItem {
  int? id, layananId, estimasiHari;
  String nama, satuan;
  double qty;
  int harga;

  PesananItem({
    this.id,
    this.layananId,
    this.estimasiHari,
    required this.nama,
    required this.satuan,
    required this.qty,
    required this.harga,
  });

  int get subtotal => (qty * harga).round();

  factory PesananItem.fromMap(Map<String, Object?> m) => PesananItem(
        id: m['id'] as int?,
        layananId: m['layanan_id'] as int?,
        nama: m['nama_layanan'] as String,
        satuan: m['satuan'] as String,
        qty: (m['qty'] as num).toDouble(),
        harga: m['harga'] as int,
      );

  Map<String, Object?> toMap(int pesananId) => {
        'pesanan_id': pesananId,
        'layanan_id': layananId,
        'nama_layanan': nama,
        'satuan': satuan,
        'qty': qty,
        'harga': harga,
        'subtotal': subtotal,
      };
}

class Pesanan {
  int? id, karyawanId, rating;
  String kode,
      pelangganNama,
      pelangganHp,
      tanggal,
      status,
      metode,
      alamat,
      catatan;
  String statusBayar;
  int pelangganId, diskon, ongkir, total, jumlahBayar, poinDipakai, poinDidapat;
  String? karyawanNama,
      fotoPath,
      promoKode,
      metodeBayar,
      estimasiSelesai,
      ulasan,
      ulasanAt;
  double? latitude, longitude;
  List<PesananItem> items;
  List<PesananLog> logs;

  Pesanan({
    this.id,
    this.kode = '',
    required this.pelangganId,
    this.pelangganNama = '',
    this.pelangganHp = '',
    this.karyawanId,
    this.karyawanNama,
    this.tanggal = '',
    this.estimasiSelesai,
    this.status = 'Diterima',
    this.metode = 'Antar Sendiri',
    this.alamat = '',
    this.catatan = '',
    this.latitude,
    this.longitude,
    this.fotoPath,
    this.promoKode,
    this.diskon = 0,
    this.ongkir = 0,
    this.total = 0,
    this.statusBayar = 'Belum Lunas',
    this.metodeBayar,
    this.jumlahBayar = 0,
    this.poinDipakai = 0,
    this.poinDidapat = 0,
    this.rating,
    this.ulasan,
    this.ulasanAt,
    List<PesananItem>? items,
    List<PesananLog>? logs,
  })  : items = items ?? [],
        logs = logs ?? [];

  int get subtotal => items.fold(0, (s, i) => s + i.subtotal);
  bool get punyaLokasi => latitude != null && longitude != null;
  bool get isLunas => statusBayar == 'Lunas';
  bool get sudahDiulas => rating != null && rating! > 0;
  int get sisaBayar => total > jumlahBayar ? total - jumlahBayar : 0;
  int get kembalian => jumlahBayar > total ? jumlahBayar - total : 0;

  static DateTime hitungEstimasiSelesai(
    DateTime mulai,
    Iterable<int> estimasiHariList,
  ) {
    var maksHari = 0;
    for (final h in estimasiHariList) {
      if (h > maksHari) maksHari = h;
    }
    if (maksHari <= 0) maksHari = 2;
    return mulai.add(Duration(days: maksHari));
  }

  factory Pesanan.fromMap(Map<String, Object?> m) => Pesanan(
        id: m['id'] as int?,
        kode: m['kode'] as String,
        pelangganId: m['pelanggan_id'] as int,
        pelangganNama: (m['pelanggan_nama'] ?? '') as String,
        pelangganHp: (m['pelanggan_hp'] ?? '') as String,
        karyawanId: m['karyawan_id'] as int?,
        karyawanNama: m['karyawan_nama'] as String?,
        tanggal: m['tanggal'] as String,
        estimasiSelesai: m['estimasi_selesai'] as String?,
        status: m['status'] as String,
        metode: m['metode'] as String,
        alamat: (m['alamat'] ?? '') as String,
        catatan: (m['catatan'] ?? '') as String,
        latitude: (m['latitude'] as num?)?.toDouble(),
        longitude: (m['longitude'] as num?)?.toDouble(),
        fotoPath: m['foto_path'] as String?,
        promoKode: m['promo_kode'] as String?,
        diskon: (m['diskon'] ?? 0) as int,
        ongkir: (m['ongkir'] ?? 0) as int,
        total: m['total'] as int,
        statusBayar: (m['status_bayar'] ?? 'Belum Lunas') as String,
        metodeBayar: m['metode_bayar'] as String?,
        jumlahBayar: (m['jumlah_bayar'] as num?)?.toInt() ?? 0,
        poinDipakai: (m['poin_dipakai'] as num?)?.toInt() ?? 0,
        poinDidapat: (m['poin_didapat'] as num?)?.toInt() ?? 0,
        rating: (m['rating'] as num?)?.toInt(),
        ulasan: m['ulasan'] as String?,
        ulasanAt: m['ulasan_at'] as String?,
      );
}
