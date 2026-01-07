// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:hive_flutter/hive_flutter.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static const String _obatBox = 'apotek_obat';
  static const String _transaksiBox = 'apotek_transaksi';
  static const String _detailTransaksiBox = 'apotek_detail_transaksi';
  static const String _laporanStokBox = 'apotek_laporan_stok';

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    
    // Inisialisasi Hive untuk web
    await Hive.initFlutter();
    
    // Buka semua boxes
    await Hive.openBox(_obatBox);
    await Hive.openBox(_transaksiBox);
    await Hive.openBox(_detailTransaksiBox);
    await Hive.openBox(_laporanStokBox);
    
    _initialized = true;
    
    // Insert sample data jika boxes masih kosong
    final obatBox = Hive.box(_obatBox);
    if (obatBox.isEmpty) {
      await _insertSampleData();
    }
  }

  // Getter untuk compatibility dengan kode lama
  Future<DatabaseHelper> get database async {
    if (!_initialized) await init();
    return this;
  }

  Future<void> _insertSampleData() async {
    final obatBox = Hive.box(_obatBox);
    final now = DateTime.now().toIso8601String();
    
    await obatBox.add({
      'id': 1,
      'kode_obat': 'OBT-001',
      'nama_obat': 'Amoxicillin 500mg',
      'kategori': 'Antibiotik',
      'stok': 50,
      'satuan': 'Strip',
      'harga': 15000.0,
      'tanggal_kadaluarsa': '2025-06-30',
      'created_at': now,
      'updated_at': now,
    });

    await obatBox.add({
      'id': 2,
      'kode_obat': 'OBT-002',
      'nama_obat': 'Paracetamol 500mg',
      'kategori': 'Analgesik',
      'stok': 100,
      'satuan': 'Strip',
      'harga': 5000.0,
      'tanggal_kadaluarsa': '2025-12-31',
      'created_at': now,
      'updated_at': now,
    });

    await obatBox.add({
      'id': 3,
      'kode_obat': 'OBT-003',
      'nama_obat': 'Vitamin C 1000mg',
      'kategori': 'Vitamin',
      'stok': 75,
      'satuan': 'Botol',
      'harga': 25000.0,
      'tanggal_kadaluarsa': '2026-03-31',
      'created_at': now,
      'updated_at': now,
    });
  }

  // OBAT METHODS
  Future<List<Map<String, dynamic>>> getAllObat() async {
    if (!_initialized) await init();
    final box = Hive.box(_obatBox);
    return box.values.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<int> insertObat(Map<String, dynamic> obat) async {
    if (!_initialized) await init();
    final box = Hive.box(_obatBox);
    
    // Generate ID
    final id = box.length + 1;
    obat['id'] = id;
    
    await box.add(obat);
    return id;
  }

  Future<int> updateObat(int id, Map<String, dynamic> obat) async {
    if (!_initialized) await init();
    final box = Hive.box(_obatBox);
    
    // Cari index berdasarkan ID
    for (int i = 0; i < box.length; i++) {
      final item = box.getAt(i);
      if (item['id'] == id) {
        obat['id'] = id;
        await box.putAt(i, obat);
        return 1;
      }
    }
    return 0;
  }

  Future<int> deleteObat(int id) async {
    if (!_initialized) await init();
    final box = Hive.box(_obatBox);
    
    // Cari index berdasarkan ID
    for (int i = 0; i < box.length; i++) {
      final item = box.getAt(i);
      if (item['id'] == id) {
        await box.deleteAt(i);
        return 1;
      }
    }
    return 0;
  }

  // TRANSAKSI METHODS
  Future<List<Map<String, dynamic>>> getAllTransaksi() async {
    if (!_initialized) await init();
    final box = Hive.box(_transaksiBox);
    return box.values.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  Future<int> insertTransaksi(Map<String, dynamic> transaksi, List<Map<String, dynamic>> details) async {
    if (!_initialized) await init();
    final transaksiBox = Hive.box(_transaksiBox);
    final detailBox = Hive.box(_detailTransaksiBox);
    
    // Generate ID transaksi
    final transaksiId = transaksiBox.length + 1;
    transaksi['id'] = transaksiId;
    
    // Insert transaksi
    await transaksiBox.add(transaksi);
    
    // Insert details dan update stok
    for (var detail in details) {
      detail['transaksi_id'] = transaksiId;
      detail['id'] = detailBox.length + 1;
      await detailBox.add(detail);
      
      // Kurangi stok
      final obatId = detail['obat_id'] as int;
      final jumlah = detail['jumlah'] as int;
      await updateStokObat(obatId, jumlah, 'keluar');
    }
    
    return transaksiId;
  }

  Future<List<Map<String, dynamic>>> getDetailTransaksi(int transaksiId) async {
    if (!_initialized) await init();
    final box = Hive.box(_detailTransaksiBox);
    
    return box.values
        .where((e) => e['transaksi_id'] == transaksiId)
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }

  // STOK METHODS
  Future<void> updateStokObat(int obatId, int jumlah, String jenis) async {
    if (!_initialized) await init();
    final obatBox = Hive.box(_obatBox);
    final stokBox = Hive.box(_laporanStokBox);
    
    // Cari obat
    Map<String, dynamic>? obat;
    int obatIndex = -1;
    
    for (int i = 0; i < obatBox.length; i++) {
      final item = Map<String, dynamic>.from(obatBox.getAt(i));
      if (item['id'] == obatId) {
        obat = item;
        obatIndex = i;
        break;
      }
    }
    
    if (obat == null) return;
    
    final stokSebelum = obat['stok'] as int;
    final stokSesudah = jenis == 'masuk' ? stokSebelum + jumlah : stokSebelum - jumlah;
    
    // Update stok
    obat['stok'] = stokSesudah;
    obat['updated_at'] = DateTime.now().toIso8601String();
    await obatBox.putAt(obatIndex, obat);
    
    // Insert laporan stok
    await stokBox.add({
      'id': stokBox.length + 1,
      'obat_id': obatId,
      'nama_obat': obat['nama_obat'],
      'jenis_perubahan': jenis,
      'jumlah': jumlah,
      'stok_sebelum': stokSebelum,
      'stok_sesudah': stokSesudah,
      'keterangan': jenis == 'masuk' ? 'Stok masuk' : 'Stok keluar',
      'tanggal': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, dynamic>>> getAllLaporanStok() async {
    if (!_initialized) await init();
    final box = Hive.box(_laporanStokBox);
    return box.values.map((e) => Map<String, dynamic>.from(e)).toList();
  }

  // Compatibility methods untuk query-like operations
  Future<List<Map<String, dynamic>>> query(
    String table, {
    String? orderBy,
    int? limit,
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    if (!_initialized) await init();
    
    Box box;
    switch (table) {
      case 'obat':
        box = Hive.box(_obatBox);
        break;
      case 'transaksi':
        box = Hive.box(_transaksiBox);
        break;
      case 'detail_transaksi':
        box = Hive.box(_detailTransaksiBox);
        break;
      case 'laporan_stok':
        box = Hive.box(_laporanStokBox);
        break;
      default:
        return [];
    }
    
    var result = box.values.map((e) => Map<String, dynamic>.from(e)).toList();
    
    // Apply limit
    if (limit != null && limit > 0) {
      result = result.take(limit).toList();
    }
    
    return result;
  }

  Future<int> insert(String table, Map<String, dynamic> data) async {
    if (!_initialized) await init();
    
    Box box;
    switch (table) {
      case 'obat':
        return await insertObat(data);
      case 'transaksi':
        box = Hive.box(_transaksiBox);
        break;
      case 'detail_transaksi':
        box = Hive.box(_detailTransaksiBox);
        break;
      case 'laporan_stok':
        box = Hive.box(_laporanStokBox);
        break;
      default:
        return 0;
    }
    
    final id = box.length + 1;
    data['id'] = id;
    await box.add(data);
    return id;
  }

  Future<int> update(
    String table,
    Map<String, dynamic> data, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    if (!_initialized) await init();
    
    if (table == 'obat' && where == 'id = ?' && whereArgs != null) {
      return await updateObat(whereArgs[0] as int, data);
    }
    
    return 0;
  }

  Future<int> delete(
    String table, {
    String? where,
    List<dynamic>? whereArgs,
  }) async {
    if (!_initialized) await init();
    
    if (table == 'obat' && where == 'id = ?' && whereArgs != null) {
      return await deleteObat(whereArgs[0] as int);
    }
    
    return 0;
  }

  Future<void> close() async {
    await Hive.close();
    _initialized = false;
  }
}