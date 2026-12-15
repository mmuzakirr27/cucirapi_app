class User {
  final int? id;
  final String username, nama, noHp, alamat, role;
  final String? fotoPath;
  final int jumlahPesanan, poin;

  const User({
    this.id,
    required this.username,
    required this.nama,
    this.noHp = '',
    this.alamat = '',
    required this.role,
    this.fotoPath,
    this.jumlahPesanan = 0,
    this.poin = 0,
  });

  bool get isAdmin => role == 'admin';
  bool get isKaryawan => role == 'karyawan';
  bool get isStaf => isAdmin || isKaryawan;
  bool get isPelanggan => role == 'pelanggan';
  String get labelRole =>
      isAdmin ? 'Administrator' : (isKaryawan ? 'Karyawan' : 'Pelanggan');

  factory User.fromMap(Map<String, Object?> m) => User(
        id: m['id'] as int?,
        username: m['username'] as String,
        nama: m['nama'] as String,
        noHp: (m['no_hp'] ?? '') as String,
        alamat: (m['alamat'] ?? '') as String,
        role: m['role'] as String,
        fotoPath: m['foto_path'] as String?,
        jumlahPesanan: (m['jml_pesanan'] ?? 0) as int,
        poin: (m['poin'] as num?)?.toInt() ?? 0,
      );
}
