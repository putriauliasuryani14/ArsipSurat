import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../config.dart';
import '../models/surat.dart';
import '../services.dart';
import '../ui.dart';
import 'export_dialog.dart';
import 'form_dialog.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int _tahun = DateTime.now().year;
  int? _bulan, _hari, _pengelolaId;
  final _cari = TextEditingController();
  List<Surat> _data = [];
  List<Map<String, dynamic>> _pengelola = [];
  Map<String, dynamic>? _terakhirInput;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _cari.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    try {
      final p = await RefService.list('pengelola');
      if (mounted) setState(() => _pengelola = p);
    } catch (_) {
      // filter pengelola gagal dimuat; daftar surat tetap dicoba
    }
    _muat();
  }

  Future<void> _muat() async {
    setState(() { _loading = true; _error = null; });
    try {
      final dari = DateTime(_tahun, _bulan ?? 1, _hari ?? 1);
      final sampai = _hari != null
          ? dari
          : _bulan != null
              ? DateTime(_tahun, _bulan! + 1, 0)
              : DateTime(_tahun, 12, 31);
      final d = await SuratService.daftar(
        dari: dari, sampai: sampai, cari: _cari.text, pengelolaId: _pengelolaId,
      );
      final ti = await SuratService.terakhirDiinput();
      if (mounted) {
        setState(() {
          _data = d;
          _terakhirInput = ti;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = 'Gagal memuat data: $e');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  bool get _filterAktif =>
      _tahun != DateTime.now().year ||
      _bulan != null ||
      _hari != null ||
      _pengelolaId != null ||
      _cari.text.trim().isNotEmpty;

  void _reset() {
    _tahun = DateTime.now().year;
    _bulan = null;
    _hari = null;
    _pengelolaId = null;
    _cari.clear();
    _muat();
  }

  String get _periodeTeks {
    if (_bulan == null) return 'Tahun $_tahun';
    if (_hari == null) return '${namaBulan[_bulan! - 1]} $_tahun';
    return '$_hari ${namaBulan[_bulan! - 1]} $_tahun';
  }

  Future<void> _buka([Surat? s]) async {
    final hasil = await bukaFormSurat(context, surat: s);
    if (hasil == null) return;
    await _init();
    if (hasil.isNotEmpty && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Surat tersimpan. Ditambahkan ke Data Referensi: ${hasil.join(', ')}'),
      ));
    }
  }

  Future<void> _hapus(Surat s) async {
    var terakhir = false;
    try {
      terakhir = (await SuratService.nomorTerakhir(s.tahun, s.klasifikasi)) == s.nomorLabel;
    } catch (_) {}
    if (!mounted) return;
    final ya = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: Colors.white,
        title: const Text('Hapus surat?'),
        content: Text('Surat nomor ${s.nomorLabel} tahun ${s.tahun}\n"${s.perihal}"\n\n'
            'Surat dihapus permanen. ${terakhir ? 'Nomor ${s.nomorLabel} akan dipakai lagi oleh surat berikutnya. '
                'Pastikan surat ini belum pernah dikirim.' : 'Nomor ${s.nomorLabel} tidak dipakai ulang, jadi urutan nomor akan bolong.'}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: kMerah),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
    if (ya != true) return;
    try {
      await SuratService.hapus(s.id);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Surat nomor ${s.nomorLabel} dihapus')));
      }
      _muat();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pinggir = MediaQuery.of(context).size.width < 600 ? 16.0 : 32.0;
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pinggir, 24, pinggir, 32),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        _judul(),
        const SizedBox(height: 20),
        _ringkasan(),
        const SizedBox(height: 16),
        _daftarSurat(),
      ]),
    );
  }

  // ------------------------------------------------------------------ judul

  Widget _judul() => SizedBox(
        width: double.infinity,
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Text('Daftar Surat Keluar',
                  style: TextStyle(
                      fontSize: 26, fontWeight: FontWeight.w800, color: kTeks, letterSpacing: -0.4)),
              const SizedBox(height: 6),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.calendar_today_outlined, size: 14, color: kAbu),
                const SizedBox(width: 6),
                Text('Periode: $_periodeTeks',
                    style: const TextStyle(fontSize: 13, color: kAbu)),
              ]),
            ]),
            Wrap(spacing: 10, runSpacing: 10, children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(0, 44),
                  foregroundColor: kSlate,
                  side: const BorderSide(color: kGarisIsian),
                  backgroundColor: Colors.white,
                ),
                onPressed: () => showDialog(
                  context: context,
                  builder: (_) => ExportDialog(
                    tahunAwal: _tahun,
                    daftarTahun: [for (var t = DateTime.now().year + 1; t >= 2024; t--) t],
                  ),
                ),
                icon: const Icon(Icons.download_outlined, size: 18),
                label: const Text('Unduh Excel'),
              ),
              FilledButton.icon(
                style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => _buka(),
                icon: const Icon(Icons.add, size: 18),
                label: const Text('Tambah Surat'),
              ),
            ]),
          ],
        ),
      );

  // --------------------------------------------------------------- ringkasan

  /// Kartu ringkasan kecil: ikon di kiri, teks di kanan. Ketiga kartu bergaya sama.
  Widget _kartu({
    required IconData ikon,
    required String label,
    required String nilai,
    required String ket,
    String? ket2,
    String? tip,
    double? progres,
  }) {
    final panel = Panel(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      child: Row(children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(color: kNetral, borderRadius: BorderRadius.circular(12)),
          child: Icon(ikon, size: 22, color: kBiru),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: kAbu)),
              const SizedBox(height: 2),
              Text(nilai,
                  style: const TextStyle(
                      fontSize: 26, height: 1.15, fontWeight: FontWeight.w800, color: kTeks)),
              if (progres != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, bottom: 4),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(3),
                    child: LinearProgressIndicator(
                      value: progres,
                      minHeight: 4,
                      backgroundColor: kNetral,
                      color: kBiru,
                    ),
                  ),
                ),
              const SizedBox(height: 2),
              Text(ket,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 12, color: kAbu)),
              if (ket2 != null)
                Text(ket2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: kSlate)),
            ],
          ),
        ),
      ]),
    );
    return tip == null ? panel : Tooltip(message: tip, child: panel);
  }

  Widget _ringkasan() {
    final t = _terakhirInput;
    var nomor = '-';
    String? perihal, waktu, kode;
    if (t != null) {
      final sub = (t['sub_nomor'] ?? 0) as int;
      nomor = sub == 0 ? '${t['nomor_urut']}' : '${t['nomor_urut']}.$sub';
      perihal = '${t['perihal']}';
      kode = '${t['kode_klasifikasi']}';
      final masuk = DateTime.parse(t['created_at'] as String).toLocal();
      waktu = 'Diinput ${DateFormat('dd-MM-yyyy').format(masuk)}, '
          'pukul ${DateFormat('HH:mm').format(masuk)}';
    }
    final belum = _data.where((s) => s.tanggalDiteruskan == null).length;
    final sudah = _data.length - belum;

    final baru = _kartu(
      ikon: Icons.tag,
      label: 'Surat terakhir yang diinput',
      nilai: t == null ? '-' : nomor,
      ket: t == null ? 'Belum ada surat yang diinput' : 'Perihal: $perihal',
      ket2: t == null ? null : 'Kode klasifikasi: $kode',
      tip: waktu,
    );
    final periode = _kartu(
      ikon: Icons.mail_outline,
      label: 'Surat pada periode ini',
      nilai: _loading ? '-' : '${_data.length}',
      ket: _periodeTeks,
    );
    final diteruskan = _kartu(
      ikon: Icons.send_outlined,
      label: 'Sudah diteruskan',
      nilai: _loading ? '-' : '$sudah',
      ket: belum == 0 ? 'Semua surat sudah diteruskan' : '$belum surat belum diteruskan',
      progres: (_loading || _data.isEmpty) ? 0 : sudah / _data.length,
    );

    return LayoutBuilder(builder: (context, box) {
      final lebar = box.maxWidth;
      // Lebar: tiga kartu sebaris. Sedang: kartu nomor di atas, dua kartu di bawahnya.
      // Sempit (HP): ditumpuk satu kolom.
      if (lebar >= 900) {
        return IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(flex: 4, child: baru),
            const SizedBox(width: 14),
            Expanded(flex: 3, child: periode),
            const SizedBox(width: 14),
            Expanded(flex: 3, child: diteruskan),
          ]),
        );
      }
      if (lebar >= 560) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          baru,
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Expanded(child: periode),
              const SizedBox(width: 12),
              Expanded(child: diteruskan),
            ]),
          ),
        ]);
      }
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        baru,
        const SizedBox(height: 10),
        periode,
        const SizedBox(height: 10),
        diteruskan,
      ]);
    });
  }

  // ------------------------------------------------------------ daftar surat

  /// Satu kartu: pencarian + filter di atas, tabel di bawahnya.
  Widget _daftarSurat() => Panel(
        padding: EdgeInsets.zero,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
              child: _toolbar(),
            ),
            const Divider(),
            _isiTabel(),
            if (!_loading && _error == null && _data.isNotEmpty) ...[
              const Divider(),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                child: Text(
                  'Menampilkan ${_data.length} surat${_filterAktif ? ' sesuai filter' : ''}',
                  style: const TextStyle(fontSize: 12.5, color: kAbu),
                ),
              ),
            ],
          ]),
        ),
      );

  Widget _toolbar() {
    final tahunNow = DateTime.now().year;
    final hariMaks = _bulan == null ? 31 : DateTime(_tahun, _bulan! + 1, 0).day;
    return LayoutBuilder(builder: (context, box) {
      // Empat pilihan sama lebar: 4 kolom (lebar), 2 kolom (sedang), 1 kolom (HP).
      final kolom = box.maxWidth >= 760 ? 4 : box.maxWidth >= 420 ? 2 : 1;
      final w = (box.maxWidth - 12 * (kolom - 1)) / kolom;
      Widget kotak(Widget c) => SizedBox(width: w, child: c);
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(
            child: TextField(
              controller: _cari,
              onSubmitted: (_) => _muat(),
              decoration: dekorIsian('Cari perihal, tujuan, atau kode klasifikasi',
                  awal: const Icon(Icons.search, size: 20, color: kAbu)),
            ),
          ),
          const SizedBox(width: 12),
          SizedBox(
            height: 48,
            child: FilledButton(onPressed: _muat, child: const Text('Cari')),
          ),
        ]),
        const SizedBox(height: 16),
        SizedBox(
          height: 32,
          child: Row(children: [
            const Icon(Icons.tune, size: 16, color: kAbu),
            const SizedBox(width: 8),
            const Text('FILTER',
                style: TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w700, letterSpacing: 1, color: kAbu)),
            const Spacer(),
            if (_filterAktif)
              TextButton.icon(
                onPressed: _reset,
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 32),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.restart_alt, size: 17),
                label: const Text('Reset'),
              ),
          ]),
        ),
        const SizedBox(height: 8),
        Wrap(spacing: 12, runSpacing: 14, children: [
          kotak(DropdownButtonFormField<int>(
            isExpanded: true,
            value: _tahun,
            decoration: dekorIsian('Tahun'),
            items: [
              for (var t = tahunNow + 1; t >= 2024; t--)
                DropdownMenuItem(value: t, child: Text('$t')),
            ],
            onChanged: (v) {
              _tahun = v!;
              if (_hari != null && _bulan != null && _hari! > DateTime(_tahun, _bulan! + 1, 0).day) {
                _hari = null;
              }
              _muat();
            },
          )),
          kotak(DropdownButtonFormField<int?>(
            isExpanded: true,
            value: _bulan,
            decoration: dekorIsian('Bulan'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Semua bulan')),
              for (var i = 1; i <= 12; i++)
                DropdownMenuItem<int?>(value: i, child: Text(namaBulan[i - 1])),
            ],
            onChanged: (v) {
              _bulan = v;
              if (v == null) {
                _hari = null;
              } else if (_hari != null && _hari! > DateTime(_tahun, v + 1, 0).day) {
                _hari = null;
              }
              _muat();
            },
          )),
          kotak(DropdownButtonFormField<int?>(
            key: ValueKey('hari-$_bulan'),
            isExpanded: true,
            value: _hari,
            decoration: dekorIsian('Tanggal'),
            disabledHint: const Text('Pilih bulan dulu', style: TextStyle(color: kAbu)),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Semua tanggal')),
              for (var i = 1; i <= hariMaks; i++)
                DropdownMenuItem<int?>(value: i, child: Text('$i')),
            ],
            onChanged: _bulan == null
                ? null
                : (v) {
                    _hari = v;
                    _muat();
                  },
          )),
          kotak(DropdownButtonFormField<int?>(
            isExpanded: true,
            value: _pengelolaId,
            decoration: dekorIsian('Pengelola'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Semua pengelola')),
              for (final p in _pengelola)
                DropdownMenuItem<int?>(value: p['id'] as int, child: Text(p['nama'] as String)),
            ],
            onChanged: (v) {
              _pengelolaId = v;
              _muat();
            },
          )),
        ]),
      ]);
    });
  }

  Widget _kosong(IconData ikon, String teks, {Widget? aksi}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
        child: SizedBox(
          width: double.infinity,
          child: Column(children: [
            Icon(ikon, size: 44, color: const Color(0xFF9AAEC7)),
            const SizedBox(height: 12),
            Text(teks, textAlign: TextAlign.center, style: const TextStyle(color: kAbu)),
            if (aksi != null) ...[const SizedBox(height: 16), aksi],
          ]),
        ),
      );

  Widget _isiTabel() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 72),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return _kosong(Icons.error_outline, _error!,
          aksi: OutlinedButton(onPressed: _muat, child: const Text('Coba lagi')));
    }
    if (_data.isEmpty) {
      return _kosong(Icons.inbox_outlined,
          _filterAktif ? 'Tidak ada surat yang cocok dengan filter.' : 'Belum ada surat keluar.',
          aksi: _filterAktif
              ? OutlinedButton(onPressed: _reset, child: const Text('Reset filter'))
              : FilledButton.icon(
                  onPressed: () => _buka(),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Tambah surat pertama'),
                ));
    }
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: DataTable(
            showCheckboxColumn: false,
            headingRowColor: const WidgetStatePropertyAll(Color(0xFFF8FAFC)),
            headingRowHeight: 46,
            dividerThickness: 1,
            headingTextStyle: const TextStyle(
                fontWeight: FontWeight.w700, fontSize: 11.5, letterSpacing: 0.8, color: kAbu),
            dataTextStyle: const TextStyle(fontSize: 13.5, color: kTeks),
            dataRowMinHeight: 60,
            dataRowMaxHeight: 78,
            columnSpacing: 28,
            horizontalMargin: 20,
            columns: const [
              DataColumn(label: Text('NO. SURAT')),
              DataColumn(label: Text('SIFAT')),
              DataColumn(label: Text('KODE KLASIFIKASI')),
              DataColumn(label: Text('TANGGAL')),
              DataColumn(label: Text('PERIHAL SURAT')),
              DataColumn(label: Text('DITUJUKAN')),
              DataColumn(label: Text('PENGELOLA')),
              DataColumn(label: Text('TGL DITERUSKAN')),
              DataColumn(label: Text('AKSI')),
            ],
            rows: [for (final s in _data) _baris(s)],
          ),
        ),
      ),
    );
  }

  DataRow _baris(Surat s) => DataRow(cells: [
        DataCell(Text(s.nomorLabel,
            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: kBiruTua))),
        DataCell(Pil(s.sifat)),
        DataCell(Text(s.klasifikasi)),
        DataCell(Text(fmtTanggal(s.tanggalSurat))),
        DataCell(ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Text(s.perihal,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w600)),
        )),
        DataCell(ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 200),
          child: Text(s.ditujukan.isEmpty ? '-' : s.ditujukan,
              maxLines: 2, overflow: TextOverflow.ellipsis),
        )),
        DataCell(Pil(s.pengelola)),
        DataCell(s.tanggalDiteruskan == null
            ? const Text('-', style: TextStyle(color: kAbu))
            : Text(fmtTanggal(s.tanggalDiteruskan))),
        DataCell(Row(mainAxisSize: MainAxisSize.min, children: [
          IconButton(
            tooltip: 'Edit',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit_outlined, size: 20, color: kSlate),
            onPressed: () => _buka(s),
          ),
          IconButton(
            tooltip: 'Hapus',
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.delete_outline, size: 20, color: kMerah),
            onPressed: () => _hapus(s),
          ),
        ])),
      ]);
}