const kategoriPengeluaranList = [
  'Operasional',
  'Detergen & Pewangi',
  'Listrik & Air',
  'Gaji Karyawan',
  'Lainnya',
];

class Pengeluaran {
  int? id, karyawanId;
  String judul, kategori, tanggal, catatan;
  String? karyawanNama;
  int nominal;

  Pengeluaran({
    this.id,
    required this.judul,
    required this.kategori,
    required this.nominal,
    required this.tanggal,
    this.catatan = '',
    this.karyawanId,
    this.karyawanNama,
  });

  factory Pengeluaran.fromMap(Map<String, Object?> m) => Pengeluaran(
        id: m['id'] as int?,
        judul: m['judul'] as String,
        kategori: m['kategori'] as String,
        nominal: (m['nominal'] as num).toInt(),
        tanggal: m['tanggal'] as String,
        catatan: (m['catatan'] ?? '') as String,
        karyawanId: m['karyawan_id'] as int?,
        karyawanNama: m['karyawan_nama'] as String?,
      );

  Map<String, Object?> toMap() => {
        'judul': judul.trim(),
        'kategori': kategori,
        'nominal': nominal,
        'tanggal': tanggal,
        'catatan': catatan.trim(),
        'karyawan_id': karyawanId,
      };
}
