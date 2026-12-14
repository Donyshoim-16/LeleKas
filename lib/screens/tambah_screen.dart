import 'package:flutter/material.dart';

import '../models/pengeluaran.dart';
import '../services/database_helper.dart';

class TambahScreen extends StatefulWidget {
  const TambahScreen({super.key});

  @override
  State<TambahScreen> createState() => _TambahScreenState();
}

class _TambahScreenState extends State<TambahScreen> {
  final namaController = TextEditingController();
  final nominalController = TextEditingController();
  final keteranganController = TextEditingController();

  String kategori = 'Bahan Baku';
  DateTime tanggal = DateTime.now();

  bool loading = false;

  Future<List<Pengeluaran>>? futurePengeluaran;

  final List<String> daftarKategori = [
    'Bahan Baku',
    'Operasional',
    'Listrik',
    'Transportasi',
    'Gaji',
    'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    muatPengeluaran();
  }

  @override
  void dispose() {
    namaController.dispose();
    nominalController.dispose();
    keteranganController.dispose();
    super.dispose();
  }

  String formatTanggal(DateTime date) {
    final hari = date.day.toString().padLeft(2, '0');
    final bulan = date.month.toString().padLeft(2, '0');
    return '$hari/$bulan/${date.year}';
  }

  String rupiah(num angka) {
    final teks = angka.toInt().toString();
    final hasil = teks.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );
    return 'Rp $hasil';
  }

  String tanggalDatabase(DateTime date) {
    final bulan = date.month.toString().padLeft(2, '0');
    final hari = date.day.toString().padLeft(2, '0');
    return '${date.year}-$bulan-$hari';
  }

  void muatPengeluaran() {
    futurePengeluaran = DatabaseHelper.instance.getSemuaPengeluaran();
  }

  Future<void> pilihTanggal() async {
    final hasil = await showDatePicker(
      context: context,
      initialDate: tanggal,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (hasil != null) {
      setState(() {
        tanggal = hasil;
      });
    }
  }

  void kosongkanForm() {
    namaController.clear();
    nominalController.clear();
    keteranganController.clear();
    kategori = 'Bahan Baku';
    tanggal = DateTime.now();
  }

  Future<void> simpanPengeluaran({Pengeluaran? dataLama}) async {
    final nama = namaController.text.trim();
    final nominal = double.tryParse(nominalController.text.trim());

    if (nama.isEmpty || nominal == null || nominal <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Isi nama dan nominal dengan benar'),
        ),
      );
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      final data = Pengeluaran(
        id: dataLama?.id,
        nama: nama,
        nominal: nominal,
        kategori: kategori,
        tanggal: tanggalDatabase(tanggal),
        keterangan: keteranganController.text.trim(),
      );

      if (dataLama == null) {
        await DatabaseHelper.instance.tambahPengeluaran(data);
      } else {
        await DatabaseHelper.instance.ubahPengeluaran(data);
      }

      if (!mounted) return;

      setState(() {
        loading = false;
        kosongkanForm();
        muatPengeluaran();
      });

      Navigator.pop(context);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            dataLama == null
                ? 'Pengeluaran berhasil ditambahkan'
                : 'Pengeluaran berhasil diperbarui',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Terjadi kesalahan: $e')),
      );
    }
  }

  void bukaForm({Pengeluaran? data}) {
    if (data != null) {
      namaController.text = data.nama;
      nominalController.text = data.nominal.toInt().toString();
      keteranganController.text = data.keterangan;
      kategori = data.kategori;

      try {
        tanggal = DateTime.parse(data.tanggal);
      } catch (_) {
        tanggal = DateTime.now();
      }
    } else {
      kosongkanForm();
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, ubahState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      data == null
                          ? 'Tambah Pengeluaran'
                          : 'Edit Pengeluaran',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),

                    TextField(
                      controller: namaController,
                      decoration: const InputDecoration(
                        labelText: 'Nama Pengeluaran',
                        hintText: 'Contoh: Beli lele',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.shopping_bag),
                      ),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: nominalController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Nominal',
                        hintText: 'Contoh: 150000',
                        prefixText: 'Rp ',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.payments),
                      ),
                    ),
                    const SizedBox(height: 14),

                    DropdownButtonFormField<String>(
                      initialValue: kategori,
                      decoration: const InputDecoration(
                        labelText: 'Kategori',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.category),
                      ),
                      items: daftarKategori.map((item) {
                        return DropdownMenuItem(
                          value: item,
                          child: Text(item),
                        );
                      }).toList(),
                      onChanged: (value) {
                        if (value != null) {
                          ubahState(() {
                            kategori = value;
                          });
                        }
                      },
                    ),
                    const SizedBox(height: 14),

                    OutlinedButton.icon(
                      onPressed: () async {
                        final hasil = await showDatePicker(
                          context: context,
                          initialDate: tanggal,
                          firstDate: DateTime(2020),
                          lastDate: DateTime(2100),
                        );

                        if (hasil != null) {
                          ubahState(() {
                            tanggal = hasil;
                          });
                        }
                      },
                      icon: const Icon(Icons.calendar_month),
                      label: Text(formatTanggal(tanggal)),
                    ),
                    const SizedBox(height: 14),

                    TextField(
                      controller: keteranganController,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Keterangan',
                        hintText: 'Keterangan tambahan (opsional)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: loading
                            ? null
                            : () => simpanPengeluaran(dataLama: data),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF16A36A),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                        child: loading
                            ? const CircularProgressIndicator(
                                color: Colors.white,
                              )
                            : Text(
                                data == null
                                    ? 'Simpan Pengeluaran'
                                    : 'Simpan Perubahan',
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> hapusPengeluaran(Pengeluaran data) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Pengeluaran?'),
        content: Text('Hapus "${data.nama}" dari daftar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (konfirmasi == true && data.id != null) {
      await DatabaseHelper.instance.hapusPengeluaran(data.id!);

      if (!mounted) return;

      setState(() {
        muatPengeluaran();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Pengeluaran berhasil dihapus'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),
      appBar: AppBar(
        title: const Text(
          'Pengeluaran Warung',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: const Color(0xFF123B35),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                muatPengeluaran();
              });
            },
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => bukaForm(),
        backgroundColor: const Color(0xFF16A36A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah'),
      ),
      body: FutureBuilder<List<Pengeluaran>>(
        future: futurePengeluaran,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat data: ${snapshot.error}'),
            );
          }

          final data = snapshot.data ?? [];

          if (data.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.money_off,
                    size: 70,
                    color: Colors.grey,
                  ),
                  SizedBox(height: 12),
                  Text(
                    'Belum Ada Pengeluaran',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'Tekan tombol Tambah untuk mencatat pengeluaran.',
                  ),
                ],
              ),
            );
          }

          final total = data.fold<double>(
            0,
            (jumlah, item) => jumlah + item.nominal,
          );

          return Column(
            children: [
              Container(
                width: double.infinity,
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFF123B35),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Total Pengeluaran Tercatat',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      rupiah(total),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 90),
                  itemCount: data.length,
                  itemBuilder: (context, index) {
                    final item = data[index];

                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE0F4E9),
                          child: Icon(
                            Icons.money_off,
                            color: Color(0xFF16A36A),
                          ),
                        ),
                        title: Text(
                          item.nama,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rupiah(item.nominal),
                                style: const TextStyle(
                                  color: Color(0xFF16A36A),
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text('Kategori: ${item.kategori}'),
                              Text('Tanggal: ${item.tanggal}'),
                            ],
                          ),
                        ),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              bukaForm(data: item);
                            } else if (value == 'hapus') {
                              hapusPengeluaran(item);
                            }
                          },
                          itemBuilder: (context) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit'),
                            ),
                            PopupMenuItem(
                              value: 'hapus',
                              child: Text('Hapus'),
                            ),
                          ],
                        ),
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (context) => AlertDialog(
                              title: Text(item.nama),
                              content: Text(
                                'Nominal: ${rupiah(item.nominal)}\n'
                                'Kategori: ${item.kategori}\n'
                                'Tanggal: ${item.tanggal}\n'
                                'Keterangan: ${item.keterangan}',
                              ),
                              actions: [
                                TextButton(
                                  onPressed: () => Navigator.pop(context),
                                  child: const Text('Tutup'),
                                ),
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}