class Pengeluaran {
  final int? id;
  final String nama;
  final int nominal;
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

  // Mengubah object menjadi Map untuk SQLite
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

  // Mengubah Map dari SQLite menjadi object
  factory Pengeluaran.fromMap(Map<String, dynamic> map) {
    return Pengeluaran(
      id: map['id'],
      nama: map['nama'],
      nominal: map['nominal'],
      kategori: map['kategori'],
      tanggal: map['tanggal'],
      keterangan: map['keterangan'],
    );
  }
}
