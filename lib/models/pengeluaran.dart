class Pengeluaran {
  final int? id;
  final String nama;
  final double nominal;
  final String kategori;
  final String tanggal;
  final String keterangan;

  Pengeluaran({
    this.id,
    required this.nama,
    required this.nominal,
    required this.kategori,
    required this.tanggal,
    required this.keterangan,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'nama': nama,
      'nominal': nominal,
      'kategori': kategori,
      'tanggal': tanggal,
      'keterangan': keterangan,
    };
  }

  factory Pengeluaran.fromMap(Map<String, dynamic> map) {
    return Pengeluaran(
      id: map['id'] as int?,
      nama: map['nama'] as String,
      nominal: (map['nominal'] as num).toDouble(),
      kategori: map['kategori'] as String,
      tanggal: map['tanggal'] as String,
      keterangan: map['keterangan'] as String,
    );
  }
}
