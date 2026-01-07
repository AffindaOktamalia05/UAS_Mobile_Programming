// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:url_launcher/url_launcher.dart';
import '../database/db_helper.dart';

// FUNGSI CETAK NOTA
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
            pw.Text('No Struk : ${header['kode_transaksi']}'),
            pw.Text('Tanggal  : ${header['tanggal']}'),
            pw.Text('Kasir    : ${header['created_by'] ?? 'Admin'}'),
            pw.Divider(),
            pw.Table(
              children: items.map((item) {
                return pw.TableRow(
                  children: [
                    pw.Expanded(child: pw.Text(item['nama_obat'].toString())),
                    pw.Text('${item['jumlah']} x '),
                    pw.Text('Rp ${(item['subtotal'] as num).toStringAsFixed(0)}', textAlign: pw.TextAlign.right),
                  ],
                );
              }).toList(),
            ),
            pw.Divider(),
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text('TOTAL', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text('Rp ${(header['total'] as num).toStringAsFixed(0)}', style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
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

// FITUR INOVATIF 1: SHARE KE WHATSAPP
Future<void> _shareWhatsApp(Map<String, dynamic> header, List<Map<String, dynamic>> items) async {
  String message = '''
*APOTEK DIGITAL*
Nota Penjualan

No: ${header['kode_transaksi']}
Tanggal: ${header['tanggal']}
Kasir: ${header['created_by'] ?? 'Admin'}

--- Detail Pembelian ---
''';

  for (var item in items) {
    message += '${item['nama_obat']}\n';
    message += '${item['jumlah']} x Rp ${(item['harga_satuan'] as num).toStringAsFixed(0)} = Rp ${(item['subtotal'] as num).toStringAsFixed(0)}\n\n';
  }

  message += '------------------------\n';
  message += '*TOTAL: Rp ${(header['total'] as num).toStringAsFixed(0)}*\n\n';
  message += 'Terima Kasih';

  final encodedMessage = Uri.encodeComponent(message);
  final whatsappUrl = Uri.parse('https://wa.me/?text=$encodedMessage');
  
  if (await canLaunchUrl(whatsappUrl)) {
    await launchUrl(whatsappUrl, mode: LaunchMode.externalApplication);
  }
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
    final data = await DatabaseHelper().getAllTransaksi();
    // Sort by tanggal descending
    data.sort((a, b) => (b['tanggal'] ?? '').toString().compareTo((a['tanggal'] ?? '').toString()));
    if (mounted) setState(() => transaksiList = data.take(50).toList());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Transaksi Penjualan')),
      body: transaksiList.isEmpty
          ? Center(child: Text('Belum ada transaksi'))
          : ListView.builder(
              padding: EdgeInsets.all(16),
              itemCount: transaksiList.length,
              itemBuilder: (context, index) {
                final t = transaksiList[index];
                return Card(
                  margin: EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: CircleAvatar(child: Icon(Icons.receipt)),
                    title: Text('No: ${t['kode_transaksi']}', style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Total: Rp ${(t['total'] as num).toStringAsFixed(0)}'),
                        Text('Kasir: ${t['created_by'] ?? 'Admin'}'),
                        Text('Tanggal: ${t['tanggal']}'),
                      ],
                    ),
                    trailing: IconButton(
                      icon: Icon(Icons.visibility),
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
            MaterialPageRoute(builder: (_) => TransaksiBaruPage()),
          ).then((_) => _loadTransaksi());
        },
        icon: Icon(Icons.add),
        label: Text('Transaksi Baru'),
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

  @override
  void dispose() {
    _kasirCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadObat() async {
    final data = await DatabaseHelper().getAllObat();
    final filtered = data.where((o) => (o['stok'] as int) > 0).toList();
    filtered.sort((a, b) => (a['nama_obat'] ?? '').toString().compareTo((b['nama_obat'] ?? '').toString()));
    if (mounted) setState(() => obatList = filtered);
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
              SizedBox(height: 16),
              TextField(
                controller: qtyCtrl,
                decoration: InputDecoration(labelText: 'Jumlah', border: OutlineInputBorder()),
                keyboardType: TextInputType.number,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: Text('Batal')),
            TextButton(
              onPressed: () {
                final qty = int.tryParse(qtyCtrl.text) ?? 0;
                if (qty > 0 && qty <= (obat['stok'] as int)) {
                  setState(() {
                    final idx = keranjang.indexWhere((k) => k['obat_id'] == obat['id']);
                    if (idx >= 0) {
                      keranjang[idx]['jumlah'] += qty;
                      keranjang[idx]['subtotal'] = keranjang[idx]['jumlah'] * (obat['harga'] as num).toDouble();
                    } else {
                      keranjang.add({
                        'obat_id': obat['id'],
                        'nama_obat': obat['nama_obat'],
                        'harga_satuan': (obat['harga'] as num).toDouble(),
                        'jumlah': qty,
                        'subtotal': qty * (obat['harga'] as num).toDouble(),
                      });
                    }
                    total = keranjang.fold(0.0, (sum, item) => sum + (item['subtotal'] as double));
                  });
                  Navigator.pop(context);
                }
                qtyCtrl.dispose();
              },
              child: Text('Tambah'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _proses() async {
    if (keranjang.isEmpty) return;

    final now = DateTime.now().toIso8601String();
    final kodeTransaksi = 'TRX-${DateTime.now().millisecondsSinceEpoch}';

    try {
      final transaksi = {
        'kode_transaksi': kodeTransaksi,
        'tanggal': now,
        'total': total,
        'metode_pembayaran': 'Tunai',
        'status': 'Lunas',
        'created_by': _kasirCtrl.text,
        'created_at': now,
      };

      await DatabaseHelper().insertTransaksi(transaksi, keranjang);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Transaksi Berhasil Tersimpan!')));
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
      appBar: AppBar(title: Text('Kasir / Transaksi Baru')),
      body: Column(
        children: [
          Expanded(
            child: obatList.isEmpty
                ? Center(child: Text('Tidak ada obat tersedia'))
                : ListView.builder(
                    padding: EdgeInsets.all(16),
                    itemCount: obatList.length,
                    itemBuilder: (context, index) {
                      final obat = obatList[index];
                      return Card(
                        child: ListTile(
                          title: Text(obat['nama_obat']),
                          subtitle: Text('Rp ${(obat['harga'] as num).toStringAsFixed(0)} | Stok: ${obat['stok']}'),
                          trailing: ElevatedButton(
                            onPressed: () => _tambahKeKeranjang(obat),
                            child: Text('Pilih'),
                          ),
                        ),
                      );
                    },
                  ),
          ),
          if (keranjang.isNotEmpty) ...[
            Divider(height: 1),
            Container(
              padding: EdgeInsets.all(8),
              color: Colors.grey[100],
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: keranjang.map((item) {
                  return ListTile(
                    dense: true,
                    title: Text(item['nama_obat']),
                    subtitle: Text('${item['jumlah']} x Rp ${(item['harga_satuan'] as double).toStringAsFixed(0)}'),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('Rp ${(item['subtotal'] as double).toStringAsFixed(0)}', 
                            style: TextStyle(fontWeight: FontWeight.bold)),
                        SizedBox(width: 8),
                        IconButton(
                          icon: Icon(Icons.delete, color: Colors.red, size: 20),
                          onPressed: () {
                            setState(() {
                              keranjang.remove(item);
                              total = keranjang.fold(0.0, (sum, i) => sum + (i['subtotal'] as double));
                            });
                          },
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
          Divider(height: 1),
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.white,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Item: ${keranjang.length}', style: TextStyle(fontWeight: FontWeight.bold)),
                    Text('Total: Rp ${total.toStringAsFixed(0)}', 
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                  ],
                ),
                SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: keranjang.isEmpty ? null : _proses,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.blue, 
                      foregroundColor: Colors.white,
                      padding: EdgeInsets.all(16),
                    ),
                    child: Text('BAYAR SEKARANG'),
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
    final allTransaksi = await DatabaseHelper().getAllTransaksi();
    final t = allTransaksi.where((tr) => tr['id'] == widget.id).toList();
    final d = await DatabaseHelper().getDetailTransaksi(widget.id);
    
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
        title: Text('Nota Transaksi'),
        actions: [
          if (header != null) ...[
            IconButton(
              icon: Icon(Icons.print),
              tooltip: 'Cetak PDF',
              onPressed: () => _cetakNota(header!, items),
            ),
            IconButton(
              icon: Icon(Icons.share),
              tooltip: 'Share via WhatsApp',
              onPressed: () => _shareWhatsApp(header!, items),
            ),
          ]
        ],
      ),
      body: header == null
          ? Center(child: CircularProgressIndicator())
          : ListView(
              padding: EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Text('APOTEK DIGITAL', 
                              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                        ),
                        SizedBox(height: 8),
                        Divider(),
                        Text('No: ${header!['kode_transaksi']}', style: TextStyle(fontWeight: FontWeight.bold)),
                        Text('Tanggal: ${header!['tanggal']}'),
                        Text('Kasir: ${header!['created_by'] ?? 'Admin'}'),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 16),
                Text('Detail Pembelian:', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                ...items.map((item) => Card(
                      child: ListTile(
                        title: Text(item['nama_obat']),
                        subtitle: Text('${item['jumlah']} x Rp ${(item['harga_satuan'] as num).toStringAsFixed(0)}'),
                        trailing: Text('Rp ${(item['subtotal'] as num).toStringAsFixed(0)}',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                      ),
                    )),
                Divider(thickness: 2),
                Card(
                  color: Colors.green[50],
                  child: ListTile(
                    title: Text('TOTAL PEMBAYARAN', style: TextStyle(fontWeight: FontWeight.bold)),
                    trailing: Text('Rp ${(header!['total'] as num).toStringAsFixed(0)}',
                        style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green)),
                  ),
                ),
                SizedBox(height: 16),
                Center(
                  child: Text('Terima Kasih', style: TextStyle(fontSize: 16)),
                ),
              ],
            ),
    );
  }
}