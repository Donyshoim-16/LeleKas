import 'package:flutter/material.dart';

import '../services/database_helper.dart';

class ProdukScreen extends StatefulWidget {
  const ProdukScreen({super.key});

  @override
  State<ProdukScreen> createState() => _ProdukScreenState();
}

class _ProdukScreenState extends State<ProdukScreen> {
  late Future<List<Map<String, Object?>>> futureProduk;

  final TextEditingController cariController = TextEditingController();

  String kataKunci = '';

  @override
  void initState() {
    super.initState();
    muatProduk();
  }

  void muatProduk() {
    futureProduk = DatabaseHelper.instance.getSemuaProduk();
  }

  void refreshProduk() {
    if (!mounted) return;

    setState(() {
      muatProduk();
    });
  }

  @override
  void dispose() {
    cariController.dispose();
    super.dispose();
  }

  List<Map<String, Object?>> cariProduk(
    List<Map<String, Object?>> data,
  ) {
    if (kataKunci.trim().isEmpty) return data;

    return data.where((produk) {
      final nama = produk['nama'].toString().toLowerCase();
      final kategori = produk['kategori'].toString().toLowerCase();
      final kata = kataKunci.toLowerCase().trim();

      return nama.contains(kata) || kategori.contains(kata);
    }).toList();
  }

  String rupiah(num angka) {
    return 'Rp ${angka.toStringAsFixed(0)}';
  }

  Future<void> formProduk({Map<String, Object?>? produk}) async {
    final berhasil = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return ProdukFormDialog(produk: produk);
      },
    );

    if (!mounted) return;

    if (berhasil == true) {
      refreshProduk();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            produk == null
                ? 'Produk berhasil ditambahkan'
                : 'Produk berhasil diperbarui',
          ),
        ),
      );
    }
  }

  Future<void> hapusProduk(int id) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus Produk?'),
        content: const Text('Produk ini akan dihapus dari daftar.'),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext, false);
            },
            child: const Text('Batal'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogContext, true);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (konfirmasi != true || !mounted) return;

    try {
      await DatabaseHelper.instance.hapusProduk(id);

      if (!mounted) return;

      refreshProduk();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Produk berhasil dihapus'),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Produk tidak dapat dihapus karena sudah digunakan dalam transaksi.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),

      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => formProduk(),
        backgroundColor: const Color(0xFF16A36A),
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Tambah Produk'),
      ),

      body: FutureBuilder<List<Map<String, Object?>>>(
        future: futureProduk,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Terjadi kesalahan: ${snapshot.error}'),
            );
          }

          final produkList = snapshot.data ?? [];
          final hasilPencarian = cariProduk(produkList);

          // Menghitung total stok seluruh produk.
          final totalStok = produkList.fold<int>(
            0,
            (total, produk) =>
                total + ((produk['stok'] as num?)?.toInt() ?? 0),
          );

          return Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(20, 40, 20, 20),
                decoration: const BoxDecoration(
                  color: Color(0xFF123B35),
                  borderRadius: BorderRadius.vertical(
                    bottom: Radius.circular(22),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kelola Produk',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Atur menu dan stok warung kamu.',
                      style: TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 16),

                    // RINGKASAN PRODUK DAN TOTAL STOK
                    Row(
                      children: [
                        Expanded(
                          child: _infoStok(
                            ikon: Icons.inventory_2_outlined,
                            judul: 'Produk Terdaftar',
                            nilai: '${produkList.length}',
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _infoStok(
                            ikon: Icons.warehouse_outlined,
                            judul: 'Total Stok',
                            nilai: '$totalStok',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // KOLOM PENCARIAN PRODUK
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                child: TextField(
                  controller: cariController,
                  onChanged: (value) {
                    setState(() {
                      kataKunci = value;
                    });
                  },
                  decoration: InputDecoration(
                    hintText: 'Cari nama atau kategori produk...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: kataKunci.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              cariController.clear();
                              setState(() {
                                kataKunci = '';
                              });
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),

              Expanded(
                child: produkList.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.inventory_2_outlined,
                              size: 65,
                              color: Colors.grey,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'Belum Ada Produk',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Tekan Tambah Produk untuk memulai.',
                              style: TextStyle(color: Colors.grey),
                            ),
                          ],
                        ),
                      )
                    : hasilPencarian.isEmpty
                        ? const Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 60,
                                  color: Colors.grey,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'Produk Tidak Ditemukan',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  'Coba kata kunci lainnya.',
                                  style: TextStyle(color: Colors.grey),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: hasilPencarian.length,
                            itemBuilder: (context, index) {
                              final p = hasilPencarian[index];

                              return Card(
                                color: Colors.white,
                                margin: const EdgeInsets.only(bottom: 12),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(12),

                                  leading: CircleAvatar(
                                    backgroundColor:
                                        const Color(0xFFE4F5EC),
                                    child: Icon(
                                      Icons.fastfood,
                                      color: Colors.green.shade800,
                                    ),
                                  ),

                                  title: Text(
                                    p['nama'].toString(),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),

                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 6),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text('${p['kategori']}'),
                                        const SizedBox(height: 5),
                                        Builder(
                                          builder: (context) {
                                            final stok =
                                                (p['stok'] as num).toInt();

                                            final String status;
                                            final Color warna;

                                            if (stok == 0) {
                                              status = 'HABIS';
                                              warna = Colors.red;
                                            } else if (stok <= 5) {
                                              status = 'MENIPIS';
                                              warna = Colors.orange.shade800;
                                            } else {
                                              status = 'AMAN';
                                              warna = Colors.green.shade700;
                                            }

                                            return Row(
                                              children: [
                                                Text(
                                                  'Stok: $stok  ',
                                                  style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold,
                                                  ),
                                                ),
                                                Container(
                                                  padding:
                                                      const EdgeInsets
                                                          .symmetric(
                                                    horizontal: 8,
                                                    vertical: 3,
                                                  ),
                                                  decoration: BoxDecoration(
                                                    color: warna.withValues(
                                                      alpha: 0.12,
                                                    ),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      6,
                                                    ),
                                                  ),
                                                  child: Text(
                                                    status,
                                                    style: TextStyle(
                                                      color: warna,
                                                      fontSize: 11,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          rupiah(p['harga'] as num),
                                        ),
                                      ],
                                    ),
                                  ),

                                  isThreeLine: true,

                                  trailing: PopupMenuButton<String>(
                                    onSelected: (value) {
                                      if (value == 'edit') {
                                        formProduk(produk: p);
                                      } else if (value == 'hapus') {
                                        hapusProduk(p['id'] as int);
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

  // WIDGET RINGKASAN PRODUK DAN STOK
  Widget _infoStok({
    required IconData ikon,
    required String judul,
    required String nilai,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          Icon(
            ikon,
            color: const Color(0xFFF5C542),
            size: 23,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  judul,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  nilai,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ========================================
// FORM TAMBAH DAN EDIT PRODUK
// ========================================

class ProdukFormDialog extends StatefulWidget {
  final Map<String, Object?>? produk;

  const ProdukFormDialog({super.key, this.produk});

  @override
  State<ProdukFormDialog> createState() =>
      _ProdukFormDialogState();
}

class _ProdukFormDialogState extends State<ProdukFormDialog> {
  final formKey = GlobalKey<FormState>();

  late TextEditingController namaController;
  late TextEditingController kategoriController;
  late TextEditingController hargaController;
  late TextEditingController stokController;

  bool sedangMenyimpan = false;

  @override
  void initState() {
    super.initState();

    final produk = widget.produk;

    namaController = TextEditingController(
      text: produk?['nama']?.toString() ?? '',
    );

    kategoriController = TextEditingController(
      text: produk?['kategori']?.toString() ?? '',
    );

    hargaController = TextEditingController(
      text: produk?['harga']?.toString() ?? '',
    );

    stokController = TextEditingController(
      text: produk?['stok']?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    namaController.dispose();
    kategoriController.dispose();
    hargaController.dispose();
    stokController.dispose();
    super.dispose();
  }

  Future<void> simpanProduk() async {
    if (sedangMenyimpan) return;

    if (!formKey.currentState!.validate()) return;

    setState(() {
      sedangMenyimpan = true;
    });

    final data = <String, Object?>{
      'nama': namaController.text.trim(),
      'kategori': kategoriController.text.trim(),
      'harga': double.parse(hargaController.text),
      'stok': int.parse(stokController.text),
    };

    try {
      if (widget.produk == null) {
        await DatabaseHelper.instance.tambahProduk(data);
      } else {
        await DatabaseHelper.instance.ubahProduk(
          widget.produk!['id'] as int,
          data,
        );
      }

      if (!mounted) return;

      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMenyimpan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal menyimpan produk: $e'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(
        widget.produk == null ? 'Tambah Produk' : 'Edit Produk',
      ),

      content: SingleChildScrollView(
        child: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: namaController,
                decoration: const InputDecoration(
                  labelText: 'Nama Produk',
                  prefixIcon: Icon(Icons.fastfood),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Nama wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: kategoriController,
                decoration: const InputDecoration(
                  labelText: 'Kategori',
                  prefixIcon: Icon(Icons.category),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) {
                    return 'Kategori wajib diisi';
                  }
                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: hargaController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Harga Jual',
                  prefixText: 'Rp ',
                ),
                validator: (v) {
                  final angka = double.tryParse(v ?? '');

                  if (angka == null || angka <= 0) {
                    return 'Harga harus lebih dari 0';
                  }

                  return null;
                },
              ),

              const SizedBox(height: 12),

              TextFormField(
                controller: stokController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Stok',
                  prefixIcon: Icon(Icons.inventory),
                ),
                validator: (v) {
                  final angka = int.tryParse(v ?? '');

                  if (angka == null || angka < 0) {
                    return 'Stok tidak valid';
                  }

                  return null;
                },
              ),
            ],
          ),
        ),
      ),

      actions: [
        TextButton(
          onPressed: sedangMenyimpan
              ? null
              : () => Navigator.of(context).pop(false),
          child: const Text('Batal'),
        ),

        ElevatedButton(
          onPressed: sedangMenyimpan ? null : simpanProduk,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF16A36A),
            foregroundColor: Colors.white,
          ),
          child: sedangMenyimpan
              ? const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Text('Simpan'),
        ),
      ],
    );
  }
}