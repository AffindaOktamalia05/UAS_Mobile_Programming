import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:intl/intl.dart'; // Tambahkan untuk format mata uang yang lebih rapi
import '../database/db_helper.dart'; // Pastikan path ini benar
import 'obat_page.dart';
import 'stok_page.dart';
import 'transaksi_page.dart';
import 'laporan_page.dart';
import 'login_page.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String nama = '';
  String role = '';
  int totalObat = 0;
  int stokMenipis = 0;
  double salesHariIni = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      nama = prefs.getString('nama') ?? 'User';
      role = prefs.getString('role') ?? 'staf';
    });

    // Inisialisasi DatabaseHelper
    final dbHelper = DatabaseHelper();
    
    // Ambil semua data obat dan hitung yang stoknya rendah
    final obat = await dbHelper.getAllObat();
    final stokRendah = obat.where((o) => (o['stok'] as int) < 20).toList();
    
    // Hitung penjualan hari ini
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final allTransaksi = await dbHelper.getAllTransaksi();
    
    final transaksiHariIni = allTransaksi.where((t) {
      final tanggal = t['tanggal'] as String;
      return tanggal.startsWith(today);
    }).toList();
    
    double total = 0;
    for (var t in transaksiHariIni) {
      total += (t['total'] as num).toDouble();
    }

    if (mounted) {
      setState(() {
        totalObat = obat.length;
        stokMenipis = stokRendah.length;
        salesHariIni = total;
      });
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi'),
        content: const Text('Yakin ingin logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.clear();
      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const LoginPage()),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Role admin biasanya memiliki akses penuh
    final isAdmin = role.toLowerCase() == 'admin';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Apotek'),
        backgroundColor: Colors.teal,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Data',
            onPressed: _loadData,
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: _logout,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header Welcome Card
            Card(
              elevation: 4,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: LinearGradient(
                    colors: [Colors.teal.shade400, Colors.teal.shade700],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Selamat Datang,', style: TextStyle(color: Colors.white70, fontSize: 16)),
                    Text(
                      nama,
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                      child: Text('Role: ${role.toUpperCase()}', style: const TextStyle(color: Colors.white, fontSize: 12)),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Statistik Ringkas
            Row(
              children: [
                Expanded(
                  child: _buildStatCard(
                    'Total Obat',
                    totalObat.toString(),
                    Icons.medication,
                    Colors.blue,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildStatCard(
                    'Stok Menipis',
                    stokMenipis.toString(),
                    Icons.warning_amber_rounded,
                    Colors.orange,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            _buildStatCard(
              'Penjualan Hari Ini',
              _formatCurrency(salesHariIni),
              Icons.payments_outlined,
              Colors.green,
            ),
            
            const SizedBox(height: 24),
            const Text(
              'Menu Utama',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            
            // Menu Items
            if (isAdmin) ...[
              _buildMenuCard(
                'Data Obat',
                'Kelola master data obat',
                Icons.medical_services_outlined,
                Colors.teal,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ObatPage()),
                ).then((_) => _loadData()),
              ),
              _buildMenuCard(
                'Stok Masuk/Keluar',
                'Manajemen pergerakan stok',
                Icons.inventory_2_outlined,
                Colors.indigo,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const StokPage()),
                ).then((_) => _loadData()),
              ),
            ],
            _buildMenuCard(
              'Transaksi Penjualan',
              'Proses kasir dan transaksi',
              Icons.shopping_cart_checkout,
              Colors.purple,
              () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const TransaksiPage()),
              ).then((_) => _loadData()),
            ),
            if (isAdmin)
              _buildMenuCard(
                'Laporan',
                'Analisis penjualan harian & bulanan',
                Icons.bar_chart_rounded,
                Colors.redAccent,
                () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const LaporanPage()),
                ),
              ),
          ],
        ),
      ),
    );
  }

  String _formatCurrency(double amount) {
    return NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0).format(amount);
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: Colors.grey[600]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuCard(String title, String subtitle, IconData icon, Color color, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          leading: CircleAvatar(
            backgroundColor: color.withOpacity(0.1),
            child: Icon(icon, color: color),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
          trailing: const Icon(Icons.chevron_right, size: 20),
          onTap: onTap,
        ),
      ),
    );
  }
}