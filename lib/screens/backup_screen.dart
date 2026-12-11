import 'package:flutter/material.dart';

import '../services/database_helper.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool sedangProses = false;

  static const Color hijau = Color(0xFF123B35);
  static const Color aksen = Color(0xFF16A36A);

  Future<void> backupData() async {
    if (sedangProses) return;

    setState(() => sedangProses = true);

    try {
      final hasil = await DatabaseHelper.instance.backupDatabase();

      if (!mounted) return;

      if (hasil == null) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Backup dibatalkan.')));
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Backup berhasil disimpan: $hasil'),
            duration: const Duration(seconds: 5),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Backup gagal: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => sedangProses = false);
      }
    }
  }

  Future<void> restoreData() async {
    if (sedangProses) return;

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Konfirmasi Restore'),
        content: const Text(
          'Restore akan mengganti seluruh data saat ini '
          'dengan data dari file backup.\n\n'
          'Pastikan kamu sudah memiliki backup terbaru. '
          'Lanjutkan?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Ya, Restore'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    setState(() => sedangProses = true);

    try {
      await DatabaseHelper.instance.restoreDatabase();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Restore selesai. Silakan muat ulang aplikasi.'),
          backgroundColor: aksen,
          duration: Duration(seconds: 5),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Restore gagal: $e'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => sedangProses = false);
      }
    }
  }

  Widget kartuFitur({
    required IconData icon,
    required String judul,
    required String deskripsi,
    required String tombol,
    required Color warna,
    required VoidCallback aksi,
  }) {
    return Card(
      elevation: 3,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: warna.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, size: 32, color: warna),
            ),
            const SizedBox(height: 16),
            Text(
              judul,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
                color: hijau,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              deskripsi,
              style: const TextStyle(color: Colors.black54, height: 1.5),
            ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: sedangProses ? null : aksi,
                icon: Icon(icon),
                label: Text(tombol),
                style: ElevatedButton.styleFrom(
                  backgroundColor: warna,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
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
      backgroundColor: const Color(0xFFF3F7F5),
      appBar: AppBar(
        title: const Text(
          'Backup & Restore',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: hijau,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: hijau,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.security, color: Colors.white, size: 42),
                    SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Keamanan Data LeleKas',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Lindungi data transaksi, produk, '
                            'pengeluaran, dan akun.',
                            style: TextStyle(
                              color: Colors.white70,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              kartuFitur(
                icon: Icons.cloud_upload_outlined,
                judul: 'Backup Database',
                deskripsi:
                    'Simpan salinan seluruh database LeleKas '
                    'ke penyimpanan HP dalam format .db.',
                tombol: 'Buat Backup',
                warna: aksen,
                aksi: backupData,
              ),
              const SizedBox(height: 16),
              kartuFitur(
                icon: Icons.settings_backup_restore,
                judul: 'Restore Database',
                deskripsi:
                    'Pulihkan data LeleKas dari file backup '
                    'yang sebelumnya sudah disimpan.',
                tombol: 'Pilih File Backup',
                warna: Colors.deepOrange,
                aksi: restoreData,
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.orange.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: Colors.orange.withValues(alpha: 0.3),
                  ),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.info_outline, color: Colors.orange),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Simpan file backup di tempat aman. '
                        'Restore akan mengganti data yang sedang '
                        'digunakan dengan data dari file pilihan.',
                        style: TextStyle(height: 1.5, color: Colors.black87),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (sedangProses)
            Container(
              color: Colors.black26,
              child: const Center(
                child: Card(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(color: aksen),
                        SizedBox(height: 14),
                        Text('Sedang memproses data...'),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
