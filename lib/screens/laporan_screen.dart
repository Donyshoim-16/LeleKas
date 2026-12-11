import 'package:flutter/material.dart';

import '../services/database_helper.dart';

class LaporanScreen extends StatefulWidget {
  const LaporanScreen({super.key});

  @override
  State<LaporanScreen> createState() => _LaporanScreenState();
}

class _LaporanScreenState extends State<LaporanScreen> {
  bool bulanan = false;
  DateTime tanggalDipilih = DateTime.now();

  Future<Map<String, double>>? futureLaporan;

  @override
  void initState() {
    super.initState();
    muatLaporan();
  }

  void muatLaporan() {
    futureLaporan = DatabaseHelper.instance.getRingkasanLaporan(
      tanggal: tanggalDipilih,
      bulanan: bulanan,
    );
  }

  Future<void> pilihTanggal() async {
    final DateTime? hasil = await showDatePicker(
      context: context,
      initialDate: tanggalDipilih,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (hasil != null) {
      setState(() {
        tanggalDipilih = hasil;
        muatLaporan();
      });
    }
  }

  String formatRupiah(double angka) {
    final nilai = angka.toInt().toString();
    final hasil = nilai.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );
    return 'Rp $hasil';
  }

  String formatTanggal(DateTime tanggal) {
    return '${tanggal.day.toString().padLeft(2, '0')}/'
        '${tanggal.month.toString().padLeft(2, '0')}/'
        '${tanggal.year}';
  }

  Widget kartuLaporan({
    required String judul,
    required String nilai,
    required IconData ikon,
    required Color warna,
  }) {
    return Card(
      color: const Color(0xFF123B35),
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: [
            CircleAvatar(
              radius: 25,
              backgroundColor: warna.withValues(alpha: 0.12),
              child: Icon(ikon, color: warna, size: 27),
            ),
            const SizedBox(width: 15),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    judul,
                    style: const TextStyle(fontSize: 14, color: Colors.white),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    nilai,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      appBar: AppBar(
        toolbarHeight: 80,
        title: const Text(
          'Laporan Keuangan',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF123B35),
        foregroundColor: Colors.white,
      ),

      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('Harian'),
                  icon: Icon(Icons.today),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('Bulanan'),
                  icon: Icon(Icons.calendar_month),
                ),
              ],
              selected: {bulanan},
              onSelectionChanged: (selection) {
                setState(() {
                  bulanan = selection.first;
                  muatLaporan();
                });
              },
            ),

            const SizedBox(height: 15),

            OutlinedButton.icon(
              onPressed: pilihTanggal,
              icon: const Icon(Icons.date_range),
              label: Text(
                bulanan
                    ? 'Bulan ${tanggalDipilih.month}/${tanggalDipilih.year}'
                    : formatTanggal(tanggalDipilih),
              ),
            ),

            const SizedBox(height: 15),

            Expanded(
              child: FutureBuilder<Map<String, double>>(
                future: futureLaporan,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(
                        'Gagal memuat laporan:\n${snapshot.error}',
                        textAlign: TextAlign.center,
                      ),
                    );
                  }

                  final data = snapshot.data ?? {};

                  final omzet = data['omzet'] ?? 0;
                  final jumlahTransaksi = data['jumlah_transaksi'] ?? 0;
                  final pengeluaran = data['pengeluaran'] ?? 0;
                  final keuntungan = data['keuntungan'] ?? 0;

                  return ListView(
                    children: [
                      kartuLaporan(
                        judul: 'Total Omzet',
                        nilai: formatRupiah(omzet),
                        ikon: Icons.trending_up,
                        warna: Colors.green,
                      ),
                      kartuLaporan(
                        judul: 'Jumlah Transaksi',
                        nilai: jumlahTransaksi.toInt().toString(),
                        ikon: Icons.receipt_long,
                        warna: Colors.blue,
                      ),
                      kartuLaporan(
                        judul: 'Total Pengeluaran',
                        nilai: formatRupiah(pengeluaran),
                        ikon: Icons.money_off,
                        warna: Colors.red,
                      ),
                      kartuLaporan(
                        judul: 'Keuntungan',
                        nilai: formatRupiah(keuntungan),
                        ikon: Icons.account_balance_wallet,
                        warna: Colors.orange,
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        '* Keuntungan dihitung dari omzet dikurangi '
                        'pengeluaran yang dicatat.',
                        style: TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
