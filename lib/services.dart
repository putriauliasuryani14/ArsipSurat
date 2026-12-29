import 'dart:typed_data';
import 'package:excel/excel.dart';
import 'package:file_saver/file_saver.dart';
import 'config.dart';
import 'models/surat.dart';

class SuratService {
  static const _sel = '*, sifat_naskah(kode), pengelola(nama)';

  /// Surat dengan tanggal surat antara [dari] dan [sampai] (inklusif).
  static Future<List<Surat>> daftar({
    required DateTime dari,
    required DateTime sampai,
    String cari = '',
    int? pengelolaId,
  }) async {
    var q = db
        .from('surat_keluar')
        .select(_sel)
        .gte('tanggal_surat', isoTanggal(dari))
        .lte('tanggal_surat', isoTanggal(sampai));
    if (pengelolaId != null) q = q.eq('pengelola_id', pengelolaId);
    final c = cari.replaceAll(RegExp(r'[,()%]'), ' ').trim();
    if (c.isNotEmpty) {
      q = q.or('perihal.ilike.%$c%,ditujukan.ilike.%$c%,kode_klasifikasi.ilike.%$c%');
    }
    final rows = await q
        .order('tanggal_surat', ascending: false)
        .order('created_at', ascending: false)
        .limit(1000);
    return rows.map(Surat.fromMap).toList();
  }

  /// Surat yang terakhir diinput, untuk beranda tanpa login (lewat fungsi database, maksimal 30).
  static Future<List<Surat>> terakhir([int jumlah = 15]) async =>
      _dariRpc(await db.rpc('surat_terakhir', params: {'p_limit': jumlah}) as List);

  /// Pencarian untuk beranda tanpa login (lewat fungsi database surat_cari; maksimal 500 surat,
  /// terbaru dulu). Semua penyaring boleh kosong.
  static Future<List<Surat>> cariPublik({
    DateTime? dari,
    DateTime? sampai,
    String cari = '',
    int? pengelolaId,
  }) async =>
      _dariRpc(await db.rpc('surat_cari', params: {
        'p_dari': dari == null ? null : isoTanggal(dari),
        'p_sampai': sampai == null ? null : isoTanggal(sampai),
        'p_cari': cari.trim().isEmpty ? null : cari.trim(),
        'p_pengelola': pengelolaId,
      }) as List);

  static List<Surat> _dariRpc(List rows) => [
        for (final r in rows)
          () {
            final m = Map<String, dynamic>.from(r as Map);
            m['sifat_naskah'] = {'kode': m['sifat_kode']};
            m['pengelola'] = {'nama': m['pengelola_nama']};
            return Surat.fromMap(m);
          }(),
      ];

  /// Semua surat dalam satu tahun, diambil bertahap (batas server 1000 baris/permintaan).
  static Future<List<Surat>> semuaTahun(int tahun) async {
    final hasil = <Surat>[];
    var dari = 0;
    while (true) {
      final rows = await db
          .from('surat_keluar')
          .select(_sel)
          .eq('tahun', tahun)
          .order('tanggal_surat', ascending: true)
          .order('created_at', ascending: true)
          .order('id', ascending: true)
          .range(dari, dari + 999);
      hasil.addAll(rows.map(Surat.fromMap));
      if (rows.length < 1000) break;
      dari += 1000;
    }
    return hasil;
  }

  static Future<void> simpan(Map<String, dynamic> data, {int? id}) async {
    if (id == null) {
      await db.from('surat_keluar').insert(data);
    } else {
      final r = await db.from('surat_keluar').update(data).eq('id', id).select('id');
      if (r.isEmpty) throw Exception('Perubahan tidak tersimpan (surat tidak ditemukan atau tidak ada izin)');
    }
  }

  static Future<void> hapus(int id) async {
    final r = await db.from('surat_keluar').delete().eq('id', id).select('id');
    if (r.isEmpty) throw Exception('Surat tidak terhapus (tidak ditemukan atau tidak ada izin)');
  }

  /// Nomor yang akan didapat surat berkode [kode] pada [tanggal], misalnya "4".
  /// Nomor dihitung per kode klasifikasi persis (800 dan 800.1 punya urutan sendiri-sendiri)
  /// per tahun (tahun dari [tanggal]).
  static Future<String> nomorBerikutnya(DateTime tanggal, String kode) async {
    final r = await db.rpc('nomor_berikutnya', params: {
      'p_tanggal': isoTanggal(tanggal),
      'p_kode': kode.trim(),
    });
    return r.toString();
  }

  /// Surat yang paling terakhir diinput (berdasarkan waktu input), atau null bila belum ada.
  static Future<Map<String, dynamic>?> terakhirDiinput() async {
    final rows = await db
        .from('surat_keluar')
        .select('nomor_urut, sub_nomor, kode_klasifikasi, tanggal_surat, perihal, created_at')
        .order('created_at', ascending: false)
        .limit(1);
    return rows.isEmpty ? null : rows.first;
  }

  /// Nomor surat terbesar pada [tahun] untuk kode klasifikasi yang sama dengan [kode]
  /// (mis. kode 400.7.1 -> semua surat berawalan 400), atau "-" bila belum ada surat.
  static Future<String> nomorTerakhir(int tahun, String kode) async {
    final rows = await db
        .from('surat_keluar')
        .select('nomor_urut, sub_nomor')
        .eq('tahun', tahun)
        .eq('kode_klasifikasi', kode.trim())
        .order('nomor_urut', ascending: false)
        .order('sub_nomor', ascending: false)
        .limit(1);
    if (rows.isEmpty) return '-';
    final sub = (rows.first['sub_nomor'] ?? 0) as int;
    return sub == 0 ? '${rows.first['nomor_urut']}' : '${rows.first['nomor_urut']}.$sub';
  }
}

class RefService {
  static Future<List<Map<String, dynamic>>> list(String table) async =>
      await db.from(table).select().order('id', ascending: true);

  static Future<void> tambah(String table, Map<String, dynamic> data) async =>
      await db.from(table).insert(data);

  static Future<void> ubah(String table, int id, Map<String, dynamic> data) async {
    final r = await db.from(table).update(data).eq('id', id).select('id');
    if (r.isEmpty) throw Exception('Data tidak berubah (tidak ditemukan atau tidak ada izin)');
  }

  static Future<void> hapus(String table, int id) async {
    final r = await db.from(table).delete().eq('id', id).select('id');
    if (r.isEmpty) throw Exception('Data tidak terhapus (tidak ditemukan atau tidak ada izin)');
  }

  /// Cari id berdasarkan teks yang diketik; kalau belum ada, tambahkan ke daftar.
  /// Hasil: (id, true jika baru ditambahkan).
  static Future<(int, bool)> idUntuk(
    String table,
    String kolom,
    List<Map<String, dynamic>> ada,
    String teks,
  ) async {
    final t = teks.trim();
    for (final m in ada) {
      if ((m[kolom] ?? '').toString().trim().toLowerCase() == t.toLowerCase()) {
        return (m['id'] as int, false);
      }
    }
    final baru = await db.from(table).insert({kolom: t}).select('id').single();
    return (baru['id'] as int, true);
  }

  /// Id dari teks yang dipilih di form (cocok dengan label daftar). Null bila tidak ada di daftar:
  /// nilai baru tidak dibuat otomatis, hanya admin yang boleh menambahkannya.
  static int? idDariDaftar(String table, List<Map<String, dynamic>> ada, String teks) {
    final t = teks.trim().toLowerCase();
    for (final m in ada) {
      if (label(table, m).trim().toLowerCase() == t) return m['id'] as int;
    }
    return null;
  }

  static String label(String table, Map<String, dynamic> m) {
    final nama = (m['nama'] ?? '').toString();
    switch (table) {
      case 'sifat_naskah':
        return nama.isEmpty ? '${m['kode']}' : '${m['kode']} - $nama';
      default:
        return nama;
    }
  }
}

class ExcelService {
  static const _judul = [
    'NO. URUT', 'SIFAT NASKAH', 'KODE KLASIFIKASI', 'NOMOR SURAT', 'TANGGAL',
    'PERIHAL SURAT', 'DITUJUKAN', 'PENGELOLA', 'TANGGAL DITERUSKAN',
  ];
  static const _lebar = [10.0, 14.0, 18.0, 14.0, 14.0, 48.0, 28.0, 16.0, 20.0];
  static const _kolomAkhir = 8;

  static final _tepi = Border(
    borderStyle: BorderStyle.Thin,
    borderColorHex: ExcelColor.fromHexString('#000000'),
  );

  static CellStyle _gaya({
    bool bold = false,
    bool italic = false,
    int? ukuran,
    String teks = '#000000',
    String? latar,
    bool bungkus = true,
    HorizontalAlign rata = HorizontalAlign.Left,
    bool garis = false,
  }) =>
      CellStyle(
        bold: bold,
        italic: italic,
        fontSize: ukuran,
        fontColorHex: ExcelColor.fromHexString(teks),
        backgroundColorHex: latar == null ? ExcelColor.none : ExcelColor.fromHexString(latar),
        horizontalAlign: rata,
        verticalAlign: VerticalAlign.Center,
        textWrapping: bungkus ? TextWrapping.WrapText : null,
        leftBorder: garis ? _tepi : Border(),
        rightBorder: garis ? _tepi : Border(),
        topBorder: garis ? _tepi : Border(),
        bottomBorder: garis ? _tepi : Border(),
      );

  static void _isi(Sheet sh, int kol, int baris, CellValue nilai, CellStyle gaya) {
    sh.updateCell(
      CellIndex.indexByColumnRow(columnIndex: kol, rowIndex: baris),
      nilai,
      cellStyle: gaya,
    );
  }

  /// Satu teks yang melebar dari kolom pertama sampai [akhir].
  static void _gabung(Sheet sh, int baris, String teks, CellStyle gaya, {int akhir = _kolomAkhir}) {
    sh.merge(
      CellIndex.indexByColumnRow(columnIndex: 0, rowIndex: baris),
      CellIndex.indexByColumnRow(columnIndex: akhir, rowIndex: baris),
      customValue: TextCellValue(teks),
    );
    for (var k = 0; k <= akhir; k++) {
      sh.cell(CellIndex.indexByColumnRow(columnIndex: k, rowIndex: baris)).cellStyle = gaya;
    }
  }

  /// Urutan input: yang lebih dulu diinput tampil lebih dulu (id sebagai pembeda bila waktunya sama).
  static int _urutInput(Surat a, Surat b) {
    final x = (a.dibuat ?? DateTime(0)).compareTo(b.dibuat ?? DateTime(0));
    return x != 0 ? x : a.id.compareTo(b.id);
  }

  /// Satu baris data surat.
  static void _tulisBaris(Sheet sh, int r, Surat s) {
    final kiri = _gaya(garis: true);
    final tengah = _gaya(rata: HorizontalAlign.Center, garis: true);
    _isi(sh, 0, r, TextCellValue(s.nomorLabel), tengah);
    _isi(sh, 1, r, TextCellValue(s.sifat), tengah);
    _isi(sh, 2, r, TextCellValue(s.klasifikasi), tengah);
    _isi(sh, 3, r, TextCellValue(s.nomorLabel), tengah);
    _isi(sh, 4, r, TextCellValue(fmtTanggal(s.tanggalSurat)), tengah);
    _isi(sh, 5, r, TextCellValue(s.perihal), kiri);
    _isi(sh, 6, r, TextCellValue(s.ditujukan), kiri);
    _isi(sh, 7, r, TextCellValue(s.pengelola), tengah);
    _isi(sh, 8, r, TextCellValue(fmtTanggal(s.tanggalDiteruskan)), tengah);
  }

  /// Perbandingan kode klasifikasi angka demi angka: 400.7.2 sebelum 400.7.10, 800 sebelum 800.1.
  static int _bandingKode(String a, String c) {
    final x = a.trim().split('.'), y = c.trim().split('.');
    for (var i = 0; i < x.length && i < y.length; i++) {
      final p = int.tryParse(x[i]), q = int.tryParse(y[i]);
      final h = (p != null && q != null) ? p.compareTo(q) : x[i].compareTo(y[i]);
      if (h != 0) return h;
    }
    return x.length.compareTo(y.length);
  }

  /// Menulis satu bagian (satu bulan): label bulan (bila ada), lalu satu tabel yang menyambung.
  /// Urutan: kode klasifikasi lengkap (800, 800.1, 800.1.2, ...), lalu nomor surat. Jadi semua surat
  /// dengan kode yang sama berkumpul berurutan (mis. 800.1 nomor 1, 2, 3), baru disusul kode berikutnya.
  /// Mengembalikan nomor baris berikutnya yang kosong.
  static int _tulisBagian(Sheet sh, int r, _Bagian b) {
    if (b.judul != null) {
      _gabung(sh, r, b.judul!, _gaya(bold: true, ukuran: 12, garis: true));
      r++;
    }
    if (b.data.isEmpty) {
      _gabung(
        sh, r, 'Tidak ada surat pada periode ini',
        _gaya(italic: true, rata: HorizontalAlign.Center, garis: true),
      );
      return r + 1;
    }

    final daftar = [...b.data]
      ..sort((a, c) {
        final g = _bandingKode(a.klasifikasi, c.klasifikasi);
        if (g != 0) return g;
        final n = a.nomorUrut.compareTo(c.nomorUrut);
        if (n != 0) return n;
        final sn = a.subNomor.compareTo(c.subNomor);
        if (sn != 0) return sn;
        final t = a.tanggalSurat.compareTo(c.tanggalSurat);
        return t != 0 ? t : _urutInput(a, c);
      });
    for (final s in daftar) {
      _tulisBaris(sh, r, s);
      r++;
    }
    return r;
  }

  /// Menulis satu sheet: judul, periode, satu baris kosong, judul kolom, lalu bagian-bagiannya.
  static void _tulis(Sheet sh, String periode, List<_Bagian> bagian) {
    for (var i = 0; i < _lebar.length; i++) {
      sh.setColumnWidth(i, _lebar[i]);
    }
    // Tanpa gabung sel dan tanpa warna latar, supaya garis kisi Excel tetap tampak.
    _isi(sh, 0, 0, TextCellValue('ARSIP SURAT KELUAR'), _gaya(bold: true, bungkus: false));
    _isi(sh, 0, 1, TextCellValue('Periode: $periode'), _gaya(bungkus: false));

    const barisJudul = 3;
    final kepala = _gaya(bold: true, rata: HorizontalAlign.Center, garis: true);
    for (var i = 0; i < _judul.length; i++) {
      _isi(sh, i, barisJudul, TextCellValue(_judul[i]), kepala);
    }
    sh.setRowHeight(barisJudul, 32);

    var r = barisJudul + 1;
    for (var i = 0; i < bagian.length; i++) {
      r = _tulisBagian(sh, r, bagian[i]);
      if (i < bagian.length - 1) r++; // baris kosong antar bulan
    }
  }

  /// Contoh: 01/10/2026 - 31/10/2026
  static String _rentang(int tahun, int a, int b) {
    String f(DateTime d) =>
        '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
    return '${f(DateTime(tahun, a, 1))} - ${f(DateTime(tahun, b + 1, 0))}';
  }

  static String _periode(int tahun, int a, int b) {
    if (a == 1 && b == 12) return 'Tahun $tahun';
    if (a == b) return '${namaBulan[a - 1]} $tahun';
    return '${namaBulan[a - 1]} - ${namaBulan[b - 1]} $tahun';
  }

  /// Satu sheet per bulan pada rentang [bulanAwal]..[bulanAkhir] di [tahun].
  /// Bila rentang lebih dari satu bulan dan [rekap] true, ditambah sheet "Rekap" berisi semua surat.
  /// Mengembalikan ringkasan isi file.
  static Future<String> unduh({
    required int tahun,
    required int bulanAwal,
    required int bulanAkhir,
    bool rekap = true,
  }) async {
    final semua = await SuratService.semuaTahun(tahun);
    final terpilih = semua
        .where((s) => s.tanggalSurat.month >= bulanAwal && s.tanggalSurat.month <= bulanAkhir)
        .toList();
    terpilih.sort((a, b) {
      final c = a.tanggalSurat.compareTo(b.tanggalSurat);
      return c != 0 ? c : _urutInput(a, b);
    });
    final label = _periode(tahun, bulanAwal, bulanAkhir);

    final ex = Excel.createExcel();
    if (rekap && bulanAkhir > bulanAwal) {
      // Sheet Rekap: tiap bulan diberi label, isinya diurutkan menurut kode klasifikasi lalu nomor surat.
      final bagian = <_Bagian>[
        for (var b = bulanAwal; b <= bulanAkhir; b++)
          _Bagian(
            '${namaBulan[b - 1].toUpperCase()} $tahun',
            terpilih.where((s) => s.tanggalSurat.month == b).toList(),
          ),
      ];
      _tulis(ex['Rekap'], _rentang(tahun, bulanAwal, bulanAkhir), bagian);
    }
    final perBulan = <String, int>{};
    for (var b = bulanAwal; b <= bulanAkhir; b++) {
      final d = terpilih.where((s) => s.tanggalSurat.month == b).toList();
      _tulis(ex[namaBulan[b - 1]], _rentang(tahun, b, b), [_Bagian(null, d)]);
      if (d.isNotEmpty) perBulan[namaBulan[b - 1]] = d.length;
    }
    ex.delete('Sheet1');

    final bytes = ex.encode();
    if (bytes == null) throw Exception('Gagal membuat file Excel');
    await FileSaver.instance.saveFile(
      name: 'Surat Keluar $label',
      bytes: Uint8List.fromList(bytes),
      ext: 'xlsx',
      mimeType: MimeType.microsoftExcel,
    );

    if (terpilih.isEmpty) return 'File diunduh, tetapi tidak ada surat pada periode ini.';
    final rincian = perBulan.entries.map((e) => '${e.key} ${e.value}').join(', ');
    return 'File diunduh: ${terpilih.length} surat ($rincian).';
  }
}

/// Satu bagian isi sheet Excel: label (opsional, misalnya nama bulan) dan surat-suratnya.
class _Bagian {
  final String? judul;
  final List<Surat> data;
  const _Bagian(this.judul, this.data);
}