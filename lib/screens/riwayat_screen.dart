import 'package:flutter/material.dart';

import '../services/database_helper.dart';

class RiwayatScreen extends StatefulWidget {
  const RiwayatScreen({super.key});

  @override
  State<RiwayatScreen> createState() => _RiwayatScreenState();
}

class _RiwayatScreenState extends State<RiwayatScreen> {
  Future<List<Map<String, Object?>>>? futureRiwayat;

  @override
  void initState() {
    super.initState();
    muatRiwayat();
  }

  void muatRiwayat() {
    futureRiwayat = ambilRiwayat();
  }

  Future<List<Map<String, Object?>>> ambilRiwayat() async {
    final db = await DatabaseHelper.instance.database;

    return await db.query('transaksi', orderBy: 'tanggal DESC');
  }

  String rupiah(int angka) {
    final teks = angka.toString();

    final hasil = teks.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp $hasil';
  }

  String formatTanggal(dynamic tanggal) {
    try {
      final date = DateTime.parse(tanggal.toString());

      final tgl = date.day.toString().padLeft(2, '0');
      final bln = date.month.toString().padLeft(2, '0');
      final jam = date.hour.toString().padLeft(2, '0');
      final menit = date.minute.toString().padLeft(2, '0');

      return '$tgl/$bln/${date.year} • $jam:$menit';
    } catch (_) {
      return tanggal.toString();
    }
  }

  Future<void> tampilkanDetail(Map<String, Object?> transaksi) async {
    final db = await DatabaseHelper.instance.database;

    final detail = await db.query(
      'detail_transaksi',
      where: 'transaksi_id = ?',
      whereArgs: [transaksi['id']],
    );

    if (!mounted) return;

    final namaKasir = transaksi['nama_kasir']?.toString() ?? 'Administrator';

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Detail Transaksi',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('No. Transaksi: ${transaksi['id']}'),

                  Text('Tanggal: ${formatTanggal(transaksi['tanggal'])}'),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      const Icon(
                        Icons.person,
                        size: 18,
                        color: Color(0xFF16A36A),
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Kasir: $namaKasir',
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),

                  const Divider(height: 25),

                  const Text(
                    'Produk Dibeli',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),

                  const SizedBox(height: 10),

                  ...detail.map((item) {
                    final nama = item['nama_produk'] ?? '';

                    final jumlah = (item['jumlah'] as num?)?.toInt() ?? 0;

                    final subtotal = (item['subtotal'] as num?)?.toInt() ?? 0;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('$nama x $jumlah')),
                          Text(rupiah(subtotal)),
                        ],
                      ),
                    );
                  }),

                  const Divider(height: 25),

                  _baris('Total', transaksi['total']),
                  _baris('Bayar', transaksi['bayar']),
                  _baris('Kembalian', transaksi['kembalian']),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Tutup'),
            ),
          ],
        );
      },
    );
  }

  Widget _baris(String judul, dynamic nilai) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(judul),
          Text(
            rupiah((nilai as num?)?.toInt() ?? 0),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),

      appBar: AppBar(
        title: const Text(
          'Riwayat Transaksi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF123B35),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                muatRiwayat();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),

      body: FutureBuilder<List<Map<String, Object?>>>(
        future: futureRiwayat,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat riwayat: ${snapshot.error}'),
            );
          }

          final data = snapshot.data ?? [];

          if (data.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.receipt_long, size: 70, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    'Belum Ada Transaksi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Text('Transaksi yang berhasil akan muncul di sini.'),
                ],
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async {
              setState(() {
                muatRiwayat();
              });

              await futureRiwayat;
            },
            child: ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: data.length,
              itemBuilder: (context, index) {
                final item = data[index];

                final total = (item['total'] as num?)?.toInt() ?? 0;

                final namaKasir =
                    item['nama_kasir']?.toString() ?? 'Administrator';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    contentPadding: const EdgeInsets.all(14),

                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE0F4E9),
                      child: Icon(Icons.receipt_long, color: Color(0xFF16A36A)),
                    ),

                    title: Text(
                      'Transaksi #${item['id']}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),

                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(formatTanggal(item['tanggal'])),

                          const SizedBox(height: 5),

                          Row(
                            children: [
                              const Icon(
                                Icons.person_outline,
                                size: 16,
                                color: Color(0xFF16A36A),
                              ),
                              const SizedBox(width: 5),
                              Expanded(
                                child: Text(
                                  'Kasir: $namaKasir',
                                  style: const TextStyle(color: Colors.black87),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 5),

                          Text(
                            rupiah(total),
                            style: const TextStyle(
                              color: Color(0xFF16A36A),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),

                    trailing: const Icon(Icons.chevron_right),

                    onTap: () => tampilkanDetail(item),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
