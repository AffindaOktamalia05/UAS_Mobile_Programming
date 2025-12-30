import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart'; // Penting untuk locale id_ID
import '../database/db_helper.dart';

class LaporanPage extends StatefulWidget {
  const LaporanPage({super.key});

  @override
  State<LaporanPage> createState() => _LaporanPageState();
}

class _LaporanPageState extends State<LaporanPage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  DateTime selectedDate = DateTime.now();
  int selectedMonth = DateTime.now().month;
  int selectedYear = DateTime.now().year;

  Map<String, dynamic> laporanHarian = {};
  Map<String, dynamic> laporanBulanan = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    // Inisialisasi locale id_ID agar tidak error merah
    initializeDateFormatting('id_ID', null); 
    _loadLaporanHarian();
    _loadLaporanBulanan();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadLaporanHarian() async {
    final dbHelper = DatabaseHelper();
    final dateStr = DateFormat('yyyy-MM-dd').format(selectedDate);

    final allTransaksi = await dbHelper.getAllTransaksi();
    
    // Filter transaksi berdasarkan tanggal
    final transaksi = allTransaksi.where((t) {
      final tanggal = t['tanggal'] as String;
      return tanggal.startsWith(dateStr);
    }).toList();

    double totalSales = 0;
    for (var t in transaksi) {
      totalSales += (t['total'] as num).toDouble();
    }

    List<Map<String, dynamic>> topSelling = [];
    Map<int, Map<String, dynamic>> itemSales = {};

    for (var t in transaksi) {
      final transaksiId = t['id'] as int;
      final details = await dbHelper.getDetailTransaksi(transaksiId);
      
      for (var detail in details) {
        final obatId = detail['obat_id'] as int;
        final namaObat = detail['nama_obat'] as String; // Sesuaikan kolom DB
        final jumlah = detail['jumlah'] as int;
        final subtotal = (detail['subtotal'] as num).toDouble();

        if (!itemSales.containsKey(obatId)) {
          itemSales[obatId] = {
            'nama': namaObat,
            'total_qty': 0,
            'total_sales': 0.0,
          };
        }

        itemSales[obatId]!['total_qty'] = 
            (itemSales[obatId]!['total_qty'] as int) + jumlah;
        itemSales[obatId]!['total_sales'] = 
            (itemSales[obatId]!['total_sales'] as double) + subtotal;
      }
    }

    topSelling = itemSales.values.toList();
    topSelling.sort((a, b) => 
        (b['total_qty'] as int).compareTo(a['total_qty'] as int));
    topSelling = topSelling.take(5).toList();

    if (mounted) {
      setState(() {
        laporanHarian = {
          'totalSales': totalSales,
          'totalTransaksi': transaksi.length,
          'topSelling': topSelling,
        };
      });
    }
  }

  Future<void> _loadLaporanBulanan() async {
    final dbHelper = DatabaseHelper();
    final monthStr = '${selectedYear.toString().padLeft(4, '0')}-${selectedMonth.toString().padLeft(2, '0')}';

    final allTransaksi = await dbHelper.getAllTransaksi();
    
    final transaksi = allTransaksi.where((t) {
      final tanggal = t['tanggal'] as String;
      return tanggal.startsWith(monthStr);
    }).toList();

    double totalSales = 0;
    for (var t in transaksi) {
      totalSales += (t['total'] as num).toDouble();
    }

    List<Map<String, dynamic>> topSelling = [];
    Map<int, Map<String, dynamic>> itemSales = {};

    for (var t in transaksi) {
      final transaksiId = t['id'] as int;
      final details = await dbHelper.getDetailTransaksi(transaksiId);
      
      for (var detail in details) {
        final obatId = detail['obat_id'] as int;
        final namaObat = detail['nama_obat'] as String;
        final jumlah = detail['jumlah'] as int;
        final subtotal = (detail['subtotal'] as num).toDouble();

        if (!itemSales.containsKey(obatId)) {
          itemSales[obatId] = {
            'nama': namaObat,
            'total_qty': 0,
            'total_sales': 0.0,
          };
        }

        itemSales[obatId]!['total_qty'] = 
            (itemSales[obatId]!['total_qty'] as int) + jumlah;
        itemSales[obatId]!['total_sales'] = 
            (itemSales[obatId]!['total_sales'] as double) + subtotal;
      }
    }

    topSelling = itemSales.values.toList();
    topSelling.sort((a, b) => 
        (b['total_qty'] as int).compareTo(a['total_qty'] as int));
    topSelling = topSelling.take(10).toList();

    Map<String, Map<String, dynamic>> dailySalesMap = {};
    for (var t in transaksi) {
      final tanggal = t['tanggal'] as String;
      final date = tanggal.split(' ')[0]; // Ambil bagian tanggal saja
      final total = (t['total'] as num).toDouble();

      if (!dailySalesMap.containsKey(date)) {
        dailySalesMap[date] = {
          'sale_date': date,
          'transaction_count': 0,
          'daily_total': 0.0,
        };
      }

      dailySalesMap[date]!['transaction_count'] = 
          (dailySalesMap[date]!['transaction_count'] as int) + 1;
      dailySalesMap[date]!['daily_total'] = 
          (dailySalesMap[date]!['daily_total'] as double) + total;
    }

    List<Map<String, dynamic>> dailySales = dailySalesMap.values.toList();
    dailySales.sort((a, b) => 
        (b['sale_date'] as String).compareTo(a['sale_date'] as String));

    if (mounted) {
      setState(() {
        laporanBulanan = {
          'totalSales': totalSales,
          'totalTransaksi': transaksi.length,
          'topSelling': topSelling,
          'dailySales': dailySales,
        };
      });
    }
  }

  // Gunakan NumberFormat untuk kemudahan
  String _formatCurrency(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Laporan Penjualan'),
        backgroundColor: Colors.teal,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          tabs: const [
            Tab(text: 'Harian'),
            Tab(text: 'Bulanan'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildLaporanHarian(),
          _buildLaporanBulanan(),
        ],
      ),
    );
  }

  Widget _buildLaporanHarian() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.calendar_today, color: Colors.teal),
            title: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate)),
            trailing: const Icon(Icons.edit),
            onTap: () async {
              final date = await showDatePicker(
                context: context,
                initialDate: selectedDate,
                firstDate: DateTime(2020),
                lastDate: DateTime.now(),
              );
              if (date != null) {
                setState(() => selectedDate = date);
                _loadLaporanHarian();
              }
            },
          ),
        ),
        const SizedBox(height: 16),
        _buildSummaryRow(laporanHarian),
        const SizedBox(height: 24),
        const Text('5 Obat Terlaris (Hari Ini)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const Divider(),
        _buildTopSellingList(laporanHarian['topSelling']),
      ],
    );
  }

  Widget _buildLaporanBulanan() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                value: selectedMonth,
                decoration: const InputDecoration(labelText: 'Bulan', border: OutlineInputBorder()),
                items: List.generate(12, (i) => DropdownMenuItem(
                  value: i + 1,
                  child: Text(DateFormat.MMMM('id_ID').format(DateTime(2000, i + 1))),
                )),
                onChanged: (v) {
                  setState(() => selectedMonth = v!);
                  _loadLaporanBulanan();
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                value: selectedYear,
                decoration: const InputDecoration(labelText: 'Tahun', border: OutlineInputBorder()),
                items: List.generate(5, (i) => DropdownMenuItem(
                  value: DateTime.now().year - i,
                  child: Text((DateTime.now().year - i).toString()),
                )),
                onChanged: (v) {
                  setState(() => selectedYear = v!);
                  _loadLaporanBulanan();
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSummaryRow(laporanBulanan),
        const SizedBox(height: 24),
        const Text('Riwayat Penjualan Harian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const Divider(),
        _buildDailySalesList(laporanBulanan['dailySales']),
      ],
    );
  }

  Widget _buildSummaryRow(Map<String, dynamic> data) {
    return Row(
      children: [
        Expanded(child: _buildStatCard('Total Penjualan', _formatCurrency(data['totalSales'] ?? 0), Colors.green)),
        const SizedBox(width: 12),
        Expanded(child: _buildStatCard('Transaksi', '${data['totalTransaksi'] ?? 0}', Colors.blue)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Card(
      color: color.withOpacity(0.1),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Text(title, style: TextStyle(color: color, fontSize: 12)),
            const SizedBox(height: 4),
            Text(value, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 16), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSellingList(List? items) {
    if (items == null || items.isEmpty) return const Center(child: Text('Tidak ada data'));
    return Column(
      children: items.map((item) => ListTile(
        title: Text(item['nama']),
        subtitle: Text('${item['total_qty']} unit terjual'),
        trailing: Text(_formatCurrency(item['total_sales'])),
      )).toList(),
    );
  }

  Widget _buildDailySalesList(List? items) {
    if (items == null || items.isEmpty) return const Center(child: Text('Tidak ada data'));
    return Column(
      children: items.map((item) => ListTile(
        title: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(DateTime.parse(item['sale_date']))),
        subtitle: Text('${item['transaction_count']} transaksi'),
        trailing: Text(_formatCurrency(item['daily_total']), style: const TextStyle(fontWeight: FontWeight.bold)),
      )).toList(),
    );
  }
}