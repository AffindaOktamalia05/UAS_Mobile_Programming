import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  factory DatabaseHelper() {
    return _instance;
  }

  DatabaseHelper._internal();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'apotek.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: _onCreate,
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    // Tabel Obat
    await db.execute('''
      CREATE TABLE obat(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        kode_obat TEXT UNIQUE NOT NULL,
        nama_obat TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga REAL NOT NULL,
        stok INTEGER NOT NULL,
        satuan TEXT NOT NULL,
        deskripsi TEXT,
        tanggal_kadaluarsa TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      )
    ''');

    // Tabel Transaksi
    await db.execute('''
      CREATE TABLE transaksi(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        no_transaksi TEXT UNIQUE NOT NULL,
        tanggal TEXT NOT NULL,
        kasir TEXT NOT NULL,
        total REAL NOT NULL,
        bayar REAL NOT NULL,
        kembalian REAL NOT NULL,
        created_at TEXT NOT NULL
      )
    ''');

    // Tabel Detail Transaksi
    await db.execute('''
      CREATE TABLE detail_transaksi(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transaksi_id INTEGER NOT NULL,
        obat_id INTEGER NOT NULL,
        nama_obat TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        harga REAL NOT NULL,
        subtotal REAL NOT NULL,
        FOREIGN KEY (transaksi_id) REFERENCES transaksi (id) ON DELETE CASCADE,
        FOREIGN KEY (obat_id) REFERENCES obat (id) ON DELETE CASCADE
      )
    ''');

    // Tabel Laporan Stok
    await db.execute('''
      CREATE TABLE laporan_stok(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        obat_id INTEGER NOT NULL,
        kode_obat TEXT NOT NULL,
        nama_obat TEXT NOT NULL,
        jenis_perubahan TEXT NOT NULL,
        jumlah INTEGER NOT NULL,
        stok_sebelum INTEGER NOT NULL,
        stok_sesudah INTEGER NOT NULL,
        keterangan TEXT,
        tanggal TEXT NOT NULL,
        FOREIGN KEY (obat_id) REFERENCES obat (id) ON DELETE CASCADE
      )
    ''');

    // Insert data sample obat
    await db.insert('obat', {
      'kode_obat': 'OBT001',
      'nama_obat': 'Paracetamol 500mg',
      'kategori': 'Analgesik',
      'harga': 5000.0,
      'stok': 100,
      'satuan': 'Strip',
      'deskripsi': 'Obat pereda nyeri dan penurun panas',
      'tanggal_kadaluarsa': '2025-12-31',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    await db.insert('obat', {
      'kode_obat': 'OBT002',
      'nama_obat': 'Amoxicillin 500mg',
      'kategori': 'Antibiotik',
      'harga': 15000.0,
      'stok': 50,
      'satuan': 'Strip',
      'deskripsi': 'Antibiotik untuk infeksi bakteri',
      'tanggal_kadaluarsa': '2025-06-30',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });

    await db.insert('obat', {
      'kode_obat': 'OBT003',
      'nama_obat': 'Vitamin C 1000mg',
      'kategori': 'Vitamin',
      'harga': 25000.0,
      'stok': 75,
      'satuan': 'Botol',
      'deskripsi': 'Suplemen vitamin C untuk daya tahan tubuh',
      'tanggal_kadaluarsa': '2026-03-31',
      'created_at': DateTime.now().toIso8601String(),
      'updated_at': DateTime.now().toIso8601String(),
    });
  }

  // CRUD Operations untuk Obat
  Future<int> insertObat(Map<String, dynamic> obat) async {
    Database db = await database;
    return await db.insert('obat', obat);
  }

  Future<List<Map<String, dynamic>>> getAllObat() async {
    Database db = await database;
    return await db.query('obat', orderBy: 'nama_obat ASC');
  }

  Future<Map<String, dynamic>?> getObatById(int id) async {
    Database db = await database;
    List<Map<String, dynamic>> results = await db.query(
      'obat',
      where: 'id = ?',
      whereArgs: [id],
    );
    return results.isNotEmpty ? results.first : null;
  }

  Future<int> updateObat(int id, Map<String, dynamic> obat) async {
    Database db = await database;
    return await db.update('obat', obat, where: 'id = ?', whereArgs: [id]);
  }

  Future<int> deleteObat(int id) async {
    Database db = await database;
    return await db.delete('obat', where: 'id = ?', whereArgs: [id]);
  }

  Future<List<Map<String, dynamic>>> searchObat(String keyword) async {
    Database db = await database;
    return await db.query(
      'obat',
      where: 'nama_obat LIKE ? OR kode_obat LIKE ?',
      whereArgs: ['%$keyword%', '%$keyword%'],
      orderBy: 'nama_obat ASC',
    );
  }

  // CRUD Operations untuk Transaksi
  Future<int> insertTransaksi(Map<String, dynamic> transaksi) async {
    Database db = await database;
    return await db.insert('transaksi', transaksi);
  }

  Future<int> insertDetailTransaksi(Map<String, dynamic> detail) async {
    Database db = await database;
    return await db.insert('detail_transaksi', detail);
  }

  Future<List<Map<String, dynamic>>> getAllTransaksi() async {
    Database db = await database;
    return await db.query('transaksi', orderBy: 'tanggal DESC');
  }

  Future<List<Map<String, dynamic>>> getDetailTransaksi(int transaksiId) async {
    Database db = await database;
    return await db.query(
      'detail_transaksi',
      where: 'transaksi_id = ?',
      whereArgs: [transaksiId],
    );
  }

  // CRUD Operations untuk Laporan Stok
  Future<int> insertLaporanStok(Map<String, dynamic> laporan) async {
    Database db = await database;
    return await db.insert('laporan_stok', laporan);
  }

  Future<List<Map<String, dynamic>>> getAllLaporanStok() async {
    Database db = await database;
    return await db.query('laporan_stok', orderBy: 'tanggal DESC');
  }

  Future<List<Map<String, dynamic>>> getLaporanStokByDate(
      String startDate, String endDate) async {
    Database db = await database;
    return await db.query(
      'laporan_stok',
      where: 'tanggal BETWEEN ? AND ?',
      whereArgs: [startDate, endDate],
      orderBy: 'tanggal DESC',
    );
  }

  // Utility: Update stok obat
  Future<void> updateStokObat(int obatId, int jumlah, String jenis) async {
    Database db = await database;
    Map<String, dynamic>? obat = await getObatById(obatId);
    
    if (obat != null) {
      int stokLama = obat['stok'];
      int stokBaru = jenis == 'masuk' ? stokLama + jumlah : stokLama - jumlah;
      
      await db.update(
        'obat',
        {'stok': stokBaru, 'updated_at': DateTime.now().toIso8601String()},
        where: 'id = ?',
        whereArgs: [obatId],
      );

      // Insert laporan stok
      await insertLaporanStok({
        'obat_id': obatId,
        'kode_obat': obat['kode_obat'],
        'nama_obat': obat['nama_obat'],
        'jenis_perubahan': jenis,
        'jumlah': jumlah,
        'stok_sebelum': stokLama,
        'stok_sesudah': stokBaru,
        'keterangan': jenis == 'masuk' ? 'Penambahan stok' : 'Pengurangan stok',
        'tanggal': DateTime.now().toIso8601String(),
      });
    }
  }

  // Close database
  Future<void> close() async {
    Database db = await database;
    await db.close();
  }
}