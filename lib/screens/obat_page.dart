// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/material.dart';
import '../database/db_helper.dart';

class ObatPage extends StatefulWidget {
  const ObatPage({super.key});

  @override
  State<ObatPage> createState() => _ObatPageState();
}

class _ObatPageState extends State<ObatPage> with WidgetsBindingObserver {
  List<Map<String, dynamic>> obatList = [];
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _loadObat();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // PERBAIKAN: Auto refresh ketika app kembali ke foreground (web tab aktif lagi)
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _loadObat();
    }
  }

  Future<void> _loadObat() async {
    final db = await DatabaseHelper().database;
    final data = await db.query('obat', orderBy: 'nama_obat ASC');
    if (mounted) {
      setState(() => obatList = data);
    }
  }

  List<Map<String, dynamic>> get filteredObat {
    if (searchQuery.isEmpty) return obatList;
    return obatList.where((o) {
      final nama = o['nama_obat'].toString().toLowerCase();
      final kategori = o['kategori'].toString().toLowerCase();
      final query = searchQuery.toLowerCase();
      return nama.contains(query) || kategori.contains(query);
    }).toList();
  }

  Future<void> _deleteObat(int id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Konfirmasi'),
        content: Text('Hapus obat ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Hapus', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final db = await DatabaseHelper().database;
      await db.delete('obat', where: 'id = ?', whereArgs: [id]);
      await _loadObat(); // Refresh data setelah hapus
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Obat berhasil dihapus')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Data Obat')),
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.all(16),
            child: TextField(
              decoration: InputDecoration(
                labelText: 'Cari Obat',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => searchQuery = v),
            ),
          ),
          Expanded(
            child: filteredObat.isEmpty
                ? Center(child: Text('Tidak ada data'))
                : RefreshIndicator(
                    onRefresh: _loadObat,
                    child: ListView.builder(
                      padding: EdgeInsets.all(16),
                      itemCount: filteredObat.length,
                      itemBuilder: (context, index) {
                        final obat = filteredObat[index];
                        final stok = obat['stok'] as int;
                        return Card(
                          margin: EdgeInsets.only(bottom: 12),
                          child: ListTile(
                            leading: CircleAvatar(
                              backgroundColor: stok < 20 ? Colors.red : Colors.green,
                              child: Text(
                                stok.toString(),
                                style: TextStyle(color: Colors.white),
                              ),
                            ),
                            title: Text(
                              obat['nama_obat'],
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            subtitle: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Kategori: ${obat['kategori']}'),
                                Text('Harga: Rp ${(obat['harga'] as double).toStringAsFixed(0)}/${obat['satuan']}'),
                                Text('Expired: ${obat['tanggal_kadaluarsa']}'),
                              ],
                            ),
                            isThreeLine: true,
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(Icons.edit, color: Colors.blue),
                                  onPressed: () async {
                                    await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => ObatFormPage(obat: obat),
                                      ),
                                    );
                                    // Refresh setelah kembali dari edit
                                    _loadObat();
                                  },
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => _deleteObat(obat['id']),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => ObatFormPage()),
          );
          // Refresh setelah kembali dari tambah
          _loadObat();
        },
        child: Icon(Icons.add),
      ),
    );
  }
}

class ObatFormPage extends StatefulWidget {
  final Map<String, dynamic>? obat;
  const ObatFormPage({super.key, this.obat});

  @override
  State<ObatFormPage> createState() => _ObatFormPageState();
}

class _ObatFormPageState extends State<ObatFormPage> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _namaCtrl;
  late TextEditingController _kategoriCtrl;
  late TextEditingController _stokCtrl;
  late TextEditingController _satuanCtrl;
  late TextEditingController _hargaCtrl;
  late TextEditingController _expiredCtrl;

  @override
  void initState() {
    super.initState();
    _namaCtrl = TextEditingController(text: widget.obat?['nama_obat'] ?? '');
    _kategoriCtrl = TextEditingController(text: widget.obat?['kategori'] ?? '');
    _stokCtrl = TextEditingController(text: widget.obat?['stok']?.toString() ?? '0');
    _satuanCtrl = TextEditingController(text: widget.obat?['satuan'] ?? 'Tablet');
    _hargaCtrl = TextEditingController(text: widget.obat?['harga']?.toString() ?? '');
    _expiredCtrl = TextEditingController(text: widget.obat?['tanggal_kadaluarsa'] ?? '');
  }

  @override
  void dispose() {
    _namaCtrl.dispose();
    _kategoriCtrl.dispose();
    _stokCtrl.dispose();
    _satuanCtrl.dispose();
    _hargaCtrl.dispose();
    _expiredCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    final db = await DatabaseHelper().database;
    final now = DateTime.now().toIso8601String();

    final data = {
      'nama_obat': _namaCtrl.text,
      'kategori': _kategoriCtrl.text,
      'stok': int.parse(_stokCtrl.text),
      'satuan': _satuanCtrl.text,
      'harga': double.parse(_hargaCtrl.text),
      'tanggal_kadaluarsa': _expiredCtrl.text,
      'updated_at': now,
    };

    if (widget.obat == null) {
      data['kode_obat'] = 'OBT-${DateTime.now().millisecondsSinceEpoch}';
      data['created_at'] = now;
      await db.insert('obat', data);
    } else {
      await db.update('obat', data, where: 'id = ?', whereArgs: [widget.obat!['id']]);
    }

    if (mounted) {
      Navigator.pop(context, true); // Return true untuk indicate success
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Obat berhasil ${widget.obat == null ? "ditambahkan" : "diubah"}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.obat == null ? 'Tambah Obat' : 'Edit Obat'),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _namaCtrl,
              decoration: InputDecoration(labelText: 'Nama Obat', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _kategoriCtrl,
              decoration: InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _stokCtrl,
              decoration: InputDecoration(labelText: 'Stok', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _satuanCtrl,
              decoration: InputDecoration(labelText: 'Satuan', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _hargaCtrl,
              decoration: InputDecoration(labelText: 'Harga', prefixText: 'Rp ', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _expiredCtrl,
              decoration: InputDecoration(labelText: 'Tanggal Expired (YYYY-MM-DD)', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(padding: EdgeInsets.all(16)),
              child: Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }
}