import 'package:flutter/material.dart';
import '../database/db_helper.dart';

class ObatPage extends StatefulWidget {
  const ObatPage({super.key});

  @override
  State<ObatPage> createState() => _ObatPageState();
}

class _ObatPageState extends State<ObatPage> {
  List<Map<String, dynamic>> obatList = [];
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadObat();
  }

  // PERBAIKAN: Menggunakan DatabaseHelper().database dan nama kolom nama_obat
  Future<void> _loadObat() async {
    final db = await DatabaseHelper().database;
    final data = await db.query('obat', orderBy: 'nama_obat ASC');
    setState(() => obatList = data);
  }

  List<Map<String, dynamic>> get filteredObat {
    if (searchQuery.isEmpty) return obatList;
    return obatList.where((o) {
      // PERBAIKAN: Menyesuaikan key ke 'nama_obat'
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
        title: const Text('Konfirmasi'),
        content: const Text('Hapus obat ini?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      // PERBAIKAN: Menggunakan DatabaseHelper().database
      final db = await DatabaseHelper().database;
      await db.delete('obat', where: 'id = ?', whereArgs: [id]);
      _loadObat();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Obat berhasil dihapus')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Data Obat')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Cari Obat',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onChanged: (v) => setState(() => searchQuery = v),
            ),
          ),
          Expanded(
            child: filteredObat.isEmpty
                ? const Center(child: Text('Tidak ada data'))
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filteredObat.length,
                    itemBuilder: (context, index) {
                      final obat = filteredObat[index];
                      final stok = obat['stok'] as int;
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: stok < 20 ? Colors.red : Colors.green,
                            child: Text(
                              stok.toString(),
                              style: const TextStyle(color: Colors.white),
                            ),
                          ),
                          title: Text(
                            obat['nama_obat'], // PERBAIKAN: nama_obat
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Kategori: ${obat['kategori']}'),
                              Text('Harga: Rp ${(obat['harga'] as double).toStringAsFixed(0)}/${obat['satuan']}'),
                              Text('Expired: ${obat['tanggal_kadaluarsa']}'), // PERBAIKAN: tanggal_kadaluarsa
                            ],
                          ),
                          isThreeLine: true,
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.blue),
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (_) => ObatFormPage(obat: obat),
                                    ),
                                  ).then((_) => _loadObat());
                                },
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteObat(obat['id']),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ObatFormPage()),
          ).then((_) => _loadObat());
        },
        child: const Icon(Icons.add),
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
    // PERBAIKAN: Menyesuaikan key dengan nama kolom database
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

    // PERBAIKAN: Map data disesuaikan dengan skema tabel DatabaseHelper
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
      // Tambahkan field wajib untuk data baru
      data['kode_obat'] = 'OBT-${DateTime.now().millisecondsSinceEpoch}';
      data['created_at'] = now;
      await db.insert('obat', data);
    } else {
      await db.update('obat', data, where: 'id = ?', whereArgs: [widget.obat!['id']]);
    }

    if (mounted) {
      Navigator.pop(context);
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
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _namaCtrl,
              decoration: const InputDecoration(labelText: 'Nama Obat', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _kategoriCtrl,
              decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _stokCtrl,
              decoration: const InputDecoration(labelText: 'Stok', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _satuanCtrl,
              decoration: const InputDecoration(labelText: 'Satuan', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _hargaCtrl,
              decoration: const InputDecoration(labelText: 'Harga', prefixText: 'Rp ', border: OutlineInputBorder()),
              keyboardType: TextInputType.number,
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _expiredCtrl,
              decoration: const InputDecoration(labelText: 'Tanggal Expired (YYYY-MM-DD)', border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? 'Wajib diisi' : null,
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(padding: const EdgeInsets.all(16)),
              child: const Text('SIMPAN'),
            ),
          ],
        ),
      ),
    );
  }
}