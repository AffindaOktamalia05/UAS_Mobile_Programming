// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/material.dart';
import '../database/db_helper.dart';

class StokPage extends StatefulWidget {
  const StokPage({super.key});

  @override
  State<StokPage> createState() => _StokPageState();
}

class _StokPageState extends State<StokPage> {
  List<Map<String, dynamic>> stokList = [];

  @override
  void initState() {
    super.initState();
    _loadStok();
  }

  Future<void> _loadStok() async {
    final db = await DatabaseHelper().database;
    final data = await db.query('laporan_stok', orderBy: 'tanggal DESC', limit: 100);
    if (mounted) setState(() => stokList = data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Riwayat Stok')),
      body: stokList.isEmpty
          ? Center(child: Text('Belum ada data riwayat stok'))
          : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: stokList.length,
              itemBuilder: (context, index) {
                final stok = stokList[index];
                final isMasuk = stok['jenis_perubahan'] == 'masuk';
                
                return Card(
                  margin: EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: isMasuk ? Colors.green : Colors.red,
                      child: Icon(
                        isMasuk ? Icons.add : Icons.remove,
                        color: Colors.white,
                      ),
                    ),
                    title: Text(
                      stok['nama_obat'],
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('${isMasuk ? "Masuk" : "Keluar"}: ${stok['jumlah']} unit'),
                        Text('Stok Akhir: ${stok['stok_sesudah']}'),
                        Text('Tanggal: ${stok['tanggal']}'),
                      ],
                    ),
                    isThreeLine: true,
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const StokFormPage()),
          ).then((_) => _loadStok());
        },
        child: Icon(Icons.add),
      ),
    );
  }
}

class StokFormPage extends StatefulWidget {
  const StokFormPage({super.key});

  @override
  State<StokFormPage> createState() => _StokFormPageState();
}

class _StokFormPageState extends State<StokFormPage> {
  final _formKey = GlobalKey<FormState>();
  final _jumlahCtrl = TextEditingController();
  final _keteranganCtrl = TextEditingController();

  String tipe = 'masuk';
  List<Map<String, dynamic>> obatList = [];
  
  int? selectedObatId; 

  @override
  void initState() {
    super.initState();
    _loadObat();
  }

  @override
  void dispose() {
    _jumlahCtrl.dispose();
    _keteranganCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadObat() async {
    final db = await DatabaseHelper().database;
    final data = await db.query('obat', orderBy: 'nama_obat ASC');
    if (mounted) setState(() => obatList = data);
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate() || selectedObatId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lengkapi form!')),
      );
      return;
    }

    final jumlah = int.parse(_jumlahCtrl.text);
    
    final obatTerpilih = obatList.firstWhere((o) => o['id'] == selectedObatId);
    final stokSekarang = obatTerpilih['stok'] as int;

    if (tipe == 'keluar' && jumlah > stokSekarang) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Stok tidak mencukupi!')),
      );
      return;
    }

    try {
      await DatabaseHelper().updateStokObat(
        selectedObatId!, 
        jumlah, 
        tipe
      );

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Stok berhasil diperbarui')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal memperbarui stok: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Tambah/Kurangi Stok')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: EdgeInsets.all(16),
          children: [
            DropdownButtonFormField<int>(
              decoration: InputDecoration(
                labelText: 'Pilih Obat',
                border: OutlineInputBorder(),
              ),
              initialValue: selectedObatId,
              items: obatList.map((o) {
                return DropdownMenuItem<int>(
                  value: o['id'] as int,
                  child: Text('${o['nama_obat']} (Stok: ${o['stok']})'),
                );
              }).toList(),
              onChanged: (v) => setState(() => selectedObatId = v),
              validator: (v) => v == null ? 'Pilih obat' : null,
            ),
            SizedBox(height: 16),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'masuk',
                  label: Text('Masuk'),
                  icon: Icon(Icons.download),
                ),
                ButtonSegment(
                  value: 'keluar',
                  label: Text('Keluar'),
                  icon: Icon(Icons.upload),
                ),
              ],
              selected: {tipe},
              onSelectionChanged: (v) => setState(() => tipe = v.first),
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _jumlahCtrl,
              decoration: InputDecoration(
                labelText: 'Jumlah',
                border: OutlineInputBorder(),
              ),
              keyboardType: TextInputType.number,
              validator: (v) {
                if (v!.isEmpty) return 'Wajib diisi';
                final n = int.tryParse(v);
                if (n == null || n <= 0) return 'Jumlah tidak valid';
                return null;
              },
            ),
            SizedBox(height: 16),
            TextFormField(
              controller: _keteranganCtrl,
              decoration: InputDecoration(
                labelText: 'Keterangan (Opsional)',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            SizedBox(height: 24),
            ElevatedButton(
              onPressed: _save,
              style: ElevatedButton.styleFrom(padding: EdgeInsets.all(16)),
              child: Text('SIMPAN PERUBAHAN STOK'),
            ),
          ],
        ),
      ),
    );
  }
}