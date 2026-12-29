import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../pegawai.dart';
import '../ui.dart';
import 'input_surat_page.dart';

/// Langkah 1: siapa yang menginput surat.
/// ASN mengisi NIP (18 digit), non-ASN mengetik nama lalu memilih dari saran.
class IdentitasPage extends StatefulWidget {
  const IdentitasPage({super.key});
  @override
  State<IdentitasPage> createState() => _IdentitasPageState();
}

class _IdentitasPageState extends State<IdentitasPage> {
  bool _asn = true;
  final _nip = TextEditingController();
  final _nama = TextEditingController();
  Pengisi? _terpilih;
  bool _mencari = false;
  String? _pesan;
  List<Pengisi> _saran = [];
  Timer? _tunda;
  int _permintaan = 0; // penanda agar jawaban lama tidak menimpa jawaban baru

  @override
  void dispose() {
    _tunda?.cancel();
    _nip.dispose();
    _nama.dispose();
    super.dispose();
  }

  void _ganti(bool asn) {
    if (asn == _asn) return;
    _tunda?.cancel();
    _permintaan++;
    setState(() {
      _asn = asn;
      _terpilih = null;
      _pesan = null;
      _saran = [];
      _mencari = false;
      _nip.clear();
      _nama.clear();
    });
  }

  Future<void> _nipBerubah(String teks) async {
    final digit = teks.replaceAll(RegExp(r'\D'), '');
    final id = ++_permintaan;
    setState(() {
      _terpilih = null;
      _pesan = null;
      _mencari = false;
    });
    if (digit.length < 18) return;
    setState(() => _mencari = true);
    try {
      final p = await PegawaiService.cekNip(digit);
      if (!mounted || id != _permintaan) return;
      setState(() {
        _terpilih = p;
        _pesan = p == null ? 'NIP tidak ditemukan. Periksa kembali atau hubungi admin.' : null;
        _mencari = false;
      });
    } catch (e) {
      if (!mounted || id != _permintaan) return;
      setState(() {
        _pesan = 'Gagal memeriksa NIP: $e';
        _mencari = false;
      });
    }
  }

  void _namaBerubah(String teks) {
    _tunda?.cancel();
    final id = ++_permintaan;
    setState(() {
      _terpilih = null;
      _pesan = null;
    });
    final q = teks.trim();
    if (q.length < 2) {
      setState(() => _saran = []);
      return;
    }
    _tunda = Timer(const Duration(milliseconds: 250), () async {
      try {
        final s = await PegawaiService.cariNonAsn(q);
        if (!mounted || id != _permintaan) return;
        setState(() {
          _saran = s;
          _pesan = s.isEmpty ? 'Nama tidak ditemukan di daftar pegawai.' : null;
        });
      } catch (e) {
        if (!mounted || id != _permintaan) return;
        setState(() => _pesan = 'Gagal mencari nama: $e');
      }
    });
  }

  void _pilih(Pengisi p) {
    _permintaan++;
    setState(() {
      _terpilih = p;
      _nama.text = p.nama;
      _saran = [];
      _pesan = null;
    });
  }

  void _lanjut() {
    final p = _terpilih;
    if (p == null) return;
    PegawaiService.saatIni = p;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => InputSuratPage(pengisi: p)),
    );
  }

  Widget _label(String teks) => Text.rich(TextSpan(text: teks, children: const [
        TextSpan(text: ' *', style: TextStyle(color: kMerah, fontWeight: FontWeight.w700)),
      ]));

  Widget _pilihJenis(String teks, bool nilai) {
    final aktif = _asn == nilai;
    final gaya = aktif
        ? FilledButton.styleFrom(backgroundColor: kNavy, foregroundColor: Colors.white)
        : OutlinedButton.styleFrom(foregroundColor: kSlate);
    final aksi = () => _ganti(nilai);
    return Expanded(
      child: SizedBox(
        height: 48,
        child: aktif
            ? FilledButton(style: gaya, onPressed: aksi, child: Text(teks))
            : OutlinedButton(style: gaya, onPressed: aksi, child: Text(teks)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Identitas Pengisi')),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: kGaris),
                ),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  const Text('Identitas Pengisi',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: kTeks)),
                  const SizedBox(height: 4),
                  const Text('Langkah 1 dari 2. Setelah ini Anda mengisi data surat.',
                      style: TextStyle(fontSize: 13, color: kAbu)),
                  const SizedBox(height: 20),
                  Row(children: [
                    _pilihJenis('ASN', true),
                    const SizedBox(width: 10),
                    _pilihJenis('Non-ASN', false),
                  ]),
                  const SizedBox(height: 18),
                  if (_asn) ...[
                    TextField(
                      controller: _nip,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(18),
                      ],
                      onChanged: _nipBerubah,
                      decoration: InputDecoration(
                        label: _label('NIP'),
                        helperText: '18 digit, tanpa spasi',
                        suffixIcon: _mencari
                            ? const Padding(
                                padding: EdgeInsets.all(12),
                                child: SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2)),
                              )
                            : null,
                      ),
                    ),
                  ] else ...[
                    TextField(
                      controller: _nama,
                      onChanged: _namaBerubah,
                      decoration: InputDecoration(
                        label: _label('Nama pegawai'),
                        helperText: 'Ketik sebagian nama, lalu pilih dari daftar',
                      ),
                    ),
                    if (_saran.isNotEmpty)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                          border: Border.all(color: kGaris),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(children: [
                          for (final p in _saran)
                            ListTile(
                              dense: true,
                              title: Text(p.nama),
                              subtitle: (p.jabatan ?? '').isEmpty ? null : Text(p.jabatan!),
                              onTap: () => _pilih(p),
                            ),
                        ]),
                      ),
                  ],
                  if (_pesan != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(_pesan!, style: const TextStyle(color: kMerah, fontSize: 13)),
                    ),
                  if (_terpilih != null)
                    Container(
                      margin: const EdgeInsets.only(top: 14),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE3F4E8),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text.rich(TextSpan(children: [
                        TextSpan(text: _asn ? 'Nama ditemukan: ' : 'Dipilih: '),
                        TextSpan(
                            text: _terpilih!.nama,
                            style: const TextStyle(fontWeight: FontWeight.w700)),
                        if ((_terpilih!.jabatan ?? '').isNotEmpty)
                          TextSpan(text: ' (${_terpilih!.jabatan})'),
                      ]), style: const TextStyle(fontSize: 14, color: Color(0xFF1B5E32))),
                    ),
                  const SizedBox(height: 22),
                  FilledButton(
                    onPressed: _terpilih == null ? null : _lanjut,
                    child: const Text('Lanjut ke Form Surat'),
                  ),
                ]),
              ),
            ),
          ),
        ),
      );
}