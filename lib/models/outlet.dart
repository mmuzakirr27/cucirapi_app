class Outlet {
  final int id;
  final String nama;
  final String alamat;
  final String noWa;
  final int ongkir;
  final bool aktif;

  const Outlet({
    this.id = 1,
    this.nama = 'Cucirapi Laundry Pusat',
    this.alamat = 'Jl. A. Yani Km 4, Banjarmasin',
    this.noWa = '081200000000',
    this.ongkir = 5000,
    this.aktif = true,
  });

  factory Outlet.fromMap(Map<String, Object?> m) => Outlet(
        id: (m['id'] as num?)?.toInt() ?? 1,
        nama: (m['nama'] ?? 'Cucirapi Laundry Pusat') as String,
        alamat: (m['alamat'] ?? '') as String,
        noWa: (m['no_wa'] ?? '') as String,
        ongkir: (m['ongkir'] as num?)?.toInt() ?? 5000,
        aktif: (m['aktif'] ?? 1) == 1,
      );

  Map<String, Object?> toMap({bool includeId = true}) => {
        if (includeId) 'id': id,
        'nama': nama,
        'alamat': alamat,
        'no_wa': noWa,
        'ongkir': ongkir,
        'aktif': aktif ? 1 : 0,
      };
}
