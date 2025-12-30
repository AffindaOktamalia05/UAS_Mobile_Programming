import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../database/db_helper.dart';

// FUNGSI CETAK NOTA (SUDAH DIPERBAIKI)
Future<void> _cetakNota(Map<String, dynamic> header, List<Map<String, dynamic>> items) async {
  final pdf = pw.Document();

  pdf.addPage(
    pw.Page(
      pageFormat: PdfPageFormat.roll80,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Center(child: pw.Text('APOTEK DIGITAL', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16))),
            pw.Center(child: pw.Text('Nota Penjualan')),
            pw.Divider(),
            pw.Text('No Struk : ${header['no_transaksi']}'),
            pw.Text('Tanggal  : ${header['tanggal']}'),
            pw.Text('Kasir    : ${header['kasir']}'),
            pw.Divider(),
            pw.Table(
              children: items.map((item) {
                return pw.TableRow(
                  children: [
                    pw.Expanded(child: pw.Text(item['nama_obat'].toString())),
                    pw.Text('${item['jumlah']} x '),
                    pw.Text(item['subtotal'].toString(), textAlign: pw.TextAlign.right),
                  ],
                );
              }).toList(),
            ),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text('Rp ${header['total']}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              ],
            ),
            pw.SizedBox(height: 10),
            pw.Center(child: pw.Text('Terima Kasih')),
          ],
        );
      },
    ),
  );

  await Printing.layoutPdf(onLayout: (format) async => pdf.save());
}

class TransaksiPage extends StatefulWidget {
  const TransaksiPage({super.key});

  @override
  State<TransaksiPage> createState() => _TransaksiPageState();
}

class _TransaksiPageState extends State<TransaksiPage> {
  List<Map<String, dynamic>> transaksiList = [];

  @override
  void initState() {
    super.initState();
    _loadTransaksi();
  }

  Future<void> _loadTransaksi() async {
    final db = await DatabaseHelper().database;
    final data = await db.query('transaksi', orderBy: 'tanggal DESC', limit: 50);
    if (mounted) setState(() => transaksiList = data);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Transaksi Penjualan')),
      body: transaksiList.isEmpty
          ? const Center(child: Text('Belum ada transaksi'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: transaksiList.length,
              itemBuilder: (context, index) {
                final t = transaksiList[index];
                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const CircleAvatar(child: Icon(Icons.receipt)),
                    title: Text('No: ${t['no_transaksi']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total: Rp ${(t['total'] as num).toStringAsFixed(0)}'),
                        Text('Kasir: ${t['kasir']}'),
                        Text('Tanggal: ${t['tanggal']}'),
                      ],
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.visibility),
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => DetailTransaksiPage(id: t['id'])),
                        ).then((_) => _loadTransaksi());
                      },
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const TransaksiBaruPage()),
          ).then((_) => _loadTransaksi());
        },
        icon: const Icon(Icons.add),
        label: const Text('Transaksi Baru'),
      ),
    );
  }
}

class TransaksiBaruPage extends StatefulWidget {
  const TransaksiBaruPage({super.key});

  @override
  State<TransaksiBaruPage> createState() => _TransaksiBaruPageState();
}

class _TransaksiBaruPageState extends State<TransaksiBaruPage> {
  final _kasirCtrl = TextEditingController(text: "Admin");
  List<Map<String, dynamic>> obatList = [];
  List<Map<String, dynamic>> keranjang = [];
  double total = 0;

  @override
  void initState() {
    super.initState();
    _loadObat();
  }

  Future<void> _loadObat() async {
    final db = await DatabaseHelper().database;
    final data = await db.query('obat', where: 'stok > 0', orderBy: 'nama_obat ASC');
    if (mounted) setState(() => obatList = data);
  }

  void _tambahKeKeranjang(Map<String, dynamic> obat) {
    showDialog(
      context: context,
      builder: (context) {
        final qtyCtrl = TextEditingController(text: '1');
        return AlertDialog(
          title: Text('Tambah ${obat['nama_obat']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Stok tersedia: ${obat['stok']}'),
              const SizedBox(height: 16),
              TextField(
                controller: qtyCtrl,
                decoration: const InputDecoration(labelText: 'Jumlah', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
            TextButton(
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text) ?? 0;
                if (qty > 0 && qty <= (obat['stok'] as int)) {
                  setState(() {
                    final idx = keranjang.indexWhere((k) => k['id'] == obat['id']);
                    if (idx >= 0) {
                      keranjang[idx]['jumlah'] += qty;
                      keranjang[idx]['subtotal'] = keranjang[idx]['jumlah'] * (obat['harga'] as double);
                    } else {
                      keranjang.add({
                        'id': obat['id'],
                        'nama_obat': obat['nama_obat'],
                        'harga': obat['harga'],
                        'jumlah': qty,
                        'subtotal': qty * (obat['harga'] as double),
                      });
                    }
                    total = keranjang.fold(0, (sum, item) => sum + (item['subtotal'] as double));
                  });
                  Navigator.pop(context);
                }
              },
              child: const Text('Tambah'),
            ),
          ],
        );
      },
    );
  }

  // PERBAIKAN LOGIKA SIMPAN (MENGATASI SQL LOGIC ERROR)
  Future<void> _proses() async {
    if (keranjang.isEmpty) return;

    final db = await DatabaseHelper().database;
    final now = DateFormat('yyyy-MM-dd HH:mm:ss').format(DateTime.now());
    final noTransaksi = 'TRX-${DateTime.now().millisecondsSinceEpoch}';

    try {
      // 1. Insert ke tabel transaksi (Wajib menyertakan semua kolom NOT NULL)
      final transaksiId = await db.insert('transaksi', {
        'no_transaksi': noTransaksi,
        'tanggal': now,
        'kasir': _kasirCtrl.text,
        'total': total,
        'bayar': total, // Sesuai skema DatabaseHelper
        'kembalian': 0.0, // Sesuai skema DatabaseHelper
        'created_at': now,
      });

      // 2. Insert ke detail_transaksi & Update Stok
      for (var item in keranjang) {
        await db.insert('detail_transaksi', {
          'transaksi_id': transaksiId,
          'obat_id': item['id'],
          'nama_obat': item['nama_obat'],
          'jumlah': item['jumlah'],
          'harga': item['harga'],
          'subtotal': item['subtotal'],
        });
        
        // Panggil fungsi Helper untuk update stok & laporan_stok secara atomik
        await DatabaseHelper().updateStokObat(item['id'], item['jumlah'], 'keluar');
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Transaksi Berhasil Tersimpan!')));
        Navigator.pop(context);
      }
    } catch (e) {
      debugPrint("Gagal Simpan Transaksi: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kasir / Transaksi Baru')),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              itemCount: obatList.length,
              itemBuilder: (context, index) {
                final obat = obatList[index];
                return ListTile(
                  title: Text(obat['nama_obat']),
                  subtitle: Text('Rp ${obat['harga']} | Stok: ${obat['stok']}'),
                  trailing: ElevatedButton(
                    onPressed: () => _tambahKeKeranjang(obat),
                    child: const Text('Pilih'),
                  ),
                );
              },
            ),
          ),
          const Divider(height: 1),
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Item: ${keranjang.length}', style: const TextStyle(fontWeight: FontWeight.bold)),
                    Text('Total: Rp ${total.toStringAsFixed(0)}', 
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: keranjang.isEmpty ? null : _proses,
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                    child: const Text('BAYAR SEKARANG'),
                  ),
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}

class DetailTransaksiPage extends StatefulWidget {
  final int id;
  const DetailTransaksiPage({super.key, required this.id});

  @override
  State<DetailTransaksiPage> createState() => _DetailTransaksiPageState();
}

class _DetailTransaksiPageState extends State<DetailTransaksiPage> {
  Map<String, dynamic>? header;
  List<Map<String, dynamic>> items = [];

  Future<void> _loadDetail() async {
    final db = await DatabaseHelper().database;
    final t = await db.query('transaksi', where: 'id = ?', whereArgs: [widget.id]);
    final d = await db.query('detail_transaksi', where: 'transaksi_id = ?', whereArgs: [widget.id]);
    if (mounted) {
      setState(() {
        header = t.isNotEmpty ? t.first : null;
        items = d;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _loadDetail();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nota Transaksi'),
        actions: [
          if (header != null)
            IconButton(
              icon: const Icon(Icons.print),
              onPressed: () => _cetakNota(header!, items),
            )
        ],
      ),
      body: header == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text('No: ${header!['no_transaksi']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                Text('Tanggal: ${header!['tanggal']}'),
                Text('Kasir: ${header!['kasir']}'),
                const Divider(),
                ...items.map((item) => ListTile(
                      title: Text(item['nama_obat']),
                      subtitle: Text('${item['jumlah']} x Rp ${item['harga']}'),
                      trailing: Text('Rp ${item['subtotal']}'),
                    )),
                const Divider(),
                ListTile(
                  title: const Text('TOTAL', style: TextStyle(fontWeight: FontWeight.bold)),
                  trailing: Text('Rp ${header!['total']}',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                )
              ],
            ),
    );
  }
}