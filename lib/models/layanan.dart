class Layanan {
  int? id;
  String nama, satuan;
  int harga, estimasiHari;
  bool aktif;

  Layanan({
    this.id,
    this.nama = '',
    this.satuan = 'kg',
    this.harga = 0,
    this.estimasiHari = 2,
    this.aktif = true,
  });

  factory Layanan.fromMap(Map<String, Object?> m) => Layanan(
        id: m['id'] as int?,
        nama: m['nama'] as String,
        satuan: m['satuan'] as String,
        harga: m['harga'] as int,
        estimasiHari: (m['estimasi_hari'] ?? 2) as int,
        aktif: (m['aktif'] ?? 1) == 1,
      );

  Map<String, Object?> toMap() => {
        'nama': nama,
        'satuan': satuan,
        'harga': harga,
        'estimasi_hari': estimasiHari,
        'aktif': aktif ? 1 : 0,
      };
}
