class Outlet {
  final int id;
  final String nama;
  final String alamat;
  final String noWa;
  final int ongkir;

  const Outlet({
    this.id = 1,
    this.nama = 'Cucirapi Laundry',
    this.alamat = 'Banjarmasin',
    this.noWa = '081200000000',
    this.ongkir = 5000,
  });

  factory Outlet.fromMap(Map<String, Object?> m) => Outlet(
        id: (m['id'] as num?)?.toInt() ?? 1,
        nama: (m['nama'] ?? 'Cucirapi Laundry') as String,
        alamat: (m['alamat'] ?? '') as String,
        noWa: (m['no_wa'] ?? '') as String,
        ongkir: (m['ongkir'] as num?)?.toInt() ?? 5000,
      );

  Map<String, Object?> toMap() => {
        'id': id,
        'nama': nama,
        'alamat': alamat,
        'no_wa': noWa,
        'ongkir': ongkir,
      };
}
