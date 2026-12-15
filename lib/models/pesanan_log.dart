class PesananLog {
  final int? id;
  final int pesananId;
  final String status;
  final String catatan;
  final String? oleh;
  final String waktu;

  const PesananLog({
    this.id,
    required this.pesananId,
    required this.status,
    this.catatan = '',
    this.oleh,
    required this.waktu,
  });

  factory PesananLog.fromMap(Map<String, Object?> m) => PesananLog(
        id: m['id'] as int?,
        pesananId: m['pesanan_id'] as int,
        status: m['status'] as String,
        catatan: (m['catatan'] ?? '') as String,
        oleh: m['oleh'] as String?,
        waktu: m['waktu'] as String,
      );

  Map<String, Object?> toMap() => {
        'pesanan_id': pesananId,
        'status': status,
        'catatan': catatan,
        'oleh': oleh,
        'waktu': waktu,
      };
}
