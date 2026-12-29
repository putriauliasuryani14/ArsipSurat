import 'dart:async';
import 'package:flutter/material.dart';
import '../config.dart';
import '../models/surat.dart';
import '../services.dart';
import '../ui.dart';
import 'admin_gate.dart';
import 'identitas_page.dart';

/// Halaman awal (tanpa login): 15 surat terakhir diinput dan tombol untuk menginput surat baru.
class BerandaPage extends StatefulWidget {
  const BerandaPage({super.key});
  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  static const _namaBulan = [
    'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
    'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
  ];
  static const _batasPeriode = 500; // sama dengan batas di fungsi database surat_cari

  List<Surat> _data = [];
  bool _loading = true;
  String? _error;
  int? _tahun, _bulan, _hari, _pengelola; // semua null + kolom cari kosong = 15 surat terakhir
  List<Map<String, dynamic>> _pengList = [];
  final _cari = TextEditingController();
  Timer? _tunda;
  int _permintaan = 0; // penanda agar jawaban lama tidak menimpa jawaban baru

  bool get _aktif => _tahun != null || _pengelola != null || _cari.text.trim().isNotEmpty;

  List<int> get _daftarTahun {
    final maks = DateTime.now().year + 1;
    return [for (var t = maks; t >= 2020; t--) t];
  }

  /// Rentang tanggal dari pilihan tahun/bulan/tanggal; null bila tahun belum dipilih.
  (DateTime, DateTime)? get _rentang {
    final t = _tahun;
    if (t == null) return null;
    final b = _bulan;
    if (b == null) return (DateTime(t, 1, 1), DateTime(t, 12, 31));
    final h = _hari;
    if (h == null) return (DateTime(t, b, 1), DateTime(t, b + 1, 0));
    return (DateTime(t, b, h), DateTime(t, b, h));
  }

  String? get _labelPeriode {
    if (_tahun == null) return null;
    if (_bulan == null) return 'tahun $_tahun';
    if (_hari == null) return '${_namaBulan[_bulan! - 1]} $_tahun';
    return '$_hari ${_namaBulan[_bulan! - 1]} $_tahun';
  }

  String get _judul => !_aktif
      ? 'Surat terakhir diinput'
      : (_labelPeriode == null ? 'Hasil pencarian' : 'Surat $_labelPeriode');

  String get _subjudul {
    if (!_aktif) return 'Menampilkan 15 surat terbaru.';
    if (_loading) return 'Memuat...';
    if (_data.length >= _batasPeriode) {
      return 'Menampilkan $_batasPeriode surat terbaru dari hasil ini. Persempit filter untuk melihat sisanya.';
    }
    return '${_data.length} surat ditemukan.';
  }

  @override
  void initState() {
    super.initState();
    _muat();
    _muatPengelola();
  }

  @override
  void dispose() {
    _tunda?.cancel();
    _cari.dispose();
    super.dispose();
  }

  Future<void> _muatPengelola() async {
    try {
      final l = await RefService.list('pengelola');
      if (mounted) setState(() => _pengList = l);
    } catch (_) {
      // filter pengelola tetap kosong; sisanya tetap berfungsi
    }
  }

  Future<void> _muat() async {
    final id = ++_permintaan;
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final r = _rentang;
      final hasil = !_aktif
          ? await SuratService.terakhir(15)
          : await SuratService.cariPublik(
              dari: r?.$1,
              sampai: r?.$2,
              cari: _cari.text,
              pengelolaId: _pengelola,
            );
      if (!mounted || id != _permintaan) return;
      _data = hasil;
    } catch (e) {
      if (!mounted || id != _permintaan) return;
      _data = [];
      _error = 'Gagal memuat daftar surat: $e';
    }
    setState(() => _loading = false);
  }

  void _ubah(VoidCallback f) {
    setState(f);
    _muat();
  }

  Widget _kolom(double lebar, Widget anak) => SizedBox(width: lebar, child: anak);

  Widget _filter() {
    final hariMaks = (_tahun != null && _bulan != null) ? DateTime(_tahun!, _bulan! + 1, 0).day : 0;
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      crossAxisAlignment: WrapCrossAlignment.start,
      children: [
        _kolom(
          180,
          DropdownButtonFormField<int?>(
            key: ValueKey('tahun$_tahun'),
            value: _tahun,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tahun'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Semua tahun')),
              for (final t in _daftarTahun) DropdownMenuItem<int?>(value: t, child: Text('$t')),
            ],
            onChanged: (v) => _ubah(() {
              _tahun = v;
              _bulan = null;
              _hari = null;
            }),
          ),
        ),
        _kolom(
          190,
          DropdownButtonFormField<int?>(
            key: ValueKey('bulan$_tahun-$_bulan'),
            value: _bulan,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Bulan'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Semua bulan')),
              for (var i = 1; i <= 12; i++)
                DropdownMenuItem<int?>(value: i, child: Text(_namaBulan[i - 1])),
            ],
            onChanged: _tahun == null
                ? null
                : (v) => _ubah(() {
                      _bulan = v;
                      _hari = null;
                    }),
          ),
        ),
        _kolom(
          190,
          DropdownButtonFormField<int?>(
            key: ValueKey('hari$_tahun-$_bulan-$_hari'),
            value: _hari,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Tanggal'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Semua tanggal')),
              for (var d = 1; d <= hariMaks; d++) DropdownMenuItem<int?>(value: d, child: Text('$d')),
            ],
            onChanged: _bulan == null ? null : (v) => _ubah(() => _hari = v),
          ),
        ),
        _kolom(
          210,
          DropdownButtonFormField<int?>(
            key: ValueKey('peng$_pengelola-${_pengList.length}'),
            value: _pengelola,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Pengelola'),
            items: [
              const DropdownMenuItem<int?>(value: null, child: Text('Semua pengelola')),
              for (final p in _pengList)
                DropdownMenuItem<int?>(
                  value: p['id'] as int,
                  child: Text((p['nama'] ?? '').toString(), overflow: TextOverflow.ellipsis),
                ),
            ],
            onChanged: (v) => _ubah(() => _pengelola = v),
          ),
        ),
        _kolom(
          300,
          TextField(
            controller: _cari,
            onChanged: (_) {
              setState(() {}); // memperbarui tombol Reset
              _tunda?.cancel();
              _tunda = Timer(const Duration(milliseconds: 400), _muat);
            },
            onSubmitted: (_) {
              _tunda?.cancel();
              _muat();
            },
            decoration: const InputDecoration(
              labelText: 'Cari',
              hintText: 'Perihal, ditujukan, kode, pengisi',
              prefixIcon: Icon(Icons.search, size: 20),
            ),
          ),
        ),
        if (_aktif)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: TextButton.icon(
              onPressed: () {
                _tunda?.cancel();
                _cari.clear();
                _ubah(() {
                  _tahun = _bulan = _hari = _pengelola = null;
                });
              },
              icon: const Icon(Icons.close, size: 16),
              label: const Text('Reset'),
            ),
          ),
      ],
    );
  }

  Future<void> _input() async {
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => const IdentitasPage()));
    if (mounted) _muat();
  }

  void _admin() =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AdminGate()));

  Widget _sel(String teks, {bool tebal = false, double? lebarMaks}) {
    final t = Text(teks,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(fontWeight: tebal ? FontWeight.w700 : FontWeight.w400));
    return lebarMaks == null
        ? t
        : ConstrainedBox(constraints: BoxConstraints(maxWidth: lebarMaks), child: t);
  }

  Widget _tabel() {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.all(48),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (_error != null) {
      return Padding(
        padding: const EdgeInsets.all(32),
        child: Column(children: [
          Text(_error!, style: const TextStyle(color: kMerah)),
          const SizedBox(height: 12),
          OutlinedButton(onPressed: _muat, child: const Text('Muat ulang')),
        ]),
      );
    }
    if (_data.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(48),
        child: Center(
          child: Text(
              _aktif
                  ? 'Tidak ada surat yang cocok dengan filter.'
                  : 'Belum ada surat. Klik "Input Surat Baru" untuk memulai.',
              style: const TextStyle(color: kAbu)),
        ),
      );
    }
    return LayoutBuilder(
      builder: (context, box) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: box.maxWidth),
          child: DataTable(
            headingRowColor: const WidgetStatePropertyAll(kBiruMuda),
            headingTextStyle: const TextStyle(
                fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .5, color: kSlate),
            dataTextStyle: const TextStyle(fontSize: 14, color: kTeks),
            dataRowMinHeight: 52,
            dataRowMaxHeight: 64,
            columnSpacing: 28,
            columns: const [
              DataColumn(label: Text('NO. SURAT')),
              DataColumn(label: Text('TANGGAL')),
              DataColumn(label: Text('KODE')),
              DataColumn(label: Text('SIFAT NASKAH')),
              DataColumn(label: Text('PERIHAL')),
              DataColumn(label: Text('DITUJUKAN')),
              DataColumn(label: Text('PENGELOLA')),
              DataColumn(label: Text('DIINPUT OLEH')),
            ],
            rows: [
              for (final s in _data)
                DataRow(cells: [
                  DataCell(_sel(s.nomorLabel)),
                  DataCell(_sel(fmtTanggal(s.tanggalSurat))),
                  DataCell(_sel(s.klasifikasi, tebal: true)),
                  DataCell(_sel(s.sifat.isEmpty ? '-' : s.sifat)),
                  DataCell(_sel(s.perihal, lebarMaks: 340)),
                  DataCell(_sel(s.ditujukan.isEmpty ? '-' : s.ditujukan, lebarMaks: 220)),
                  DataCell(Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                        color: kBiruMuda, borderRadius: BorderRadius.circular(999)),
                    child: Text(s.pengelola,
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                  )),
                  DataCell(_sel(s.pengisi.isEmpty ? '-' : s.pengisi, lebarMaks: 200)),
                ]),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          toolbarHeight: 64,
          titleSpacing: 24,
          title: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Arsip Surat Keluar',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
            Text(AppConfig.namaPuskesmas,
                style: const TextStyle(fontSize: 12, color: kAksenTerang)),
          ]),
          actions: [
            TextButton.icon(
              onPressed: _admin,
              style: TextButton.styleFrom(foregroundColor: kAksenTerang),
              icon: const Icon(Icons.lock_outline, size: 16),
              label: const Text('Admin'),
            ),
            const SizedBox(width: 12),
          ],
        ),
        body: RefreshIndicator(
          onRefresh: _muat,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1200),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    runSpacing: 12,
                    children: [
                      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(_judul,
                            style: const TextStyle(
                                fontSize: 24, fontWeight: FontWeight.w800, color: kTeks)),
                        const SizedBox(height: 4),
                        Text(_subjudul,
                            style: const TextStyle(fontSize: 13.5, color: kAbu)),
                      ]),
                      FilledButton.icon(
                        onPressed: _input,
                        style: FilledButton.styleFrom(minimumSize: const Size(0, 52)),
                        icon: const Icon(Icons.add),
                        label: const Text('Input Surat Baru', style: TextStyle(fontSize: 16)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  _filter(),
                  const SizedBox(height: 18),
                  Container(
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: kGaris),
                    ),
                    child: _tabel(),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}