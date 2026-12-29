import 'package:flutter/material.dart';
import '../config.dart';
import '../services.dart';
import '../ui.dart';

class ExportDialog extends StatefulWidget {
  final int tahunAwal;
  final List<int> daftarTahun;
  const ExportDialog({super.key, required this.tahunAwal, required this.daftarTahun});
  @override
  State<ExportDialog> createState() => _ExportDialogState();
}

class _ExportDialogState extends State<ExportDialog> {
  late int _tahun = widget.tahunAwal;
  bool _setahun = true;
  int _awal = 1, _akhir = 12;
  bool _busy = false;
  String? _error;

  Future<void> _unduh() async {
    final a = _setahun ? 1 : _awal;
    final b = _setahun ? 12 : _akhir;
    if (a > b) {
      setState(() => _error = 'Bulan awal tidak boleh setelah bulan akhir');
      return;
    }
    setState(() { _busy = true; _error = null; });
    final pesan = ScaffoldMessenger.of(context);
    try {
      final ringkas = await ExcelService.unduh(
        tahun: _tahun, bulanAwal: a, bulanAkhir: b,
      );
      pesan.showSnackBar(SnackBar(content: Text(ringkas)));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) setState(() { _busy = false; _error = 'Gagal mengunduh: $e'; });
    }
  }

  Widget _bulan(int nilai, void Function(int) ubah) => DropdownButtonFormField<int>(
        value: nilai,
        isExpanded: true,
        decoration: const InputDecoration(),
        items: [
          for (var i = 1; i <= 12; i++)
            DropdownMenuItem(value: i, child: Text(namaBulan[i - 1])),
        ],
        onChanged: (v) => setState(() => ubah(v!)),
      );

  @override
  Widget build(BuildContext context) {
    final bulanN = _setahun ? 12 : (_akhir - _awal + 1).clamp(0, 12);
    final pakaiRekap = bulanN > 1;
    final jumlah = bulanN + (pakaiRekap ? 1 : 0);
    return AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('Unduh Excel'),
      content: SizedBox(
        width: 380,
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
          DropdownButtonFormField<int>(
            value: _tahun,
            decoration: const InputDecoration(labelText: 'Tahun'),
            items: [for (final t in widget.daftarTahun) DropdownMenuItem(value: t, child: Text('$t'))],
            onChanged: (v) => setState(() => _tahun = v!),
          ),
          const SizedBox(height: 16),
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: true, label: Text('Satu tahun')),
              ButtonSegment(value: false, label: Text('Pilih bulan')),
            ],
            selected: {_setahun},
            onSelectionChanged: (s) => setState(() => _setahun = s.first),
          ),
          if (!_setahun) ...[
            const SizedBox(height: 16),
            Row(children: [
              Expanded(child: _bulan(_awal, (v) => _awal = v)),
              const Padding(padding: EdgeInsets.symmetric(horizontal: 8), child: Text('s/d')),
              Expanded(child: _bulan(_akhir, (v) => _akhir = v)),
            ]),
          ],
          const SizedBox(height: 12),
          Text(
            bulanN <= 0
                ? 'Rentang bulan tidak valid.'
                : pakaiRekap
                    ? 'File berisi $jumlah sheet: satu per bulan ditambah sheet Rekap '
                        '(gabungan semua bulan). Surat tersebar sesuai bulan tanggal suratnya. '
                        'Di tiap sheet, surat diurutkan menurut kode klasifikasi (000, 100, 200, ...) '
                        'lalu nomor surat.'
                    : 'File berisi 1 sheet untuk bulan yang dipilih. Surat diurutkan menurut '
                        'kode klasifikasi (000, 100, 200, ...) lalu nomor surat.',
            style: const TextStyle(fontSize: 12.5, color: kAbu),
          ),
          if (_error != null) Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_error!, style: const TextStyle(color: kMerah)),
          ),
        ]),
      ),
      actions: [
        TextButton(onPressed: _busy ? null : () => Navigator.pop(context), child: const Text('Batal')),
        FilledButton(onPressed: _busy ? null : _unduh, child: Text(_busy ? 'Memproses...' : 'Unduh')),
      ],
    );
  }
}