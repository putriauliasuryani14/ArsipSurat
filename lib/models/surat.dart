class Surat {
  final int id, tahun, nomorUrut, subNomor;
  final String sifat, klasifikasi, pengelola, perihal, ditujukan;
  final DateTime tanggalSurat;
  final DateTime? tanggalDiteruskan;

  /// Waktu surat diinput; dipakai untuk mengurutkan surat pada tanggal yang sama.
  final DateTime? dibuat;

  /// Nama pegawai yang menginput surat (kosong pada surat lama / input admin).
  final String pengisi;

  Surat({
    required this.id, required this.tahun, required this.nomorUrut, required this.subNomor,
    required this.sifat, required this.klasifikasi, required this.pengelola,
    required this.perihal, required this.ditujukan,
    required this.tanggalSurat, this.tanggalDiteruskan, this.dibuat, this.pengisi = '',
  });

  /// Nomor urut di dalam angka depan kodenya pada tahun itu. Contoh: "3" = surat ke-3 yang
  /// kodenya berawalan 400 (400, 400.1, 400.7.1, ... berbagi satu urutan).
  /// Nomor tambahan seperti "18.1" hanya muncul pada surat lama.
  String get nomorLabel => subNomor == 0 ? '$nomorUrut' : '$nomorUrut.$subNomor';

  /// Nomor surat selalu sama dengan nomor urut.
  String get nomorSurat => nomorLabel;

  factory Surat.fromMap(Map<String, dynamic> m) => Surat(
        id: m['id'] as int,
        tahun: m['tahun'] as int,
        nomorUrut: m['nomor_urut'] as int,
        subNomor: (m['sub_nomor'] ?? 0) as int,
        sifat: (m['sifat_naskah']?['kode'] ?? '') as String,
        klasifikasi: (m['kode_klasifikasi'] ?? '') as String,
        pengelola: (m['pengelola']?['nama'] ?? '') as String,
        perihal: m['perihal'] as String,
        ditujukan: m['ditujukan'] as String,
        tanggalSurat: DateTime.parse(m['tanggal_surat'] as String),
        tanggalDiteruskan: m['tanggal_diteruskan'] == null
            ? null
            : DateTime.parse(m['tanggal_diteruskan'] as String),
        dibuat: m['created_at'] == null ? null : DateTime.tryParse(m['created_at'] as String),
        pengisi: (m['pengisi_nama'] ?? '') as String,
      );
}