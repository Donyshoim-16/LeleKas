import 'dart:convert';
import 'dart:math';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:file_picker/file_picker.dart';

import '../models/pengeluaran.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();

  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;

    _database = await _initDB('lele_kas.db');
    return _database!;
  }

  Future<String> _getDatabasePath() async {
    final dbPath = await getDatabasesPath();
    return join(dbPath, 'lele_kas.db');
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();

    return openDatabase(
      join(dbPath, filePath),
      version: 5,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await _buatTabelPengeluaran(db);
    await _buatTabelProduk(db);
    await _buatTabelTransaksi(db);
    await _buatTabelDetailTransaksi(db);
    await _buatTabelUser(db);
    await _buatTabelRiwayatStok(db);
    await _buatAdminDefault(db);
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _buatTabelProduk(db);
      await _buatTabelTransaksi(db);
      await _buatTabelDetailTransaksi(db);
    }

    if (oldVersion < 3) {
      await _buatTabelUser(db);
      await _buatAdminDefault(db);
    }

    if (oldVersion < 4) {
      final kolom = await db.rawQuery('PRAGMA table_info(transaksi)');

      final namaKolom = kolom.map((e) => e['name']).toList();

      if (!namaKolom.contains('kasir_id')) {
        await db.execute('ALTER TABLE transaksi ADD COLUMN kasir_id INTEGER');
      }

      if (!namaKolom.contains('nama_kasir')) {
        await db.execute('''
          ALTER TABLE transaksi
          ADD COLUMN nama_kasir TEXT NOT NULL DEFAULT 'Administrator'
        ''');
      }
    }

    if (oldVersion < 5) {
      await _buatTabelRiwayatStok(db);
    }
  }

  // =========================
  // BACKUP DATABASE
  // =========================

  Future<String?> backupDatabase() async {
    final db = await database;

    await db.rawQuery('PRAGMA wal_checkpoint(FULL)');

    final databaseFile = File(db.path);

    if (!await databaseFile.exists()) {
      throw Exception('File database tidak ditemukan.');
    }

    final bytes = await databaseFile.readAsBytes();

    final sekarang = DateTime.now();

    final tanggal =
        '${sekarang.year}'
        '${sekarang.month.toString().padLeft(2, '0')}'
        '${sekarang.day.toString().padLeft(2, '0')}_'
        '${sekarang.hour.toString().padLeft(2, '0')}'
        '${sekarang.minute.toString().padLeft(2, '0')}'
        '${sekarang.second.toString().padLeft(2, '0')}';

    final hasil = await FilePicker.saveFile(
      dialogTitle: 'Simpan Backup LeleKas',
      fileName: 'LeleKas_Backup_$tanggal.db',
      mimeType: 'application/x-sqlite3',
      bytes: bytes,
    );

    return hasil?.toString();
  }

  // =========================
  // VALIDASI BACKUP
  // =========================

  Future<void> _validasiDatabase(String filePath) async {
    Database? dbTes;

    try {
      dbTes = await openDatabase(
        filePath,
        readOnly: true,
        singleInstance: false,
      );

      final integritas = await dbTes.rawQuery('PRAGMA integrity_check');

      if (integritas.isEmpty ||
          integritas.first.values.first.toString().toLowerCase() != 'ok') {
        throw Exception('File database rusak atau tidak valid.');
      }

      final tabel = await dbTes.rawQuery('''
        SELECT name FROM sqlite_master WHERE type = 'table'
      ''');

      final namaTabel = tabel.map((e) => e['name'].toString()).toSet();

      const tabelWajib = {
        'pengeluaran',
        'produk',
        'transaksi',
        'detail_transaksi',
        'users',
      };

      if (!namaTabel.containsAll(tabelWajib)) {
        throw Exception('File bukan database LeleKas.');
      }
    } finally {
      await dbTes?.close();
    }
  }

  // =========================
  // RESTORE DATABASE
  // =========================

  Future<void> restoreDatabase() async {
    final fileDipilih = await FilePicker.pickFile(
      dialogTitle: 'Pilih Backup Database LeleKas',
      type: FileType.custom,
      allowedExtensions: ['db'],
    );

    if (fileDipilih == null) return;

    final dbPath = await _getDatabasePath();
    final folderDatabase = dirname(dbPath);

    final fileSementara = File(
      join(folderDatabase, 'lele_kas_restore_temp.db'),
    );

    final fileLama = File('$dbPath.restore_old');

    try {
      final bytes = await fileDipilih.readAsBytes();

      if (bytes.isEmpty) {
        throw Exception('File backup kosong.');
      }

      await fileSementara.writeAsBytes(bytes, flush: true);

      await _validasiDatabase(fileSementara.path);

      if (_database != null) {
        await _database!.close();
        _database = null;
      }

      final fileDatabase = File(dbPath);
      final fileWal = File('$dbPath-wal');
      final fileShm = File('$dbPath-shm');

      if (await fileLama.exists()) {
        await fileLama.delete();
      }

      if (await fileDatabase.exists()) {
        await fileDatabase.rename(fileLama.path);
      }

      try {
        await fileSementara.rename(dbPath);

        if (await fileWal.exists()) await fileWal.delete();
        if (await fileShm.exists()) await fileShm.delete();

        _database = await _initDB('lele_kas.db');

        if (await fileLama.exists()) {
          await fileLama.delete();
        }
      } catch (e) {
        final databaseBaru = File(dbPath);

        if (await databaseBaru.exists()) {
          await databaseBaru.delete();
        }

        if (await fileLama.exists()) {
          await fileLama.rename(dbPath);
        }

        _database = await _initDB('lele_kas.db');

        rethrow;
      }
    } catch (e) {
      if (await fileSementara.exists()) {
        await fileSementara.delete();
      }

      rethrow;
    }
  }

  // =========================
  // TABEL
  // =========================

  Future<void> _buatTabelPengeluaran(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pengeluaran (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        nominal REAL NOT NULL,
        kategori TEXT NOT NULL,
        tanggal TEXT NOT NULL,
        keterangan TEXT NOT NULL
      )
    ''');
  }

  Future<void> _buatTabelProduk(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS produk (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga REAL NOT NULL,
        stok INTEGER NOT NULL DEFAULT 0
      )
    ''');
  }

  Future<void> _buatTabelTransaksi(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tanggal TEXT NOT NULL,
        total REAL NOT NULL,
        bayar REAL NOT NULL,
        kembalian REAL NOT NULL,
        kasir_id INTEGER,
        nama_kasir TEXT NOT NULL DEFAULT 'Administrator'
      )
    ''');
  }

  Future<void> _buatTabelDetailTransaksi(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS detail_transaksi (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaksi_id INTEGER NOT NULL,
        produk_id INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        harga REAL NOT NULL,
        jumlah INTEGER NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (transaksi_id)
          REFERENCES transaksi(id) ON DELETE CASCADE,
        FOREIGN KEY (produk_id)
          REFERENCES produk(id) ON DELETE RESTRICT
      )
    ''');
  }

  Future<void> _buatTabelUser(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS users (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        nama TEXT NOT NULL,
        username TEXT NOT NULL UNIQUE,
        password_hash TEXT NOT NULL,
        salt TEXT NOT NULL,
        role TEXT NOT NULL,
        aktif INTEGER NOT NULL DEFAULT 1,
        tanggal_dibuat TEXT NOT NULL
      )
    ''');
  }

  // =========================
  // RIWAYAT STOK
  // =========================

  Future<void> _buatTabelRiwayatStok(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS riwayat_stok (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        produk_id INTEGER NOT NULL,
        nama_produk TEXT NOT NULL,
        jenis TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        stok_sebelum INTEGER NOT NULL,
        stok_sesudah INTEGER NOT NULL,
        keterangan TEXT,
        tanggal TEXT NOT NULL
      )
    ''');
  }
  // =========================
  // PASSWORD
  // =========================

  String _buatSalt() {
    final random = Random.secure();

    return List.generate(
      16,
      (_) => random.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
  }

  String _hashPassword(String password, String salt) {
    final bytes = utf8.encode('$salt:$password');
    return sha256.convert(bytes).toString();
  }

  Future<void> _buatAdminDefault(Database db) async {
    final hasil = await db.query(
      'users',
      where: 'username = ?',
      whereArgs: ['admin'],
      limit: 1,
    );

    if (hasil.isEmpty) {
      final salt = _buatSalt();

      await db.insert('users', {
        'nama': 'Administrator',
        'username': 'admin',
        'password_hash': _hashPassword('Admin123!', salt),
        'salt': salt,
        'role': 'admin',
        'aktif': 1,
        'tanggal_dibuat': DateTime.now().toIso8601String(),
      });
    }
  }

  // =========================
  // TAMBAH USER
  // =========================

  Future<int> tambahUser({
    required String nama,
    required String username,
    required String password,
    required String role,
  }) async {
    final db = await database;

    if (nama.trim().isEmpty || username.trim().isEmpty || password.isEmpty) {
      throw Exception('Semua data akun wajib diisi');
    }

    if (password.length < 8) {
      throw Exception('Password minimal 8 karakter');
    }

    if (role != 'admin' && role != 'kasir') {
      throw Exception('Role tidak valid');
    }

    final salt = _buatSalt();

    return db.insert('users', {
      'nama': nama.trim(),
      'username': username.trim(),
      'password_hash': _hashPassword(password, salt),
      'salt': salt,
      'role': role,
      'aktif': 1,
      'tanggal_dibuat': DateTime.now().toIso8601String(),
    });
  }

  // =========================
  // LOGIN
  // =========================

  Future<Map<String, Object?>?> login({
    required String username,
    required String password,
  }) async {
    final db = await database;

    final hasil = await db.query(
      'users',
      where: 'username = ? AND aktif = 1',
      whereArgs: [username.trim()],
      limit: 1,
    );

    if (hasil.isEmpty) return null;

    final user = hasil.first;
    final salt = user['salt'] as String;
    final passwordHash = user['password_hash'] as String;

    final inputHash = _hashPassword(password, salt);

    if (inputHash != passwordHash) return null;

    final dataUser = Map<String, Object?>.from(user);
    dataUser.remove('password_hash');
    dataUser.remove('salt');

    return dataUser;
  }

  // =========================
  // DAFTAR USER
  // =========================

  Future<List<Map<String, Object?>>> getSemuaUser() async {
    final db = await database;

    return db.query(
      'users',
      columns: ['id', 'nama', 'username', 'role', 'aktif', 'tanggal_dibuat'],
      orderBy: 'id DESC',
    );
  }

  // =========================
  // UBAH PASSWORD
  // =========================

  Future<int> ubahPassword(int id, String passwordBaru) async {
    if (passwordBaru.length < 8) {
      throw Exception('Password minimal 8 karakter');
    }

    final db = await database;
    final salt = _buatSalt();

    return db.update(
      'users',
      {'password_hash': _hashPassword(passwordBaru, salt), 'salt': salt},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // =========================
  // STATUS USER
  // =========================

  Future<int> ubahStatusUser(int id, int aktif) async {
    final db = await database;

    return db.update(
      'users',
      {'aktif': aktif},
      where: 'id = ? AND role = ?',
      whereArgs: [id, 'kasir'],
    );
  }

  // =========================
  // HAPUS USER
  // =========================

  Future<int> hapusUser(int id) async {
    final db = await database;

    return db.delete(
      'users',
      where: 'id = ? AND role = ?',
      whereArgs: [id, 'kasir'],
    );
  }

  // =========================
  // PENGELUARAN
  // =========================

  Future<int> tambahPengeluaran(Pengeluaran data) async {
    final db = await database;

    return db.insert('pengeluaran', data.toMap()..remove('id'));
  }

  Future<List<Pengeluaran>> getSemuaPengeluaran() async {
    final db = await database;

    final hasil = await db.query('pengeluaran', orderBy: 'id DESC');

    return hasil.map((e) => Pengeluaran.fromMap(e)).toList();
  }

  Future<int> ubahPengeluaran(Pengeluaran data) async {
    final db = await database;

    return db.update(
      'pengeluaran',
      data.toMap()..remove('id'),
      where: 'id = ?',
      whereArgs: [data.id],
    );
  }

  Future<int> hapusPengeluaran(int id) async {
    final db = await database;

    return db.delete('pengeluaran', where: 'id = ?', whereArgs: [id]);
  }

  // =========================
  // PRODUK
  // =========================

  Future<int> tambahProduk(Map<String, Object?> data) async {
    final db = await database;

    final nama = data['nama']?.toString().trim() ?? '';
    final harga = (data['harga'] as num?)?.toDouble() ?? 0;
    final stok = (data['stok'] as num?)?.toInt() ?? 0;

    if (nama.isEmpty) {
      throw Exception('Nama produk wajib diisi');
    }

    if (harga <= 0) {
      throw Exception('Harga produk harus lebih dari 0');
    }

    if (stok < 0) {
      throw Exception('Stok tidak boleh negatif');
    }

    return db.transaction((txn) async {
      final id = await txn.insert('produk', data);

      if (stok > 0) {
        await txn.insert('riwayat_stok', {
          'produk_id': id,
          'nama_produk': nama,
          'jenis': 'MASUK',
          'jumlah': stok,
          'stok_sebelum': 0,
          'stok_sesudah': stok,
          'keterangan': 'Stok awal produk',
          'tanggal': DateTime.now().toIso8601String(),
        });
      }

      return id;
    });
  }

  Future<List<Map<String, Object?>>> getSemuaProduk() async {
    final db = await database;

    return db.query('produk', orderBy: 'nama ASC');
  }

  Future<int> ubahProduk(int id, Map<String, Object?> data) async {
    final db = await database;

    return db.update('produk', data, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> hapusProduk(int id) async {
    final db = await database;

    return db.delete('produk', where: 'id = ?', whereArgs: [id]);
  }

  // =========================
  // TAMBAH STOK
  // =========================

  Future<void> tambahStok({
    required int produkId,
    required int jumlah,
    required String namaUser,
    int? userId,
    String keterangan = 'Penambahan stok',
  }) async {
    if (jumlah <= 0) {
      throw Exception('Jumlah stok harus lebih dari 0');
    }

    final db = await database;

    await db.transaction((txn) async {
      final hasil = await txn.query(
        'produk',
        where: 'id = ?',
        whereArgs: [produkId],
        limit: 1,
      );

      if (hasil.isEmpty) {
        throw Exception('Produk tidak ditemukan');
      }

      final produk = hasil.first;
      final namaProduk = produk['nama'].toString();
      final stokSebelum = (produk['stok'] as num).toInt();
      final stokSesudah = stokSebelum + jumlah;

      await txn.update(
        'produk',
        {'stok': stokSesudah},
        where: 'id = ?',
        whereArgs: [produkId],
      );

      await txn.insert('riwayat_stok', {
        'produk_id': produkId,
        'nama_produk': namaProduk,
        'jenis': 'MASUK',
        'jumlah': jumlah,
        'stok_sebelum': stokSebelum,
        'stok_sesudah': stokSesudah,
        'keterangan': keterangan,
        'tanggal': DateTime.now().toIso8601String(),
        'user_id': userId,
        'nama_user': namaUser,
      });
    });
  }

  // =========================
  // KURANGI STOK
  // =========================

  Future<void> kurangiStok({
    required int produkId,
    required int jumlah,
    required String namaUser,
    int? userId,
    String keterangan = 'Pengurangan stok',
  }) async {
    if (jumlah <= 0) {
      throw Exception('Jumlah stok harus lebih dari 0');
    }

    final db = await database;

    await db.transaction((txn) async {
      final hasil = await txn.query(
        'produk',
        where: 'id = ?',
        whereArgs: [produkId],
        limit: 1,
      );

      if (hasil.isEmpty) {
        throw Exception('Produk tidak ditemukan');
      }

      final produk = hasil.first;
      final namaProduk = produk['nama'].toString();
      final stokSebelum = (produk['stok'] as num).toInt();

      if (stokSebelum < jumlah) {
        throw Exception('Stok $namaProduk tidak mencukupi');
      }

      final stokSesudah = stokSebelum - jumlah;

      await txn.update(
        'produk',
        {'stok': stokSesudah},
        where: 'id = ?',
        whereArgs: [produkId],
      );

      await txn.insert('riwayat_stok', {
        'produk_id': produkId,
        'nama_produk': namaProduk,
        'jenis': 'KELUAR',
        'jumlah': jumlah,
        'stok_sebelum': stokSebelum,
        'stok_sesudah': stokSesudah,
        'keterangan': keterangan,
        'tanggal': DateTime.now().toIso8601String(),
        'user_id': userId,
        'nama_user': namaUser,
      });
    });
  }

  // =========================
  // RIWAYAT STOK
  // =========================

  Future<List<Map<String, Object?>>> getRiwayatStok({int? produkId}) async {
    final db = await database;

    return db.query(
      'riwayat_stok',
      where: produkId == null ? null : 'produk_id = ?',
      whereArgs: produkId == null ? null : [produkId],
      orderBy: 'id DESC',
    );
  }

  // =========================
  // PRODUK STOK MENIPIS
  // =========================

  Future<List<Map<String, Object?>>> getProdukStokMenipis({
    int batas = 5,
  }) async {
    final db = await database;

    return db.query(
      'produk',
      where: 'stok <= ?',
      whereArgs: [batas],
      orderBy: 'stok ASC',
    );
  }

  // =========================
  // LAPORAN HARIAN & BULANAN
  // =========================

  Future<Map<String, double>> getRingkasanLaporan({
    required DateTime tanggal,
    required bool bulanan,
  }) async {
    final db = await database;

    final awal = bulanan
        ? DateTime(tanggal.year, tanggal.month, 1)
        : DateTime(tanggal.year, tanggal.month, tanggal.day);

    final akhir = bulanan ? DateTime(tanggal.year, tanggal.month + 1, 0) : awal;

    String formatTanggal(DateTime t) {
      final tahun = t.year.toString().padLeft(4, '0');
      final bulan = t.month.toString().padLeft(2, '0');
      final hari = t.day.toString().padLeft(2, '0');

      return '$tahun-$bulan-$hari';
    }

    final tanggalAwal = formatTanggal(awal);
    final tanggalAkhir = formatTanggal(akhir);

    final hasilTransaksi = await db.rawQuery(
      '''
      SELECT
        COALESCE(SUM(total), 0) AS omzet,
        COUNT(*) AS jumlah_transaksi
      FROM transaksi
      WHERE substr(tanggal, 1, 10) BETWEEN ? AND ?
    ''',
      [tanggalAwal, tanggalAkhir],
    );

    final hasilPengeluaran = await db.rawQuery(
      '''
      SELECT COALESCE(SUM(nominal), 0) AS pengeluaran
      FROM pengeluaran
      WHERE substr(tanggal, 1, 10) BETWEEN ? AND ?
    ''',
      [tanggalAwal, tanggalAkhir],
    );

    final omzet = (hasilTransaksi.first['omzet'] as num).toDouble();

    final jumlahTransaksi = (hasilTransaksi.first['jumlah_transaksi'] as num)
        .toDouble();

    final pengeluaran = (hasilPengeluaran.first['pengeluaran'] as num)
        .toDouble();

    return {
      'omzet': omzet,
      'jumlah_transaksi': jumlahTransaksi,
      'pengeluaran': pengeluaran,
      'keuntungan': omzet - pengeluaran,
    };
  }
}
