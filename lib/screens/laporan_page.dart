// ignore_for_file: prefer_const_constructors, prefer_const_literals_to_create_immutables

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:url_launcher/url_launcher.dart';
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
    
    final transaksi = allTransaksi.where((t) {
      final tanggal = t['tanggal'] as String;
      return tanggal.startsWith(dateStr);
    }).toList();

    double totalSales = 0;
    Map<int, Map<String, dynamic>> itemSales = {};

    for (var t in transaksi) {
      totalSales += (t['total'] as num).toDouble();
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

        itemSales[obatId]!['total_qty'] = (itemSales[obatId]!['total_qty'] as int) + jumlah;
        itemSales[obatId]!['total_sales'] = (itemSales[obatId]!['total_sales'] as double) + subtotal;
      }
    }

    List<Map<String, dynamic>> topSelling = itemSales.values.toList();
    topSelling.sort((a, b) => (b['total_qty'] as int).compareTo(a['total_qty'] as int));

    if (mounted) {
      setState(() {
        laporanHarian = {
          'totalSales': totalSales,
          'totalTransaksi': transaksi.length,
          'topSelling': topSelling.take(5).toList(),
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
    Map<int, Map<String, dynamic>> itemSales = {};
    Map<String, Map<String, dynamic>> dailySalesMap = {};

    for (var t in transaksi) {
      totalSales += (t['total'] as num).toDouble();
      final tanggalFull = t['tanggal'] as String;
      final dateOnly = tanggalFull.split(' ')[0];

      if (!dailySalesMap.containsKey(dateOnly)) {
        dailySalesMap[dateOnly] = {
          'sale_date': dateOnly,
          'transaction_count': 0,
          'daily_total': 0.0,
        };
      }
      dailySalesMap[dateOnly]!['transaction_count'] = (dailySalesMap[dateOnly]!['transaction_count'] as int) + 1;
      dailySalesMap[dateOnly]!['daily_total'] = (dailySalesMap[dateOnly]!['daily_total'] as double) + (t['total'] as num).toDouble();

      final details = await dbHelper.getDetailTransaksi(t['id'] as int);
      for (var detail in details) {
        final obatId = detail['obat_id'] as int;
        if (!itemSales.containsKey(obatId)) {
          itemSales[obatId] = {'nama': detail['nama_obat'], 'total_qty': 0, 'total_sales': 0.0};
        }
        itemSales[obatId]!['total_qty'] = (itemSales[obatId]!['total_qty'] as int) + (detail['jumlah'] as int);
        itemSales[obatId]!['total_sales'] = (itemSales[obatId]!['total_sales'] as double) + (detail['subtotal'] as num).toDouble();
      }
    }

    List<Map<String, dynamic>> topSelling = itemSales.values.toList();
    topSelling.sort((a, b) => (b['total_qty'] as int).compareTo(a['total_qty'] as int));

    List<Map<String, dynamic>> dailyList = dailySalesMap.values.toList();
    dailyList.sort((a, b) => (b['sale_date'] as String).compareTo(a['sale_date'] as String));

    if (mounted) {
      setState(() {
        laporanBulanan = {
          'totalSales': totalSales,
          'totalTransaksi': transaksi.length,
          'topSelling': topSelling.take(10).toList(),
          'dailySales': dailyList,
        };
      });
    }
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  // FITUR INOVATIF 2: EXPORT LAPORAN KE EMAIL
  Future<void> _exportLaporanEmail() async {
    final isHarian = _tabController.index == 0;
    final data = isHarian ? laporanHarian : laporanBulanan;
    
    String subject = isHarian 
        ? 'Laporan Harian ${DateFormat('dd MMM yyyy', 'id_ID').format(selectedDate)}'
        : 'Laporan Bulanan ${DateFormat('MMMM yyyy', 'id_ID').format(DateTime(selectedYear, selectedMonth))}';
    
    String body = '''
APOTEK DIGITAL
$subject

=================================

Total Penjualan: ${_formatCurrency((data['totalSales'] ?? 0).toDouble())}
Total Transaksi: ${data['totalTransaksi'] ?? 0}

=================================
${isHarian ? 'Top 5 Obat Terlaris' : 'Top 10 Obat Terlaris'}
=================================

''';

    final topSelling = data['topSelling'] as List?;
    if (topSelling != null && topSelling.isNotEmpty) {
      for (var i = 0; i < topSelling.length; i++) {
        final item = topSelling[i];
        body += '${i + 1}. ${item['nama']}\n';
        body += '   Terjual: ${item['total_qty']} unit\n';
        body += '   Total: ${_formatCurrency((item['total_sales'] as num).toDouble())}\n\n';
      }
    }

    final encodedSubject = Uri.encodeComponent(subject);
    final encodedBody = Uri.encodeComponent(body);
    final mailtoUrl = Uri.parse('mailto:?subject=$encodedSubject&body=$encodedBody');
    
    if (await canLaunchUrl(mailtoUrl)) {
      await launchUrl(mailtoUrl);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Laporan Penjualan', style: TextStyle(color: Colors.white)),
        backgroundColor: Colors.teal,
        actions: [
          IconButton(
            icon: Icon(Icons.email, color: Colors.white),
            tooltip: 'Kirim Laporan via Email',
            onPressed: _exportLaporanEmail,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.white,
          labelColor: Colors.white,
          unselectedLabelColor: Colors.white70,
          tabs: [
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
      padding: EdgeInsets.all(16),
      children: [
        Card(
          elevation: 2,
          child: ListTile(
            leading: Icon(Icons.calendar_today, color: Colors.teal),
            title: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate)),
            trailing: Icon(Icons.edit),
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
        SizedBox(height: 16),
        _buildSummaryRow(laporanHarian),
        SizedBox(height: 24),
        Text('5 Obat Terlaris (Hari Ini)',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Divider(),
        _buildTopSellingList(laporanHarian['topSelling']),
      ],
    );
  }

  Widget _buildLaporanBulanan() {
    return ListView(
      padding: EdgeInsets.all(16),
      children: [
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<int>(
                key: ValueKey('month_$selectedMonth'),
                initialValue: selectedMonth,
                decoration: InputDecoration(
                    labelText: 'Bulan', border: OutlineInputBorder()),
                items: List.generate(12, (i) {
                  final monthNum = i + 1;
                  return DropdownMenuItem(
                    value: monthNum,
                    child: Text(DateFormat.MMMM('id_ID')
                        .format(DateTime(2000, monthNum))),
                  );
                }),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => selectedMonth = v);
                    _loadLaporanBulanan();
                  }
                },
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<int>(
                key: ValueKey('year_$selectedYear'),
                initialValue: selectedYear,
                decoration: InputDecoration(
                    labelText: 'Tahun', border: OutlineInputBorder()),
                items: List.generate(5, (i) {
                  final year = DateTime.now().year - i;
                  return DropdownMenuItem(
                    value: year,
                    child: Text(year.toString()),
                  );
                }),
                onChanged: (v) {
                  if (v != null) {
                    setState(() => selectedYear = v);
                    _loadLaporanBulanan();
                  }
                },
              ),
            ),
          ],
        ),
        SizedBox(height: 16),
        _buildSummaryRow(laporanBulanan),
        SizedBox(height: 24),
        Text('Riwayat Penjualan Harian',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        Divider(),
        _buildDailySalesList(laporanBulanan['dailySales']),
      ],
    );
  }

  Widget _buildSummaryRow(Map<String, dynamic> data) {
    return Row(
      children: [
        Expanded(
            child: _buildStatCard(
                'Total Penjualan',
                _formatCurrency((data['totalSales'] ?? 0).toDouble()),
                Colors.green)),
        SizedBox(width: 12),
        Expanded(
            child: _buildStatCard(
                'Transaksi', '${data['totalTransaksi'] ?? 0}', Colors.blue)),
      ],
    );
  }

  Widget _buildStatCard(String title, String value, Color color) {
    return Card(
      color: color.withValues(alpha: 0.1),
      elevation: 0,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Text(title, style: TextStyle(color: color, fontSize: 12)),
            SizedBox(height: 4),
            Text(value,
                style: TextStyle(
                    color: color, fontWeight: FontWeight.bold, fontSize: 16),
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }

  Widget _buildTopSellingList(List? items) {
    if (items == null || items.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text('Tidak ada data')),
      );
    }
    
    return Column(
      children: items.map((item) {
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(item['nama'] ?? 'Tanpa Nama'),
          subtitle: Text('${item['total_qty']} unit terjual'),
          trailing:
              Text(_formatCurrency((item['total_sales'] as num).toDouble())),
        );
      }).toList(),
    );
  }

  Widget _buildDailySalesList(List? items) {
    if (items == null || items.isEmpty) {
      return Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: Text('Tidak ada data')),
      );
    }

    return Column(
      children: items.map((item) {
        final DateTime date = DateTime.parse(item['sale_date']);
        return ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(DateFormat('dd MMMM yyyy', 'id_ID').format(date)),
          subtitle: Text('${item['transaction_count']} transaksi'),
          trailing: Text(
            _formatCurrency((item['daily_total'] as num).toDouble()),
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        );
      }).toList(),
    );
  }
}