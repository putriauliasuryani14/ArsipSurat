import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../klasifikasi.dart';
import '../ui.dart';

/// Isian kode klasifikasi dengan daftar saran. Ketik "400" lalu pilih dari daftar,
/// atau ketik kata dari nama (mis. "perjalanan dinas"). Yang masuk ke isian hanya kodenya.
class KlasifikasiField extends StatefulWidget {
  final TextEditingController controller;

  /// Kode asli surat saat mengedit (null saat menambah surat baru).
  /// Saat edit, kode harus tetap karena nomor urut terikat pada kode itu.
  final String? kodeAwal;

  /// Dipanggil setelah pengguna memilih satu saran.
  final ValueChanged<Klasifikasi>? onPilih;

  const KlasifikasiField({
    super.key,
    required this.controller,
    this.kodeAwal,
    this.onPilih,
  });

  @override
  State<KlasifikasiField> createState() => _KlasifikasiFieldState();
}

class _KlasifikasiFieldState extends State<KlasifikasiField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  String? _validasi(String? t) {
    final v = (t ?? '').trim();
    if (v.isEmpty) return 'Wajib diisi';
    final awal = widget.kodeAwal?.trim();
    if (awal != null && v == awal) return null; // surat lama boleh punya kode di luar daftar
    if (awal != null) return 'Kode tidak bisa diubah (nomor surat terikat pada kode $awal)';
    if (KlasifikasiData.cari(v) == null) return 'Pilih kode dari daftar klasifikasi';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, box) {
      final lebarDaftar = box.maxWidth < 480 ? box.maxWidth : 480.0;
      return RawAutocomplete<Klasifikasi>(
        textEditingController: widget.controller,
        focusNode: _focus,
        displayStringForOption: (o) => o.kode,
        optionsBuilder: (v) => KlasifikasiData.saring(v.text),
        onSelected: (o) => widget.onPilih?.call(o),
        fieldViewBuilder: (context, ctrl, focus, onSubmit) =>
            ValueListenableBuilder<TextEditingValue>(
          valueListenable: ctrl,
          builder: (context, v, _) {
            final cocok = KlasifikasiData.cari(v.text);
            final ada = v.text.trim().isNotEmpty;
            return TextFormField(
              controller: ctrl,
              focusNode: focus,
              onFieldSubmitted: (_) => onSubmit(),
              decoration: InputDecoration(
                label: const Text.rich(TextSpan(text: 'Kode Klasifikasi', children: [
                  TextSpan(
                      text: ' *', style: TextStyle(color: kMerah, fontWeight: FontWeight.w700)),
                ])),
                hintText: 'Ketik kode (400) atau kata (perjalanan)',
                suffixIcon: const Icon(Icons.arrow_drop_down),
                helperText: cocok != null
                    ? cocok.nama
                    : (ada ? 'Pilih salah satu dari daftar saran' : 'Contoh: 400.7.1'),
                helperMaxLines: 1,
                helperStyle: TextStyle(
                  fontSize: 11.5,
                  color: cocok != null ? kBiruTua : kAbu,
                  fontWeight: cocok != null ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              validator: _validasi,
            );
          },
        ),
        optionsViewBuilder: (context, onSelected, options) {
          final daftar = options.toList();
          final sorot = AutocompleteHighlightedOption.of(context);
          return Align(
            alignment: Alignment.topLeft,
            child: Material(
              elevation: 4,
              borderRadius: BorderRadius.circular(10),
              clipBehavior: Clip.antiAlias,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxHeight: 300, maxWidth: lebarDaftar),
                child: daftar.isEmpty
                    ? const Padding(
                        padding: EdgeInsets.all(16),
                        child: Text('Tidak ada kode yang cocok', style: TextStyle(color: kAbu)),
                      )
                    : ListView.builder(
                        padding: EdgeInsets.zero,
                        shrinkWrap: true,
                        itemCount: daftar.length,
                        itemBuilder: (context, i) {
                          final o = daftar[i];
                          final aktif = i == sorot;
                          return Builder(builder: (itemContext) {
                            if (aktif) {
                              // saat dipilih dengan tombol panah, gulir agar barisnya terlihat
                              SchedulerBinding.instance.addPostFrameCallback((_) {
                                if (itemContext.mounted) {
                                  Scrollable.ensureVisible(itemContext, alignment: 0.5);
                                }
                              });
                            }
                            return InkWell(
                              onTap: () => onSelected(o),
                              child: Container(
                                color: aktif ? kBiruMuda : null,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                  SizedBox(
                                    width: 100,
                                    child: Text(o.kode,
                                        style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 13.5,
                                            color: kBiruTua)),
                                  ),
                                  Expanded(
                                    child: Text(o.nama,
                                        maxLines: 3,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 13, color: kTeks)),
                                  ),
                                ]),
                              ),
                            );
                          });
                        },
                      ),
              ),
            ),
          );
        },
      );
    });
  }
}