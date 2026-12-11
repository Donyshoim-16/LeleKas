import 'package:flutter/material.dart';
import '../services/database_helper.dart';

class KasirScreen extends StatefulWidget {
  final Map<String, Object?> user;

  const KasirScreen({
    super.key,
    required this.user,
  });

  @override
  State<KasirScreen> createState() => _KasirScreenState();
}

class _KasirScreenState extends State<KasirScreen> {
  List<Map<String, Object?>> produk = [];
  List<Map<String, dynamic>> keranjang = [];

  final TextEditingController bayarController =
      TextEditingController();

  bool loading = true;
  bool sedangMenyimpan = false;

  // TOTAL BELANJA
  int get total {
    return keranjang.fold(
      0,
      (sum, item) =>
          sum + (item['harga'] as int) * (item['jumlah'] as int),
    );
  }

  // PEMBAYARAN
  int get bayar {
    return int.tryParse(bayarController.text) ?? 0;
  }

  // KEMBALIAN
  int get kembalian => bayar - total;

  @override
  void initState() {
    super.initState();
    muatProduk();
  }

  @override
  void dispose() {
    bayarController.dispose();
    super.dispose();
  }

  // MEMUAT PRODUK
  Future<void> muatProduk() async {
    try {
      final data =
          await DatabaseHelper.instance.getSemuaProduk();

      if (!mounted) return;

      setState(() {
        produk = data;
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        loading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memuat produk: $e'),
        ),
      );
    }
  }

  // FORMAT RUPIAH
  String rupiah(int angka) {
    final teks = angka.toString();

    final hasil = teks.replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]}.',
    );

    return 'Rp $hasil';
  }

  // TAMBAH PRODUK KE KERANJANG
  void tambahKeranjang(Map<String, Object?> item) {
    final id = item['id'];
    final stok = (item['stok'] as num?)?.toInt() ?? 0;
    final harga = (item['harga'] as num?)?.toInt() ?? 0;

    final index =
        keranjang.indexWhere((e) => e['id'] == id);

    if (stok <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok produk habis'),
        ),
      );
      return;
    }

    if (harga <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Harga produk tidak valid'),
        ),
      );
      return;
    }

    if (index != -1) {
      if (keranjang[index]['jumlah'] >= stok) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Jumlah melebihi stok'),
          ),
        );
        return;
      }

      setState(() {
        keranjang[index]['jumlah']++;
      });
    } else {
      setState(() {
        keranjang.add({
          'id': id,
          'nama': item['nama'],
          'harga': harga,
          'stok': stok,
          'jumlah': 1,
        });
      });
    }
  }

  // UBAH JUMLAH PRODUK
  void ubahJumlah(int index, int perubahan) {
    if (index < 0 || index >= keranjang.length) {
      return;
    }

    final jumlahBaru =
        keranjang[index]['jumlah'] + perubahan;

    if (jumlahBaru <= 0) {
      setState(() {
        keranjang.removeAt(index);
      });
      return;
    }

    if (jumlahBaru > keranjang[index]['stok']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stok tidak mencukupi'),
        ),
      );
      return;
    }

    setState(() {
      keranjang[index]['jumlah'] = jumlahBaru;
    });
  }

  // HAPUS PRODUK DARI KERANJANG
  void hapusDariKeranjang(int index) {
    if (index < 0 || index >= keranjang.length) {
      return;
    }

    setState(() {
      keranjang.removeAt(index);
    });
  }

  // SIMPAN TRANSAKSI TANPA RIWAYAT STOK
  Future<void> simpanTransaksi() async {
    if (sedangMenyimpan) return;

    if (keranjang.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Keranjang masih kosong'),
        ),
      );
      return;
    }

    final totalTransaksi = total;
    final pembayaran = bayar;
    final uangKembalian =
        pembayaran - totalTransaksi;

    if (totalTransaksi <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Total transaksi tidak valid'),
        ),
      );
      return;
    }

    if (pembayaran <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan uang pembayaran'),
        ),
      );
      return;
    }

    if (pembayaran < totalTransaksi) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Uang pembayaran kurang'),
        ),
      );
      return;
    }

    final itemTransaksi = keranjang
        .map((item) => Map<String, dynamic>.from(item))
        .toList();

    setState(() {
      sedangMenyimpan = true;
    });

    try {
      final db =
          await DatabaseHelper.instance.database;

      await db.transaction((txn) async {
        // SIMPAN TRANSAKSI UTAMA
        final transaksiId =
            await txn.insert('transaksi', {
          'tanggal': DateTime.now().toIso8601String(),
          'total': totalTransaksi,
          'bayar': pembayaran,
          'kembalian': uangKembalian,
          'kasir_id': widget.user['id'],
          'nama_kasir':
              widget.user['nama']?.toString() ??
                  'Administrator',
        });

        // SIMPAN DETAIL DAN KURANGI STOK
        for (final item in itemTransaksi) {
          final jumlah = item['jumlah'] as int;
          final harga = item['harga'] as int;
          final produkId = item['id'];

          // AMBIL STOK TERKINI
          final dataProduk = await txn.query(
            'produk',
            columns: ['stok', 'nama'],
            where: 'id = ?',
            whereArgs: [produkId],
            limit: 1,
          );

          if (dataProduk.isEmpty) {
            throw Exception(
              'Produk ${item['nama']} tidak ditemukan',
            );
          }

          final stokSebelum =
              (dataProduk.first['stok'] as num).toInt();

          final namaProduk =
              dataProduk.first['nama']?.toString() ??
                  item['nama'].toString();

          // CEK STOK
          if (stokSebelum < jumlah) {
            throw Exception(
              'Stok $namaProduk tidak mencukupi. '
              'Stok tersedia: $stokSebelum',
            );
          }

          // SIMPAN DETAIL TRANSAKSI
          await txn.insert('detail_transaksi', {
            'transaksi_id': transaksiId,
            'produk_id': produkId,
            'nama_produk': namaProduk,
            'harga': harga,
            'jumlah': jumlah,
            'subtotal': harga * jumlah,
          });

          // KURANGI STOK PRODUK
          final hasil = await txn.rawUpdate(
            '''
            UPDATE produk
            SET stok = stok - ?
            WHERE id = ? AND stok >= ?
            ''',
            [jumlah, produkId, jumlah],
          );

          if (hasil != 1) {
            throw Exception(
              'Gagal mengurangi stok $namaProduk',
            );
          }
        }
      });

      if (!mounted) return;

      setState(() {
        keranjang.clear();
        bayarController.clear();
        sedangMenyimpan = false;
      });

      await muatProduk();

      if (!mounted) return;

      // DIALOG TRANSAKSI BERHASIL
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dialogContext) {
          return AlertDialog(
            title: const Text(
              'Transaksi Berhasil',
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
            content: Text(
              'Kasir: ${widget.user['nama']}\n'
              'Total: ${rupiah(totalTransaksi)}\n'
              'Pembayaran: ${rupiah(pembayaran)}\n'
              'Kembalian: ${rupiah(uangKembalian)}',
              style: const TextStyle(
                fontSize: 16,
                height: 1.8,
              ),
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
                child: const Text(
                  'Selesai',
                  style: TextStyle(
                    color: Color(0xFF16A36A),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      setState(() {
        sedangMenyimpan = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal menyimpan transaksi: $e',
          ),
        ),
      );
    }
  }

  // TAMPILAN UTAMA KASIR
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F8),

      appBar: AppBar(
        title: const Text(
          'Kasir LeleKas',
          style: TextStyle(
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: const Color(0xFF123B35),
        foregroundColor: Colors.white,
      ),

      body: loading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : RefreshIndicator(
              onRefresh: muatProduk,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // INFORMASI KASIR
                  Card(
                    color: const Color(0xFFE0F4E9),
                    child: ListTile(
                      leading: const CircleAvatar(
                        backgroundColor: Color(0xFF16A36A),
                        child: Icon(
                          Icons.person,
                          color: Colors.white,
                        ),
                      ),
                      title: Text(
                        widget.user['nama']?.toString() ??
                            'Administrator',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      subtitle: Text(
                        'Kasir aktif • '
                        '${widget.user['role'] ?? 'admin'}',
                      ),
                    ),
                  ),

                  const SizedBox(height: 15),

                  const Text(
                    'Pilih Produk',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  if (produk.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Text(
                          'Belum ada produk. '
                          'Tambahkan produk terlebih dahulu.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),

                  ...produk.map((item) {
                    final stok =
                        (item['stok'] as num?)?.toInt() ?? 0;

                    final harga =
                        (item['harga'] as num?)?.toInt() ?? 0;

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(
                        bottom: 10,
                      ),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFE0F4E9),
                          child: Icon(
                            Icons.restaurant,
                            color: Color(0xFF16A36A),
                          ),
                        ),
                        title: Text(
                          item['nama']?.toString() ?? '',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${rupiah(harga)} • Stok: $stok',
                        ),
                        trailing: IconButton(
                          onPressed:
                              stok > 0 && !sedangMenyimpan
                                  ? () => tambahKeranjang(item)
                                  : null,
                          icon: const Icon(
                            Icons.add_circle,
                            color: Color(0xFF16A36A),
                            size: 30,
                          ),
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 20),

                  const Text(
                    'Keranjang Belanja',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 10),

                  if (keranjang.isEmpty)
                    const Card(
                      child: Padding(
                        padding: EdgeInsets.all(20),
                        child: Center(
                          child: Text(
                            'Belum ada produk dipilih',
                          ),
                        ),
                      ),
                    ),

                  ...keranjang.asMap().entries.map((entry) {
                    final index = entry.key;
                    final item = entry.value;

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.only(
                        bottom: 10,
                      ),
                      child: ListTile(
                        title: Text(
                          item['nama'].toString(),
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          '${rupiah(item['harga'])} x '
                          '${item['jumlah']} = '
                          '${rupiah(item['harga'] * item['jumlah'])}',
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: sedangMenyimpan
                                  ? null
                                  : () => ubahJumlah(
                                        index,
                                        -1,
                                      ),
                              icon: const Icon(
                                Icons.remove_circle,
                                color: Colors.red,
                              ),
                            ),
                            Text(
                              '${item['jumlah']}',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            IconButton(
                              onPressed: sedangMenyimpan
                                  ? null
                                  : () => ubahJumlah(
                                        index,
                                        1,
                                      ),
                              icon: const Icon(
                                Icons.add_circle,
                                color: Color(0xFF16A36A),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 15),

                  // PEMBAYARAN
                  Card(
                    color: Colors.white,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Pembayaran',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 15),

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Total Belanja'),
                              Text(
                                rupiah(total),
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 18,
                                  color: Color(0xFF16A36A),
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 15),

                          TextField(
                            controller: bayarController,
                            enabled: !sedangMenyimpan,
                            keyboardType:
                                TextInputType.number,
                            onChanged: (_) {
                              setState(() {});
                            },
                            decoration:
                                const InputDecoration(
                              labelText: 'Uang Pembayaran',
                              prefixText: 'Rp ',
                              border: OutlineInputBorder(),
                              prefixIcon:
                                  Icon(Icons.payments),
                            ),
                          ),

                          const SizedBox(height: 15),

                          Row(
                            mainAxisAlignment:
                                MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Kembalian'),
                              Text(
                                rupiah(
                                  kembalian > 0
                                      ? kembalian
                                      : 0,
                                ),
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          const SizedBox(height: 20),

                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed:
                                  keranjang.isNotEmpty &&
                                          !sedangMenyimpan
                                      ? simpanTransaksi
                                      : null,
                              icon: sedangMenyimpan
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child:
                                          CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.check_circle,
                                    ),
                              label: Text(
                                sedangMenyimpan
                                    ? 'Menyimpan...'
                                    : 'Simpan Transaksi',
                              ),
                              style:
                                  ElevatedButton.styleFrom(
                                backgroundColor:
                                    const Color(0xFF16A36A),
                                foregroundColor:
                                    Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(
                                  vertical: 15,
                                ),
                                shape:
                                    RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(12),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 30),
                ],
              ),
            ),
    );
  }
}