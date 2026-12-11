import 'package:flutter/material.dart';

import '../services/database_helper.dart';

class AkunScreen extends StatefulWidget {
  const AkunScreen({super.key});

  @override
  State<AkunScreen> createState() => _AkunScreenState();
}

class _AkunScreenState extends State<AkunScreen> {
  List<Map<String, Object?>> daftarUser = [];
  bool loading = true;

  final Color hijau = const Color(0xFF2E7D32);

  @override
  void initState() {
    super.initState();
    muatUser();
  }

  Future<void> muatUser() async {
    setState(() => loading = true);

    try {
      final data = await DatabaseHelper.instance.getSemuaUser();

      if (!mounted) return;

      setState(() {
        daftarUser = data.where((user) => user['role'] == 'kasir').toList();
        loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => loading = false);
      tampilPesan('Gagal memuat akun: $e');
    }
  }

  void tampilPesan(String pesan) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(pesan)));
  }

  Future<void> tambahAkun() async {
    final namaController = TextEditingController();
    final usernameController = TextEditingController();
    final passwordController = TextEditingController();

    final formKey = GlobalKey<FormState>();

    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Tambah Akun Kasir'),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: namaController,
                    decoration: const InputDecoration(
                      labelText: 'Nama Kasir',
                      prefixIcon: Icon(Icons.person),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Nama wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: usernameController,
                    decoration: const InputDecoration(
                      labelText: 'Username',
                      prefixIcon: Icon(Icons.account_circle),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Username wajib diisi';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      prefixIcon: Icon(Icons.lock),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.length < 8) {
                        return 'Password minimal 8 karakter';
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
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (hasil == true) {
      try {
        await DatabaseHelper.instance.tambahUser(
          nama: namaController.text.trim(),
          username: usernameController.text.trim(),
          password: passwordController.text,
          role: 'kasir',
        );

        if (!mounted) return;

        tampilPesan('Akun kasir berhasil ditambahkan');
        await muatUser();
      } catch (e) {
        if (!mounted) return;
        tampilPesan(
          'Gagal menambahkan akun. Username mungkin sudah digunakan.',
        );
      }
    }

    namaController.dispose();
    usernameController.dispose();
    passwordController.dispose();
  }

  Future<void> ubahPassword(Map<String, Object?> user) async {
    final passwordController = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final hasil = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('Ubah Password ${user['nama']}'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: passwordController,
              obscureText: true,
              decoration: const InputDecoration(
                labelText: 'Password Baru',
                prefixIcon: Icon(Icons.lock),
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                if (value == null || value.length < 8) {
                  return 'Password minimal 8 karakter';
                }
                return null;
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(dialogContext, true);
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );

    if (hasil == true) {
      try {
        await DatabaseHelper.instance.ubahPassword(
          user['id'] as int,
          passwordController.text,
        );

        if (!mounted) return;

        tampilPesan('Password berhasil diubah');
      } catch (e) {
        if (!mounted) return;
        tampilPesan('Gagal mengubah password: $e');
      }
    }

    passwordController.dispose();
  }

  Future<void> ubahStatus(Map<String, Object?> user) async {
    final aktif = (user['aktif'] as int) == 1;
    final statusBaru = aktif ? 0 : 1;

    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(aktif ? 'Nonaktifkan Akun?' : 'Aktifkan Akun?'),
          content: Text(
            aktif
                ? 'Kasir ${user['nama']} tidak akan bisa login.'
                : 'Kasir ${user['nama']} akan bisa login kembali.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Ya'),
            ),
          ],
        );
      },
    );

    if (konfirmasi == true) {
      try {
        await DatabaseHelper.instance.ubahStatusUser(
          user['id'] as int,
          statusBaru,
        );

        if (!mounted) return;

        tampilPesan(
          statusBaru == 1
              ? 'Akun berhasil diaktifkan'
              : 'Akun berhasil dinonaktifkan',
        );

        await muatUser();
      } catch (e) {
        if (!mounted) return;
        tampilPesan('Gagal mengubah status: $e');
      }
    }
  }

  Future<void> hapusAkun(Map<String, Object?> user) async {
    final konfirmasi = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Hapus Akun Kasir?'),
          content: Text(
            'Yakin ingin menghapus akun ${user['nama']}? '
            'Akun tersebut tidak bisa digunakan untuk login lagi.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (konfirmasi == true) {
      try {
        await DatabaseHelper.instance.hapusUser(user['id'] as int);

        if (!mounted) return;

        tampilPesan('Akun kasir berhasil dihapus');
        await muatUser();
      } catch (e) {
        if (!mounted) return;
        tampilPesan('Gagal menghapus akun: $e');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7F5),
      appBar: AppBar(
        title: const Text(
          'Manajemen Akun',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: hijau,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: muatUser,
            icon: const Icon(Icons.refresh),
            tooltip: 'Muat ulang',
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: muatUser,
              child: daftarUser.isEmpty
                  ? ListView(
                      children: const [
                        SizedBox(height: 120),
                        Icon(
                          Icons.people_outline,
                          size: 75,
                          color: Colors.grey,
                        ),
                        SizedBox(height: 15),
                        Center(
                          child: Text(
                            'Belum ada akun kasir',
                            style: TextStyle(fontSize: 16, color: Colors.grey),
                          ),
                        ),
                      ],
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: daftarUser.length,
                      itemBuilder: (context, index) {
                        final user = daftarUser[index];
                        final aktif = (user['aktif'] as int) == 1;

                        return Card(
                          margin: const EdgeInsets.only(bottom: 14),
                          elevation: 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 27,
                                      backgroundColor: hijau.withValues(
                                        alpha: 0.12,
                                      ),
                                      child: Icon(
                                        Icons.person,
                                        color: hijau,
                                        size: 30,
                                      ),
                                    ),
                                    const SizedBox(width: 13),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            user['nama'].toString(),
                                            style: const TextStyle(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '@${user['username']}',
                                            style: const TextStyle(
                                              color: Colors.grey,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: aktif
                                                  ? Colors.green.shade50
                                                  : Colors.red.shade50,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              aktif ? 'Aktif' : 'Nonaktif',
                                              style: TextStyle(
                                                color: aktif
                                                    ? Colors.green
                                                    : Colors.red,
                                                fontWeight: FontWeight.bold,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                const Divider(height: 25),
                                Wrap(
                                  alignment: WrapAlignment.spaceEvenly,
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    OutlinedButton.icon(
                                      onPressed: () => ubahPassword(user),
                                      icon: const Icon(
                                        Icons.lock_reset,
                                        size: 18,
                                      ),
                                      label: const Text('Password'),
                                    ),
                                    OutlinedButton.icon(
                                      onPressed: () => ubahStatus(user),
                                      icon: Icon(
                                        aktif
                                            ? Icons.block
                                            : Icons.check_circle,
                                        size: 18,
                                      ),
                                      label: Text(
                                        aktif ? 'Nonaktifkan' : 'Aktifkan',
                                      ),
                                    ),
                                    OutlinedButton.icon(
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.red,
                                      ),
                                      onPressed: () => hapusAkun(user),
                                      icon: const Icon(
                                        Icons.delete_outline,
                                        size: 18,
                                      ),
                                      label: const Text('Hapus'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: tambahAkun,
        backgroundColor: hijau,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Tambah Kasir'),
      ),
    );
  }
}
