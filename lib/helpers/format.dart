String two(int n) => n.toString().padLeft(2, '0');
String ymd(DateTime d) => '${d.year}-${two(d.month)}-${two(d.day)}';

String rupiah(num n) {
  final s = n.abs().round().toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write('.');
    b.write(s[i]);
  }
  return '${n < 0 ? '-' : ''}Rp$b';
}

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String tanggal(String iso, {bool jam = true}) {
  final d = DateTime.tryParse(iso);
  if (d == null) return iso;
  final t = '${d.day} ${_bulan[d.month - 1]} ${d.year}';
  return jam ? '$t, ${two(d.hour)}:${two(d.minute)}' : t;
}

String qtyText(double q) =>
    q == q.roundToDouble() ? q.toInt().toString() : q.toStringAsFixed(1);
