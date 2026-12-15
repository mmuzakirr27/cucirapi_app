import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/karyawan.dart';
import '../models/layanan.dart';
import '../models/outlet.dart';
import '../models/pengeluaran.dart';
import '../models/pesanan.dart';
import '../models/pesanan_log.dart';
import '../models/promo.dart';
import '../models/user.dart';
import 'format.dart';

/// Seluruh akses SQLite Cucirapi.
/// Tabel: users, karyawan, layanan, pesanan, pesanan_item, pesanan_log, promo, pengeluaran, pengaturan_outlet
/// Relasi: karyawan->users, pesanan->users/karyawan, pesanan_item->pesanan/layanan, pesanan_log->pesanan, pengeluaran->karyawan
/// Versi DB 6 (v1 -> v2 -> v3 -> v4 -> v5 -> v6).
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const int _version = 6;
  Database? _db;

  Future<Database> get db async => _db ??= await _open();

  static String hash(String pw) =>
      sha256.convert(utf8.encode('cucirapi::$pw')).toString();

  Future<Database> _open() async {
    const dbName = 'cucirapi.db';
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWebNoWebWorker;
    }
    final path = kIsWeb ? dbName : p.join(await getDatabasesPath(), dbName);

    return openDatabase(
      path,
      version: _version,
      onConfigure: (d) async {
        await d.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (d, v) async {
        await _createV1(d);
        await _migrateV2(d);
        await _migrateV3(d);
        await _migrateV4(d);
        await _migrateV5(d);
        await _migrateV6(d);
        await _seed(d);
      },
      onUpgrade: (d, oldV, newV) async {
        if (oldV < 2) await _migrateV2(d);
        if (oldV < 3) await _migrateV3(d);
        if (oldV < 4) await _migrateV4(d);
        if (oldV < 5) await _migrateV5(d);
        if (oldV < 6) await _migrateV6(d);
      },
    );
  }

  Future<void> _createV1(Database d) async {
    await d.execute('''CREATE TABLE users(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      username TEXT NOT NULL UNIQUE,
      password TEXT NOT NULL,
      nama TEXT NOT NULL,
      no_hp TEXT, alamat TEXT,
      role TEXT NOT NULL,
      foto_path TEXT,
      created_at TEXT NOT NULL)''');
    await d.execute('''CREATE TABLE karyawan(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      user_id INTEGER NOT NULL UNIQUE,
      nama TEXT NOT NULL, jabatan TEXT NOT NULL,
      no_hp TEXT, alamat TEXT,
      gaji INTEGER NOT NULL DEFAULT 0,
      aktif INTEGER NOT NULL DEFAULT 1,
      foto_path TEXT,
      FOREIGN KEY(user_id) REFERENCES users(id) ON DELETE CASCADE)''');
    await d.execute('''CREATE TABLE layanan(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nama TEXT NOT NULL, satuan TEXT NOT NULL,
      harga INTEGER NOT NULL,
      estimasi_hari INTEGER NOT NULL DEFAULT 2,
      aktif INTEGER NOT NULL DEFAULT 1)''');
    await d.execute('''CREATE TABLE pesanan(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      kode TEXT NOT NULL UNIQUE,
      pelanggan_id INTEGER NOT NULL,
      karyawan_id INTEGER,
      tanggal TEXT NOT NULL,
      status TEXT NOT NULL,
      metode TEXT NOT NULL,
      alamat TEXT, catatan TEXT, promo_kode TEXT,
      diskon INTEGER NOT NULL DEFAULT 0,
      total INTEGER NOT NULL,
      FOREIGN KEY(pelanggan_id) REFERENCES users(id) ON DELETE CASCADE,
      FOREIGN KEY(karyawan_id) REFERENCES karyawan(id) ON DELETE SET NULL)''');
    await d.execute('''CREATE TABLE pesanan_item(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      pesanan_id INTEGER NOT NULL,
      layanan_id INTEGER,
      nama_layanan TEXT NOT NULL, satuan TEXT NOT NULL,
      qty REAL NOT NULL, harga INTEGER NOT NULL, subtotal INTEGER NOT NULL,
      FOREIGN KEY(pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE,
      FOREIGN KEY(layanan_id) REFERENCES layanan(id) ON DELETE SET NULL)''');
    await d.execute('CREATE INDEX idx_pesanan_pelanggan ON pesanan(pelanggan_id)');
  }

  /// Migrasi v1 -> v2: lokasi GPS, foto, ongkir pada pesanan + tabel promo.
  Future<void> _migrateV2(Database d) async {
    await d.execute('ALTER TABLE pesanan ADD COLUMN latitude REAL');
    await d.execute('ALTER TABLE pesanan ADD COLUMN longitude REAL');
    await d.execute('ALTER TABLE pesanan ADD COLUMN foto_path TEXT');
    await d.execute('ALTER TABLE pesanan ADD COLUMN ongkir INTEGER NOT NULL DEFAULT 0');
    await d.execute('''CREATE TABLE promo(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      judul TEXT NOT NULL, deskripsi TEXT,
      kode TEXT NOT NULL UNIQUE,
      diskon_persen INTEGER NOT NULL,
      berlaku_sampai TEXT,
      aktif INTEGER NOT NULL DEFAULT 1)''');
    final sampai = ymd(DateTime.now().add(const Duration(days: 90)));
    await d.insert('promo', {
      'judul': 'Diskon Pelanggan Baru',
      'deskripsi': 'Cuci pertama kamu lebih hemat. Berlaku untuk semua layanan.',
      'kode': 'CUCIBARU',
      'diskon_persen': 20,
      'berlaku_sampai': sampai,
      'aktif': 1,
    });
    await d.insert('promo', {
      'judul': 'Cuci Hemat Akhir Pekan',
      'deskripsi': 'Laundry kiloan lebih murah setiap Sabtu & Minggu.',
      'kode': 'WEEKEND10',
      'diskon_persen': 10,
      'berlaku_sampai': sampai,
      'aktif': 1,
    });
  }

  /// Migrasi v2 -> v3: kolom pembayaran kasir pada pesanan.
  Future<void> _migrateV3(Database d) async {
    await d.execute(
        "ALTER TABLE pesanan ADD COLUMN status_bayar TEXT NOT NULL DEFAULT 'Belum Lunas'");
    await d.execute('ALTER TABLE pesanan ADD COLUMN metode_bayar TEXT');
    await d.execute(
        'ALTER TABLE pesanan ADD COLUMN jumlah_bayar INTEGER NOT NULL DEFAULT 0');
  }

  /// Migrasi v3 -> v4: tabel pengeluaran & poin loyalitas pelanggan.
  Future<void> _migrateV4(Database d) async {
    await d.execute('''CREATE TABLE pengeluaran(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      judul TEXT NOT NULL,
      kategori TEXT NOT NULL,
      nominal INTEGER NOT NULL,
      tanggal TEXT NOT NULL,
      catatan TEXT,
      karyawan_id INTEGER,
      FOREIGN KEY(karyawan_id) REFERENCES karyawan(id) ON DELETE SET NULL)''');
    await d.execute('ALTER TABLE users ADD COLUMN poin INTEGER NOT NULL DEFAULT 0');
    await d.execute(
        'ALTER TABLE pesanan ADD COLUMN poin_dipakai INTEGER NOT NULL DEFAULT 0');
    await d.execute(
        'ALTER TABLE pesanan ADD COLUMN poin_didapat INTEGER NOT NULL DEFAULT 0');
  }

  /// Migrasi v4 -> v5: pesanan_log, estimasi_selesai, ulasan/rating, pengaturan_outlet.
  Future<void> _migrateV5(Database d) async {
    await d.execute('''CREATE TABLE pesanan_log(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      pesanan_id INTEGER NOT NULL,
      status TEXT NOT NULL,
      catatan TEXT,
      oleh TEXT,
      waktu TEXT NOT NULL,
      FOREIGN KEY(pesanan_id) REFERENCES pesanan(id) ON DELETE CASCADE)''');
    await d.execute(
        'CREATE INDEX idx_pesanan_log_pesanan ON pesanan_log(pesanan_id)');
    await d.execute('ALTER TABLE pesanan ADD COLUMN estimasi_selesai TEXT');
    await d.execute('ALTER TABLE pesanan ADD COLUMN rating INTEGER');
    await d.execute('ALTER TABLE pesanan ADD COLUMN ulasan TEXT');
    await d.execute('ALTER TABLE pesanan ADD COLUMN ulasan_at TEXT');
    await d.execute('''CREATE TABLE pengaturan_outlet(
      id INTEGER PRIMARY KEY CHECK (id = 1),
      nama TEXT NOT NULL,
      alamat TEXT NOT NULL,
      no_wa TEXT NOT NULL,
      ongkir INTEGER NOT NULL DEFAULT 5000)''');
    await d.insert(
      'pengaturan_outlet',
      {
        'id': 1,
        'nama': 'Cucirapi Laundry Pusat',
        'alamat': 'Jl. A. Yani Km 4, Banjarmasin',
        'no_wa': '081200000000',
        'ongkir': 5000,
      },
      conflictAlgorithm: ConflictAlgorithm.ignore,
    );
  }

  /// Migrasi v5 -> v6: multi-outlet & data dummy (2 karyawan, 2 pelanggan, 2 outlet).
  Future<void> _migrateV6(Database d) async {
    final existingOutlets = await d.query('pengaturan_outlet');
    await d.execute('''CREATE TABLE pengaturan_outlet_new(
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      nama TEXT NOT NULL,
      alamat TEXT NOT NULL,
      no_wa TEXT NOT NULL,
      ongkir INTEGER NOT NULL DEFAULT 5000,
      aktif INTEGER NOT NULL DEFAULT 1)''');
    for (var i = 0; i < existingOutlets.length; i++) {
      final row = existingOutlets[i];
      await d.insert('pengaturan_outlet_new', {
        'id': row['id'],
        'nama': row['nama'],
        'alamat': row['alamat'],
        'no_wa': row['no_wa'],
        'ongkir': row['ongkir'],
        'aktif': i == 0 ? 1 : 0,
      });
    }
    await d.execute('DROP TABLE pengaturan_outlet');
    await d.execute('ALTER TABLE pengaturan_outlet_new RENAME TO pengaturan_outlet');
    await _seedDummy(d);
  }

  Future<void> _seedDummy(Database d) async {
    final now = DateTime.now().toIso8601String();

    // 2 Dummy Outlet
    final outlets = await d.query('pengaturan_outlet', orderBy: 'id ASC');
    if (outlets.isEmpty) {
      await d.insert('pengaturan_outlet', {
        'nama': 'Cucirapi Laundry Pusat',
        'alamat': 'Jl. A. Yani Km 4, Banjarmasin',
        'no_wa': '081200000000',
        'ongkir': 5000,
        'aktif': 1,
      });
    }
    if ((await d.query('pengaturan_outlet')).length < 2) {
      await d.insert('pengaturan_outlet', {
        'nama': 'Cucirapi Cabang Kayu Tangi',
        'alamat': 'Jl. Brigjen Hasan Basri No. 12, Banjarmasin',
        'no_wa': '081299998888',
        'ongkir': 7000,
        'aktif': 0,
      });
    }

    // 2 Dummy Karyawan
    final dummyKaryawan = [
      {
        'username': 'budi',
        'pw': 'budi123',
        'nama': 'Budi Santoso',
        'jabatan': 'Operator Cuci',
        'no_hp': '081211112222',
        'alamat': 'Jl. Veteran No. 10, Banjarmasin',
        'gaji': 2500000,
      },
      {
        'username': 'siti',
        'pw': 'siti123',
        'nama': 'Siti Aminah',
        'jabatan': 'Kasir & Setrika',
        'no_hp': '081233334444',
        'alamat': 'Jl. Pangeran Antasari No. 25, Banjarmasin',
        'gaji': 2300000,
      },
    ];
    for (final k in dummyKaryawan) {
      final uname = k['username'] as String;
      final ada = await d.query('users',
          columns: ['id'], where: 'LOWER(username)=?', whereArgs: [uname], limit: 1);
      if (ada.isNotEmpty) continue;
      final uid = await d.insert('users', {
        'username': uname,
        'password': hash(k['pw'] as String),
        'nama': k['nama'],
        'no_hp': k['no_hp'],
        'alamat': k['alamat'],
        'role': 'karyawan',
        'created_at': now,
      });
      await d.insert('karyawan', {
        'user_id': uid,
        'nama': k['nama'],
        'jabatan': k['jabatan'],
        'no_hp': k['no_hp'],
        'alamat': k['alamat'],
        'gaji': k['gaji'],
        'aktif': 1,
      });
    }

    // 2 Dummy Pelanggan
    final dummyPelanggan = [
      {
        'username': 'andi',
        'pw': 'andi123',
        'nama': 'Andi Wijaya',
        'no_hp': '085211112222',
        'alamat': 'Jl. Sutoyo S No. 15, Banjarmasin',
        'poin': 10,
      },
      {
        'username': 'rina',
        'pw': 'rina123',
        'nama': 'Rina Marlina',
        'no_hp': '085233334444',
        'alamat': 'Jl. Sultan Adam No. 8, Banjarmasin',
        'poin': 5,
      },
    ];
    for (final pl in dummyPelanggan) {
      final uname = pl['username'] as String;
      final ada = await d.query('users',
          columns: ['id'], where: 'LOWER(username)=?', whereArgs: [uname], limit: 1);
      if (ada.isNotEmpty) continue;
      await d.insert('users', {
        'username': uname,
        'password': hash(pl['pw'] as String),
        'nama': pl['nama'],
        'no_hp': pl['no_hp'],
        'alamat': pl['alamat'],
        'role': 'pelanggan',
        'poin': pl['poin'],
        'created_at': now,
      });
    }
  }

  Future<void> _seed(Database d) async {
    await d.insert('users', {
      'username': 'admin',
      'password': hash('admin123'),
      'nama': 'Admin Cucirapi',
      'no_hp': '081200000000',
      'alamat': 'Banjarmasin',
      'role': 'admin',
      'created_at': DateTime.now().toIso8601String(),
    });
    final data = [
      ['Cuci Kiloan', 'kg', 6000, 3],
      ['Cuci + Setrika', 'kg', 8000, 3],
      ['Setrika Saja', 'kg', 5000, 2],
      ['Cuci Express (6 jam)', 'kg', 12000, 1],
      ['Bedcover', 'pcs', 30000, 4],
      ['Selimut', 'pcs', 20000, 3],
      ['Sepatu', 'pcs', 25000, 3],
    ];
    for (final l in data) {
      await d.insert('layanan', {
        'nama': l[0],
        'satuan': l[1],
        'harga': l[2],
        'estimasi_hari': l[3],
        'aktif': 1,
      });
    }
  }

  // ===================== AUTH & AKUN =====================
  Future<User?> login(String username, String password) async {
    final r = await (await db).query('users',
        where: 'LOWER(username)=? AND password=?',
        whereArgs: [username.trim().toLowerCase(), hash(password)],
        limit: 1);
    return r.isEmpty ? null : User.fromMap(r.first);
  }

  Future<User?> getUserById(int id) async {
    final r = await (await db).query('users', where: 'id=?', whereArgs: [id], limit: 1);
    return r.isEmpty ? null : User.fromMap(r.first);
  }

  Future<bool> usernameAda(String username, {int? exceptId}) async {
    final r = await (await db).query('users',
        columns: ['id'],
        where: exceptId == null ? 'LOWER(username)=?' : 'LOWER(username)=? AND id<>?',
        whereArgs: exceptId == null
            ? [username.trim().toLowerCase()]
            : [username.trim().toLowerCase(), exceptId]);
    return r.isNotEmpty;
  }

  Future<int> daftarPelanggan({
    required String nama,
    required String noHp,
    required String alamat,
    required String username,
    required String password,
  }) async {
    return (await db).insert('users', {
      'username': username.trim().toLowerCase(),
      'password': hash(password),
      'nama': nama.trim(),
      'no_hp': noHp.trim(),
      'alamat': alamat.trim(),
      'role': 'pelanggan',
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  /// Ganti password lewat verifikasi username + nomor HP terdaftar.
  Future<bool> resetPassword(String username, String noHp, String baru) async {
    final d = await db;
    final r = await d.query('users',
        columns: ['id'],
        where: 'LOWER(username)=? AND no_hp=?',
        whereArgs: [username.trim().toLowerCase(), noHp.trim()],
        limit: 1);
    if (r.isEmpty) return false;
    await d.update('users', {'password': hash(baru)},
        where: 'id=?', whereArgs: [r.first['id']]);
    return true;
  }

  Future<bool> ubahPassword(int id, String lama, String baru) async {
    final d = await db;
    final r = await d.query('users',
        columns: ['id'], where: 'id=? AND password=?', whereArgs: [id, hash(lama)]);
    if (r.isEmpty) return false;
    await d.update('users', {'password': hash(baru)}, where: 'id=?', whereArgs: [id]);
    return true;
  }

  Future<void> updateProfil(int id,
      {String? nama, String? noHp, String? alamat, String? fotoPath}) async {
    final v = <String, Object?>{
      if (nama != null) 'nama': nama,
      if (noHp != null) 'no_hp': noHp,
      if (alamat != null) 'alamat': alamat,
      if (fotoPath != null) 'foto_path': fotoPath,
    };
    if (v.isEmpty) return;
    await (await db).transaction((txn) async {
      await txn.update('users', v, where: 'id=?', whereArgs: [id]);
      await txn.update('karyawan', v, where: 'user_id=?', whereArgs: [id]);
    });
  }

  // ===================== KARYAWAN (CRUD) =====================
  Future<List<Karyawan>> getKaryawan([String q = '', bool hanyaAktif = false]) async {
    final l = '%${q.trim()}%';
    final aktifClause = hanyaAktif ? 'AND k.aktif = 1' : '';
    final r = await (await db).rawQuery('''
      SELECT k.*, u.username FROM karyawan k
      JOIN users u ON u.id = k.user_id
      WHERE (k.nama LIKE ? OR k.jabatan LIKE ? OR u.username LIKE ? OR k.no_hp LIKE ?)
      $aktifClause
      ORDER BY k.nama COLLATE NOCASE''', [l, l, l, l]);
    return r.map(Karyawan.fromMap).toList();
  }

  Future<Karyawan?> getKaryawanByUserId(int userId) async {
    final r = await (await db).rawQuery('''
      SELECT k.*, u.username FROM karyawan k
      JOIN users u ON u.id = k.user_id
      WHERE k.user_id = ? LIMIT 1''', [userId]);
    return r.isEmpty ? null : Karyawan.fromMap(r.first);
  }

  Future<void> insertKaryawan(Karyawan k, String password) async {
    await (await db).transaction((txn) async {
      final uid = await txn.insert('users', {
        'username': k.username.trim().toLowerCase(),
        'password': hash(password),
        'nama': k.nama,
        'no_hp': k.noHp,
        'alamat': k.alamat,
        'role': 'karyawan',
        'foto_path': k.fotoPath,
        'created_at': DateTime.now().toIso8601String(),
      });
      await txn.insert('karyawan', {...k.toMap(), 'user_id': uid});
    });
  }

  Future<void> updateKaryawan(Karyawan k, {String? passwordBaru}) async {
    await (await db).transaction((txn) async {
      await txn.update('karyawan', k.toMap(), where: 'id=?', whereArgs: [k.id]);
      await txn.update(
        'users',
        {
          'nama': k.nama,
          'no_hp': k.noHp,
          'alamat': k.alamat,
          'foto_path': k.fotoPath,
          if (passwordBaru != null && passwordBaru.isNotEmpty)
            'password': hash(passwordBaru),
        },
        where: 'id=?',
        whereArgs: [k.userId],
      );
    });
  }

  Future<void> deleteKaryawan(Karyawan k) async {
    await (await db).transaction((txn) async {
      final aktif = Sqflite.firstIntValue(await txn.rawQuery(
            "SELECT COUNT(*) FROM pesanan WHERE karyawan_id=? AND status IN ('Diterima','Dicuci','Disetrika','Siap Diambil')",
            [k.id],
          )) ??
          0;
      if (aktif > 0) {
        throw Exception('Karyawan masih menangani $aktif pesanan aktif');
      }
      await txn.update('pesanan', {'karyawan_id': null},
          where: 'karyawan_id=?', whereArgs: [k.id]);
      await txn.delete('karyawan', where: 'id=?', whereArgs: [k.id]);
      if (k.userId != null) {
        await txn.delete('users', where: 'id=?', whereArgs: [k.userId]);
      }
    });
  }

  // ===================== LAYANAN (CRUD) =====================
  Future<List<Layanan>> getLayanan({String q = '', bool hanyaAktif = false}) async {
    final r = await (await db).query('layanan',
        where: hanyaAktif ? 'nama LIKE ? AND aktif=1' : 'nama LIKE ?',
        whereArgs: ['%${q.trim()}%'],
        orderBy: 'nama COLLATE NOCASE');
    return r.map(Layanan.fromMap).toList();
  }

  Future<void> simpanLayanan(Layanan l) async {
    final d = await db;
    if (l.id == null) {
      await d.insert('layanan', l.toMap());
    } else {
      await d.update('layanan', l.toMap(), where: 'id=?', whereArgs: [l.id]);
    }
  }

  Future<void> deleteLayanan(int id) async {
    await (await db).transaction((txn) async {
      await txn.update('pesanan_item', {'layanan_id': null},
          where: 'layanan_id=?', whereArgs: [id]);
      await txn.delete('layanan', where: 'id=?', whereArgs: [id]);
    });
  }

  // ===================== PELANGGAN =====================
  Future<List<User>> getPelanggan([String q = '']) async {
    final l = '%${q.trim()}%';
    final r = await (await db).rawQuery('''
      SELECT u.*, (SELECT COUNT(*) FROM pesanan p WHERE p.pelanggan_id=u.id) AS jml_pesanan
      FROM users u
      WHERE u.role='pelanggan' AND (u.nama LIKE ? OR u.username LIKE ? OR u.no_hp LIKE ?)
      ORDER BY u.nama COLLATE NOCASE''', [l, l, l]);
    return r.map(User.fromMap).toList();
  }

  Future<void> updatePelanggan(User u, {String? passwordBaru}) async {
    await (await db).update(
      'users',
      {
        'nama': u.nama,
        'no_hp': u.noHp,
        'alamat': u.alamat,
        if (passwordBaru != null && passwordBaru.isNotEmpty)
          'password': hash(passwordBaru),
      },
      where: 'id=?',
      whereArgs: [u.id],
    );
  }

  Future<void> deleteUser(int id) async {
    await (await db).transaction((txn) async {
      await txn.rawDelete(
        'DELETE FROM pesanan_log WHERE pesanan_id IN (SELECT id FROM pesanan WHERE pelanggan_id=?)',
        [id],
      );
      await txn.rawDelete(
        'DELETE FROM pesanan_item WHERE pesanan_id IN (SELECT id FROM pesanan WHERE pelanggan_id=?)',
        [id],
      );
      await txn.delete('pesanan', where: 'pelanggan_id=?', whereArgs: [id]);
      await txn.rawUpdate(
        'UPDATE pesanan SET karyawan_id=NULL WHERE karyawan_id IN (SELECT id FROM karyawan WHERE user_id=?)',
        [id],
      );
      await txn.delete('karyawan', where: 'user_id=?', whereArgs: [id]);
      await txn.delete('users', where: 'id=?', whereArgs: [id]);
    });
  }

  // ===================== PROMO (CRUD) =====================
  Future<List<Promo>> getPromo({bool hanyaAktif = false}) async {
    final r = await (await db).query('promo', orderBy: 'id DESC');
    final list = r.map(Promo.fromMap).toList();
    return hanyaAktif ? list.where((e) => e.berlaku).toList() : list;
  }

  Future<Promo?> getPromoByKode(String kode) async {
    final r = await (await db).query('promo',
        where: 'UPPER(kode)=?', whereArgs: [kode.trim().toUpperCase()], limit: 1);
    if (r.isEmpty) return null;
    final p = Promo.fromMap(r.first);
    return p.berlaku ? p : null;
  }

  Future<void> simpanPromo(Promo pr) async {
    final d = await db;
    if (pr.id == null) {
      await d.insert('promo', pr.toMap());
    } else {
      await d.update('promo', pr.toMap(), where: 'id=?', whereArgs: [pr.id]);
    }
  }

  Future<bool> kodePromoAda(String kode, {int? exceptId}) async {
    final r = await (await db).query('promo',
        columns: ['id'],
        where: exceptId == null ? 'UPPER(kode)=?' : 'UPPER(kode)=? AND id<>?',
        whereArgs: exceptId == null
            ? [kode.trim().toUpperCase()]
            : [kode.trim().toUpperCase(), exceptId]);
    return r.isNotEmpty;
  }

  Future<void> deletePromo(int id) async =>
      (await db).delete('promo', where: 'id=?', whereArgs: [id]);

  // ===================== PESANAN =====================
  static const _selectPesanan = '''
    SELECT p.*, u.nama AS pelanggan_nama, u.no_hp AS pelanggan_hp, k.nama AS karyawan_nama
    FROM pesanan p
    JOIN users u ON u.id = p.pelanggan_id
    LEFT JOIN karyawan k ON k.id = p.karyawan_id''';

  Future<List<Pesanan>> getPesanan(
      {int? pelangganId,
      int? karyawanId,
      String q = '',
      String? status,
      String? statusBayar,
      int? limit}) async {
    final where = <String>[];
    final args = <Object?>[];
    if (pelangganId != null) {
      where.add('p.pelanggan_id=?');
      args.add(pelangganId);
    }
    if (karyawanId != null) {
      where.add('p.karyawan_id=?');
      args.add(karyawanId);
    }
    if (status != null) {
      where.add('p.status=?');
      args.add(status);
    }
    if (statusBayar != null) {
      where.add('p.status_bayar=?');
      args.add(statusBayar);
    }
    if (q.trim().isNotEmpty) {
      where.add('(p.kode LIKE ? OR u.nama LIKE ? OR u.no_hp LIKE ?)');
      final l = '%${q.trim()}%';
      args.addAll([l, l, l]);
    }
    final sql = '$_selectPesanan '
        '${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'} '
        'ORDER BY p.id DESC ${limit != null ? 'LIMIT $limit' : ''}';
    final r = await (await db).rawQuery(sql, args);
    return r.map(Pesanan.fromMap).toList();
  }

  Future<List<PesananItem>> getItems(int pesananId) async {
    final r = await (await db)
        .query('pesanan_item', where: 'pesanan_id=?', whereArgs: [pesananId]);
    return r.map(PesananItem.fromMap).toList();
  }

  Future<List<PesananLog>> getPesananLogs(int pesananId) async {
    final r = await (await db).query('pesanan_log',
        where: 'pesanan_id=?', whereArgs: [pesananId], orderBy: 'id ASC');
    return r.map(PesananLog.fromMap).toList();
  }

  Future<Pesanan?> getPesananById(int id) async {
    final r = await (await db).rawQuery('$_selectPesanan WHERE p.id=?', [id]);
    if (r.isEmpty) return null;
    final p = Pesanan.fromMap(r.first);
    p.items = await getItems(id);
    p.logs = await getPesananLogs(id);
    return p;
  }

  Future<int> insertPesanan(Pesanan p, {String? oleh}) async {
    if (p.items.isEmpty) {
      throw Exception('Pesanan harus memiliki minimal 1 layanan');
    }
    if (p.total < 0) {
      throw Exception('Total pesanan tidak valid');
    }
    if (p.metode == 'Antar Jemput' && p.alamat.trim().isEmpty) {
      throw Exception('Alamat jemput wajib diisi');
    }
    return (await db).transaction((txn) async {
      if (p.poinDipakai > 0) {
        final u = await txn.query('users',
            columns: ['poin'], where: 'id=?', whereArgs: [p.pelangganId], limit: 1);
        final saldo = u.isEmpty ? 0 : (u.first['poin'] as num?)?.toInt() ?? 0;
        if (saldo < p.poinDipakai) {
          throw Exception('Saldo poin pelanggan tidak mencukupi');
        }
        await txn.rawUpdate(
          'UPDATE users SET poin = poin - ? WHERE id = ?',
          [p.poinDipakai, p.pelangganId],
        );
      }
      final now = DateTime.now();
      var estimasiSelesai = p.estimasiSelesai;
      if (estimasiSelesai == null || estimasiSelesai.isEmpty) {
        final hariList = <int>[
          for (final it in p.items)
            if (it.estimasiHari != null) it.estimasiHari!,
        ];
        if (hariList.isEmpty) {
          final ids = p.items.map((e) => e.layananId).whereType<int>().toList();
          if (ids.isNotEmpty) {
            final placeholders = List.filled(ids.length, '?').join(',');
            final lRows = await txn.rawQuery(
              'SELECT estimasi_hari FROM layanan WHERE id IN ($placeholders)',
              ids,
            );
            for (final row in lRows) {
              hariList.add((row['estimasi_hari'] as num?)?.toInt() ?? 2);
            }
          }
        }
        estimasiSelesai =
            Pesanan.hitungEstimasiSelesai(now, hariList).toIso8601String();
      }
      final prefix = 'CR-${now.year}${two(now.month)}${two(now.day)}';
      final last = await txn.rawQuery(
        'SELECT kode FROM pesanan WHERE kode LIKE ? ORDER BY id DESC LIMIT 1',
        ['$prefix-%'],
      );
      var next = 1;
      if (last.isNotEmpty) {
        final prevKode = last.first['kode'] as String;
        final n = int.tryParse(prevKode.split('-').last);
        if (n != null) next = n + 1;
      }
      final kode = '$prefix-${next.toString().padLeft(3, '0')}';
      final id = await txn.insert('pesanan', {
        'kode': kode,
        'pelanggan_id': p.pelangganId,
        'karyawan_id': p.karyawanId,
        'tanggal': now.toIso8601String(),
        'estimasi_selesai': estimasiSelesai,
        'status': 'Diterima',
        'metode': p.metode,
        'alamat': p.alamat,
        'catatan': p.catatan,
        'promo_kode': p.promoKode,
        'diskon': p.diskon,
        'ongkir': p.ongkir,
        'total': p.total,
        'latitude': p.latitude,
        'longitude': p.longitude,
        'foto_path': p.fotoPath,
        'status_bayar': p.statusBayar,
        'metode_bayar': p.metodeBayar,
        'jumlah_bayar': p.jumlahBayar,
        'poin_dipakai': p.poinDipakai,
        'poin_didapat': 0,
      });
      for (final it in p.items) {
        await txn.insert('pesanan_item', it.toMap(id));
      }
      String? namaPetugas = p.karyawanNama;
      if ((namaPetugas == null || namaPetugas.isEmpty) && p.karyawanId != null) {
        final kr = await txn.query('karyawan',
            columns: ['nama'], where: 'id=?', whereArgs: [p.karyawanId], limit: 1);
        if (kr.isNotEmpty) namaPetugas = kr.first['nama'] as String?;
      }
      await txn.insert('pesanan_log', {
        'pesanan_id': id,
        'status': 'Diterima',
        'catatan': namaPetugas != null && namaPetugas.isNotEmpty
            ? 'Pesanan diterima • Petugas: $namaPetugas'
            : 'Pesanan diterima',
        'oleh': oleh,
        'waktu': now.toIso8601String(),
      });
      return id;
    });
  }

  Future<void> updateStatus(int id, String status,
      {int? staffUserId, String? catatan}) async {
    final d = await db;
    final cur = await d.query('pesanan',
        columns: [
          'status',
          'pelanggan_id',
          'karyawan_id',
          'total',
          'poin_didapat',
        ],
        where: 'id=?',
        whereArgs: [id],
        limit: 1);
    if (cur.isEmpty) {
      throw Exception('Pesanan tidak ditemukan');
    }
    final statusLama = cur.first['status'] as String;
    if (statusLama == 'Dibatalkan') {
      throw Exception('Pesanan yang sudah dibatalkan tidak dapat diubah');
    }
    if (statusLama == 'Selesai' && status != 'Selesai') {
      throw Exception('Pesanan yang sudah selesai tidak dapat dikembalikan');
    }
    if (status == 'Dibatalkan' && statusLama != 'Diterima' && staffUserId == null) {
      throw Exception('Pesanan yang sudah diproses tidak dapat dibatalkan');
    }
    int? kid;
    String? oleh;
    if (staffUserId != null) {
      final u = await d.query('users',
          columns: ['nama'], where: 'id=?', whereArgs: [staffUserId], limit: 1);
      if (u.isNotEmpty) oleh = u.first['nama'] as String?;
      final r = await d.query('karyawan',
          columns: ['id'], where: 'user_id=?', whereArgs: [staffUserId]);
      if (r.isNotEmpty && cur.first['karyawan_id'] == null) {
        kid = r.first['id'] as int;
      }
    } else if (status == 'Dibatalkan') {
      oleh = 'Pelanggan';
    }
    await d.transaction((txn) async {
      await txn.update(
        'pesanan',
        {'status': status, if (kid != null) 'karyawan_id': kid},
        where: 'id=?',
        whereArgs: [id],
      );

      await txn.insert('pesanan_log', {
        'pesanan_id': id,
        'status': status,
        'catatan': catatan ??
            (status == 'Dibatalkan'
                ? 'Pesanan dibatalkan'
                : 'Status diubah dari $statusLama ke $status'),
        'oleh': oleh,
        'waktu': DateTime.now().toIso8601String(),
      });

      if (status == 'Selesai' && statusLama != 'Selesai') {
        final total = (cur.first['total'] as num?)?.toInt() ?? 0;
        final sudahDapat = (cur.first['poin_didapat'] as num?)?.toInt() ?? 0;
        final dapat = total ~/ 10000;
        if (sudahDapat == 0 && dapat > 0) {
          final pid = cur.first['pelanggan_id'] as int;
          await txn.rawUpdate(
              'UPDATE users SET poin = poin + ? WHERE id = ?', [dapat, pid]);
          await txn.update('pesanan', {'poin_didapat': dapat},
              where: 'id=?', whereArgs: [id]);
        }
      }
    });
  }

  Future<void> assignKaryawan(int pesananId, Karyawan? karyawan,
      {String? oleh}) async {
    final d = await db;
    final cur = await d.query('pesanan',
        columns: ['status'], where: 'id=?', whereArgs: [pesananId], limit: 1);
    if (cur.isEmpty) {
      throw Exception('Pesanan tidak ditemukan');
    }
    final statusSekarang = cur.first['status'] as String;
    await d.transaction((txn) async {
      await txn.update(
        'pesanan',
        {'karyawan_id': karyawan?.id},
        where: 'id=?',
        whereArgs: [pesananId],
      );
      await txn.insert('pesanan_log', {
        'pesanan_id': pesananId,
        'status': statusSekarang,
        'catatan': karyawan == null
            ? 'Penugasan petugas dilepas'
            : 'Ditugaskan ke ${karyawan.nama}',
        'oleh': oleh,
        'waktu': DateTime.now().toIso8601String(),
      });
    });
  }

  Future<void> simpanUlasan(
    int pesananId, {
    required int rating,
    String ulasan = '',
  }) async {
    if (rating < 1 || rating > 5) {
      throw Exception('Rating harus antara 1 sampai 5');
    }
    final d = await db;
    final cur = await d.query('pesanan',
        columns: ['status'], where: 'id=?', whereArgs: [pesananId], limit: 1);
    if (cur.isEmpty) {
      throw Exception('Pesanan tidak ditemukan');
    }
    if (cur.first['status'] != 'Selesai') {
      throw Exception('Ulasan hanya bisa diberikan setelah pesanan selesai');
    }
    await d.update(
      'pesanan',
      {
        'rating': rating,
        'ulasan': ulasan.trim(),
        'ulasan_at': DateTime.now().toIso8601String(),
      },
      where: 'id=?',
      whereArgs: [pesananId],
    );
  }

  Future<void> updatePembayaran(
    int id, {
    required String statusBayar,
    required String metodeBayar,
    required int jumlahBayar,
  }) async {
    if (jumlahBayar < 0 || (statusBayar == 'Lunas' && jumlahBayar <= 0)) {
      throw Exception('Jumlah bayar tidak valid');
    }
    final d = await db;
    final cur = await d.query('pesanan',
        columns: ['status'], where: 'id=?', whereArgs: [id], limit: 1);
    if (cur.isEmpty) {
      throw Exception('Pesanan tidak ditemukan');
    }
    if (cur.first['status'] == 'Dibatalkan') {
      throw Exception('Pesanan yang sudah dibatalkan tidak dapat dibayar');
    }
    await d.update(
      'pesanan',
      {
        'status_bayar': statusBayar,
        'metode_bayar': metodeBayar,
        'jumlah_bayar': jumlahBayar,
      },
      where: 'id=?',
      whereArgs: [id],
    );
  }

  Future<void> deletePesanan(int id) async {
    await (await db).transaction((txn) async {
      await txn.delete('pesanan_log', where: 'pesanan_id=?', whereArgs: [id]);
      await txn.delete('pesanan_item', where: 'pesanan_id=?', whereArgs: [id]);
      await txn.delete('pesanan', where: 'id=?', whereArgs: [id]);
    });
  }

  // ===================== PENGATURAN OUTLET =====================
  Future<List<Outlet>> getOutlets() async {
    final r = await (await db).query('pengaturan_outlet', orderBy: 'id ASC');
    return r.map(Outlet.fromMap).toList();
  }

  Future<Outlet> getPengaturanOutlet() async {
    final d = await db;
    final aktif = await d.query('pengaturan_outlet',
        where: 'aktif = 1', orderBy: 'id ASC', limit: 1);
    if (aktif.isNotEmpty) return Outlet.fromMap(aktif.first);
    final any =
        await d.query('pengaturan_outlet', orderBy: 'id ASC', limit: 1);
    return any.isEmpty ? const Outlet() : Outlet.fromMap(any.first);
  }

  Future<void> pilihOutletAktif(int id) async {
    await (await db).transaction((txn) async {
      await txn.update('pengaturan_outlet', {'aktif': 0});
      await txn.update('pengaturan_outlet', {'aktif': 1},
          where: 'id=?', whereArgs: [id]);
    });
  }

  Future<void> simpanPengaturanOutlet(Outlet outlet) async {
    if (outlet.nama.trim().isEmpty) {
      throw Exception('Nama outlet wajib diisi');
    }
    if (outlet.ongkir < 0) {
      throw Exception('Ongkir tidak boleh negatif');
    }
    final d = await db;
    final data = Outlet(
      id: outlet.id,
      nama: outlet.nama.trim(),
      alamat: outlet.alamat.trim(),
      noWa: outlet.noWa.trim(),
      ongkir: outlet.ongkir,
      aktif: outlet.aktif,
    );
    await d.transaction((txn) async {
      if (data.aktif) {
        await txn.update('pengaturan_outlet', {'aktif': 0});
      }
      final existing = await txn.query('pengaturan_outlet',
          columns: ['id'], where: 'id=?', whereArgs: [data.id], limit: 1);
      if (existing.isEmpty) {
        await txn.insert('pengaturan_outlet', data.toMap(includeId: false));
      } else {
        await txn.update('pengaturan_outlet', data.toMap(includeId: false),
            where: 'id=?', whereArgs: [data.id]);
      }
    });
  }

  Future<Map<String, int>> statistik({int? pelangganId}) async {
    final d = await db;
    final hasPid = pelangganId != null;
    final w = hasPid ? ' AND pelanggan_id=?' : '';
    final args = hasPid ? [pelangganId] : null;
    Future<int> n(String sql, [List<Object?>? qArgs]) async =>
        Sqflite.firstIntValue(await d.rawQuery(sql, qArgs)) ?? 0;
    return {
      'total': await n('SELECT COUNT(*) FROM pesanan WHERE 1=1$w', args),
      'proses': await n(
          "SELECT COUNT(*) FROM pesanan WHERE status IN ('Diterima','Dicuci','Disetrika','Siap Diambil')$w",
          args),
      'selesai': await n("SELECT COUNT(*) FROM pesanan WHERE status='Selesai'$w", args),
      'pendapatan':
          await n("SELECT COALESCE(SUM(total),0) FROM pesanan WHERE status='Selesai'$w", args),
      'pelanggan': await n("SELECT COUNT(*) FROM users WHERE role='pelanggan'"),
    };
  }

  // ===================== PENGELUARAN & LAPORAN =====================
  Future<List<Pengeluaran>> getPengeluaran({
    String q = '',
    String? kategori,
    DateTime? dari,
    DateTime? sampai,
  }) async {
    final where = <String>[];
    final args = <Object?>[];
    if (kategori != null && kategori.isNotEmpty) {
      where.add('pg.kategori=?');
      args.add(kategori);
    }
    if (dari != null && sampai != null) {
      where.add('substr(pg.tanggal, 1, 10) BETWEEN ? AND ?');
      args.addAll([ymd(dari), ymd(sampai)]);
    }
    if (q.trim().isNotEmpty) {
      where.add(
          "(pg.judul LIKE ? OR COALESCE(pg.catatan,'') LIKE ? OR COALESCE(k.nama,'') LIKE ?)");
      final l = '%${q.trim()}%';
      args.addAll([l, l, l]);
    }
    final sql = '''
      SELECT pg.*, k.nama AS karyawan_nama
      FROM pengeluaran pg
      LEFT JOIN karyawan k ON k.id = pg.karyawan_id
      ${where.isEmpty ? '' : 'WHERE ${where.join(' AND ')}'}
      ORDER BY substr(pg.tanggal, 1, 10) DESC, pg.id DESC''';
    final r = await (await db).rawQuery(sql, args);
    return r.map(Pengeluaran.fromMap).toList();
  }

  Future<void> simpanPengeluaran(Pengeluaran pg) async {
    final d = await db;
    if (pg.id == null) {
      await d.insert('pengeluaran', pg.toMap());
    } else {
      await d.update('pengeluaran', pg.toMap(), where: 'id=?', whereArgs: [pg.id]);
    }
  }

  Future<void> deletePengeluaran(int id) async =>
      (await db).delete('pengeluaran', where: 'id=?', whereArgs: [id]);

  Future<int> tarikGajiKaryawan(DateTime bulan) async {
    final ym = '${bulan.year}-${two(bulan.month)}';
    final nowIso = bulan.toIso8601String();
    return (await db).transaction((txn) async {
      final aktif = await txn.query('karyawan', where: 'aktif=1 AND gaji>0');
      var count = 0;
      for (final row in aktif) {
        final kid = row['id'] as int;
        final nama = row['nama'] as String;
        final gaji = (row['gaji'] as num).toInt();
        final ada = await txn.rawQuery(
          "SELECT id FROM pengeluaran WHERE karyawan_id=? AND kategori='Gaji Karyawan' AND substr(tanggal,1,7)=? LIMIT 1",
          [kid, ym],
        );
        if (ada.isNotEmpty) continue;
        await txn.insert('pengeluaran', {
          'judul': 'Gaji $nama ($ym)',
          'kategori': 'Gaji Karyawan',
          'nominal': gaji,
          'tanggal': nowIso,
          'catatan': 'Tarik gaji otomatis periode $ym',
          'karyawan_id': kid,
        });
        count++;
      }
      return count;
    });
  }

  Future<Map<String, dynamic>> getLaporanKeuangan({
    DateTime? dari,
    DateTime? sampai,
  }) async {
    final d = await db;
    final hasRange = dari != null && sampai != null;
    final rangeArgs = hasRange ? [ymd(dari), ymd(sampai)] : <Object?>[];

    final pesananRows = await d.rawQuery(
      '''$_selectPesanan
         WHERE p.status != 'Dibatalkan'
         ${hasRange ? 'AND substr(p.tanggal, 1, 10) BETWEEN ? AND ?' : ''}
         ORDER BY p.id DESC''',
      rangeArgs,
    );
    final pesananList = pesananRows.map(Pesanan.fromMap).toList();
    final omzet = pesananList.fold<int>(0, (s, p) => s + p.total);

    final pengeluaranList = await getPengeluaran(dari: dari, sampai: sampai);
    final totalPengeluaran = pengeluaranList.fold<int>(0, (s, e) => s + e.nominal);

    final perKategori = <String, int>{};
    for (final pg in pengeluaranList) {
      perKategori[pg.kategori] = (perKategori[pg.kategori] ?? 0) + pg.nominal;
    }

    return {
      'omzet': omzet,
      'pengeluaran': totalPengeluaran,
      'labaBersih': omzet - totalPengeluaran,
      'perKategori': perKategori,
      'pesananList': pesananList,
      'pengeluaranList': pengeluaranList,
    };
  }
}