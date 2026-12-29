import 'package:flutter/material.dart';
import '../ui.dart';

/// Kolom isian pilih-dari-daftar: ketik untuk mencari, lalu pilih. Nilai di luar daftar ditolak;
/// nilai baru hanya boleh ditambahkan admin lewat halaman Data Referensi.
class ComboField extends StatefulWidget {
  final String label;
  final List<String> options;
  final TextEditingController controller;
  final bool wajib;
  const ComboField({
    super.key,
    required this.label,
    required this.options,
    required this.controller,
    this.wajib = true,
  });
  @override
  State<ComboField> createState() => _ComboFieldState();
}

class _ComboFieldState extends State<ComboField> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  bool _sudahAda(String t) {
    final x = t.trim().toLowerCase();
    return widget.options.any((o) => o.toLowerCase() == x);
  }

  @override
  Widget build(BuildContext context) => RawAutocomplete<String>(
        textEditingController: widget.controller,
        focusNode: _focus,
        optionsBuilder: (v) {
          final q = v.text.trim().toLowerCase();
          return widget.options.where((o) => q.isEmpty || o.toLowerCase().contains(q));
        },
        fieldViewBuilder: (context, ctrl, focus, onSubmit) =>
            ValueListenableBuilder<TextEditingValue>(
          valueListenable: ctrl,
          builder: (context, v, _) {
            final salah = v.text.trim().isNotEmpty && !_sudahAda(v.text);
            return TextFormField(
              controller: ctrl,
              focusNode: focus,
              decoration: InputDecoration(
                label: Text.rich(TextSpan(text: widget.label, children: [
                  if (widget.wajib)
                    const TextSpan(
                        text: ' *', style: TextStyle(color: kMerah, fontWeight: FontWeight.w700)),
                ])),
                suffixIcon: const Icon(Icons.arrow_drop_down),
                helperText: widget.options.isEmpty
                    ? 'Daftar masih kosong, hubungi admin'
                    : (salah ? 'Pilih salah satu dari daftar' : 'Ketik untuk mencari, lalu pilih dari daftar'),
                helperMaxLines: 1,
                helperStyle: TextStyle(
                  fontSize: 11.5,
                  color: salah ? kMerah : kAbu,
                  fontWeight: salah ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
              validator: (t) => (t == null || t.trim().isEmpty)
                  ? 'Wajib diisi'
                  : (_sudahAda(t) ? null : 'Pilih salah satu dari daftar'),
            );
          },
        ),
        optionsViewBuilder: (context, onSelected, options) => Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 220, maxWidth: 320),
              child: ListView(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                children: [
                  for (final o in options)
                    ListTile(dense: true, title: Text(o), onTap: () => onSelected(o)),
                ],
              ),
            ),
          ),
        ),
      );
}