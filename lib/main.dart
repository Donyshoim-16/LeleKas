import 'dart:async';

import 'package:flutter/material.dart';

import 'screens/login_screen.dart';
import 'screens/produk_screen.dart';
import 'screens/kasir_screen.dart';
import 'screens/riwayat_screen.dart';
import 'screens/tambah_screen.dart';
import 'screens/laporan_screen.dart';
import 'screens/akun_screen.dart';
import 'screens/backup_screen.dart';

import 'services/database_helper.dart';
import 'services/music_service.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const LeleKasApp());

  MusicService.instance.init().catchError((error) {
    debugPrint('Gagal memuat musik: $error');
  });
}

class LeleKasApp extends StatelessWidget {
  const LeleKasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'LeleKas',

      builder: (context, child) {
        return Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              'assets/images/pecellele.jpeg',
              fit: BoxFit.cover,
              width: double.infinity,
              height: double.infinity,
            ),
            Container(
              color: Colors.black.withValues(alpha: 0.20),
            ),
            child ?? const SizedBox.shrink(),
          ],
        );
      },

      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.transparent,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF16A36A),
          primary: const Color(0xFF16A36A),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF123B35),
          foregroundColor: Colors.white,
        ),
        navigationBarTheme: const NavigationBarThemeData(
          backgroundColor: Colors.transparent,
          indicatorColor: Color(0xFFD1F2D9),
        ),
        cardTheme: const CardThemeData(
          color: Colors.white,
          elevation: 2,
        ),
      ),

      home: LoginScreen(
        homeBuilder: (user) => DashboardScreen(user: user),
      ),
    );
  }
}

// ===================================
// DASHBOARD SCREEN
// ===================================

class DashboardScreen extends StatefulWidget {
  final Map<String, Object?> user;

  const DashboardScreen({super.key, required this.user});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int selectedIndex = 0;

  Future<Map<String, double>>? futureDashboard;

  late DateTime waktuSekarang;
  Timer? timer;

  bool get isAdmin => widget.user['role'] == 'admin';

  List<int> get visibleIndices {
    if (isAdmin) {
      return [0, 1, 2, 3, 4, 5, 6, 7];
    }

    return [0, 2, 3];
  }

  @override
  void initState() {
    super.initState();

    waktuSekarang = DateTime.now();

    muatDashboard();

    timer = Timer.periodic(
      const Duration(minutes: 1),
      (timer) {
        if (mounted) {
          setState(() {
            waktuSekarang = DateTime.now();
          });
        }
      },
    );
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  void muatDashboard() {
    futureDashboard = ambilDataDashboard();
  }

  Future<Map<String, double>> ambilDataDashboard() async {
    final database = DatabaseHelper.instance;

    final laporan = await database.getRingkasanLaporan(
      tanggal: DateTime.now(),
      bulanan: false,
    );

    final produk = await database.getSemuaProduk();

    return {
      'omzet': (laporan['omzet'] ?? 0).toDouble(),
      'transaksi': (laporan['jumlah_transaksi'] ?? 0).toDouble(),
      'produk': produk.length.toDouble(),
    };
  }

  String tanggalIndonesia(DateTime tanggal) {
    const hari = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];

    const bulan = [
      'Januari',
      'Februari',
      'Maret',
      'April',
      'Mei',
      'Juni',
      'Juli',
      'Agustus',
      'September',
      'Oktober',
      'November',
      'Desember',
    ];

    return '${hari[tanggal.weekday - 1]}, '
        '${tanggal.day} ${bulan[tanggal.month - 1]} ${tanggal.year}';
  }

  String jamIndonesia(DateTime waktu) {
    final jam = waktu.hour.toString().padLeft(2, '0');
    final menit = waktu.minute.toString().padLeft(2, '0');

    return '$jam:$menit WIB';
  }

  Future<void> logout() async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar dari aplikasi?'),
        content: const Text(
          'Apakah kamu yakin ingin keluar dari akun ini?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );

    if (konfirmasi == true && mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => LoginScreen(
            homeBuilder: (user) => DashboardScreen(user: user),
          ),
        ),
        (route) => false,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,

      body: selectedIndex == 0
          ? dashboardContent()
          : selectedIndex == 1
              ? const ProdukScreen()
              : selectedIndex == 2
                  ? KasirScreen(user: widget.user)
                  : selectedIndex == 3
                      ? const RiwayatScreen()
                      : selectedIndex == 4
                          ? const LaporanScreen()
                          : selectedIndex == 5
                              ? const TambahScreen()
                              : selectedIndex == 6
                                  ? const AkunScreen()
                                  : selectedIndex == 7 && isAdmin
                                      ? const BackupScreen()
                                      : dashboardContent(),

      bottomNavigationBar: NavigationBar(
        backgroundColor: const Color(0xFF123B35),
        indicatorColor: const Color(0xFFD1F2D9),

        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 11,
          ),
        ),

        selectedIndex: visibleIndices.indexOf(selectedIndex),

        onDestinationSelected: (index) {
          setState(() {
            selectedIndex = visibleIndices[index];

            if (selectedIndex == 0) {
              muatDashboard();
            }
          });
        },

        destinations: [
          const NavigationDestination(
            icon: Icon(Icons.dashboard_outlined, color: Colors.white),
            selectedIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),

          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.inventory_2_outlined, color: Colors.white),
              label: 'Produk',
            ),

          const NavigationDestination(
            icon: Icon(Icons.point_of_sale, color: Colors.white),
            label: 'Kasir',
          ),

          const NavigationDestination(
            icon: Icon(Icons.receipt_long, color: Colors.white),
            label: 'Riwayat',
          ),

          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.bar_chart, color: Colors.white),
              label: 'Laporan',
            ),

          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.money_off, color: Colors.white),
              label: 'Pengeluaran',
            ),

          if (isAdmin)
            const NavigationDestination(
              icon: Icons.manage_accounts_outlined,
              selectedIcon: Icon(Icons.manage_accounts),
              label: 'Akun',
            ),

          if (isAdmin)
            const NavigationDestination(
              icon: Icon(Icons.backup_outlined, color: Colors.white),
              selectedIcon: Icon(Icons.backup),
              label: 'Backup',
            ),
        ],
      ),
    );
  }

  // ===================================
  // KONTEN DASHBOARD
  // ===================================

  Widget dashboardContent() {
    return FutureBuilder<Map<String, double>>(
      future: futureDashboard,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'Gagal memuat Dashboard:\n${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ),
          );
        }

        final data = snapshot.data ?? {};

        final omzet = data['omzet'] ?? 0;
        final transaksi = data['transaksi'] ?? 0;
        final produk = data['produk'] ?? 0;

        return SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 190),

              // TANGGAL DAN JAM
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF123B35),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.calendar_month,
                      color: Color(0xFFF5C542),
                      size: 32,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Tanggal dan Waktu',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            tanggalIndonesia(waktuSekarang),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            jamIndonesia(waktuSekarang),
                            style: const TextStyle(
                              color: Color(0xFFF5C542),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // INFORMASI AKUN
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFF123B35),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.person,
                        color: Color(0xFF123B35),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Halo, ${widget.user['nama'] ?? 'Pengguna'}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isAdmin ? 'Administrator' : 'Kasir',
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Keluar',
                      onPressed: logout,
                      icon: const Icon(
                        Icons.logout,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // OMZET
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF123B35),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Penjualan Hari Ini',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      formatRupiah(omzet),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 30,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      transaksi > 0
                          ? '${transaksi.toInt()} transaksi hari ini'
                          : 'Belum ada transaksi hari ini',
                      style: const TextStyle(
                        color: Color(0xFFF5C542),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 22),

              const Text(
                'Ringkasan Warung',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 12),

              Row(
                children: [
                  Expanded(
                    child: summaryCard(
                      'Transaksi',
                      transaksi.toInt().toString(),
                      Icons.receipt_long,
                      const Color(0xFF16A36A),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: summaryCard(
                      'Produk',
                      produk.toInt().toString(),
                      Icons.inventory_2,
                      const Color(0xFF16A36A),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 22),

              const Text(
                'Menu Utama',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),

              const SizedBox(height: 12),

              GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
                children: [
                  if (isAdmin)
                    menuCard('Kelola Produk', Icons.inventory_2, 1),

                  menuCard('Mulai Kasir', Icons.point_of_sale, 2),

                  menuCard('Riwayat Transaksi', Icons.receipt_long, 3),

                  if (isAdmin)
                    menuCard('Laporan Penjualan', Icons.bar_chart, 4),

                  if (isAdmin)
                    menuCard('Pengeluaran', Icons.money_off, 5),

                  if (isAdmin)
                    menuCard('Akun Kasir', Icons.manage_accounts, 6),

                  if (isAdmin)
                    menuCard('Backup & Restore', Icons.backup, 7),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  // ===================================
  // FORMAT RUPIAH
  // ===================================

  String formatRupiah(double angka) {
    final nilai = angka.toInt().toString();

    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $hasil';
  }

  // ===================================
  // KARTU RINGKASAN
  // ===================================

  Widget summaryCard(
    String title,
    String value,
    IconData icon,
    Color color,
  ) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 23,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            title,
            style: const TextStyle(color: Colors.grey),
          ),
        ],
      ),
    );
  }

  // ===================================
  // MENU CARD
  // ===================================

  Widget menuCard(String title, IconData icon, int index) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        setState(() {
          selectedIndex = index;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 32,
              color: const Color(0xFF16A36A),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }
}