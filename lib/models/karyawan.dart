class Karyawan {
  int? id, userId;
  String nama, jabatan, noHp, alamat, username;
  int gaji;
  bool aktif;
  String? fotoPath;

  Karyawan({
    this.id,
    this.userId,
    this.nama = '',
    this.jabatan = '',
    this.noHp = '',
    this.alamat = '',
    this.username = '',
    this.gaji = 0,
    this.aktif = true,
    this.fotoPath,
  });

  factory Karyawan.fromMap(Map<String, Object?> m) => Karyawan(
        id: m['id'] as int?,
        userId: m['user_id'] as int?,
        nama: m['nama'] as String,
        jabatan: m['jabatan'] as String,
        noHp: (m['no_hp'] ?? '') as String,
        alamat: (m['alamat'] ?? '') as String,
        username: (m['username'] ?? '') as String,
        gaji: (m['gaji'] ?? 0) as int,
        aktif: (m['aktif'] ?? 1) == 1,
        fotoPath: m['foto_path'] as String?,
      );

  Map<String, Object?> toMap() => {
        'nama': nama,
        'jabatan': jabatan,
        'no_hp': noHp,
        'alamat': alamat,
        'gaji': gaji,
        'aktif': aktif ? 1 : 0,
        'foto_path': fotoPath,
      };
}
