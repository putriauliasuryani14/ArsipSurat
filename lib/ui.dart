import 'package:flutter/material.dart';

// Palet: navy + putih + abu netral. Nama konstanta dipertahankan
// supaya semua halaman yang memakainya ikut berubah otomatis.
const kBiru = Color(0xFF13315C); // aksen utama (navy)
const kBiruTua = Color(0xFF0B2545); // teks aksen / hover
const kBiruMuda = Color(0xFFEDF0F5); // latar aksen lembut
const kAksenTerang = Color(0xFFBFD0E6); // penanda menu aktif di latar gelap
const kNavy = Color(0xFF0B2545); // menu samping & panel gelap
const kNetral = Color(0xFFF1F4F8);
const kSlate = Color(0xFF334155);
const kTeks = Color(0xFF0B1B33);
const kAbu = Color(0xFF64748B);
const kGaris = Color(0xFFE2E8F0);
const kGarisIsian = Color(0xFFCBD5E1);
const kLatar = Color(0xFFF5F7FA);
const kMerah = Color(0xFFB3261E);

/// Kartu putih dengan border tipis dan bayangan halus.
class Panel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? garis;
  const Panel({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.garis});

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: garis ?? kGaris, width: garis == null ? 1 : 1.5),
          boxShadow: const [BoxShadow(color: Color(0x080F172A), blurRadius: 12, offset: Offset(0, 2))],
        ),
        child: child,
      );
}

/// Label kecil berbentuk pil.
class Pil extends StatelessWidget {
  final String teks;
  final Color fg, bg;
  const Pil(this.teks, {super.key, this.fg = kSlate, this.bg = kNetral});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
        child: Text(teks, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: fg)),
      );
}

/// Kartu ringkasan angka.
class StatKartu extends StatelessWidget {
  final IconData ikon;
  final String label, nilai;
  final String? ket;
  const StatKartu({super.key, required this.ikon, required this.label, required this.nilai, this.ket});

  @override
  Widget build(BuildContext context) => Panel(
        child: Align(
          alignment: Alignment.centerLeft,
          child: Row(children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(color: kBiruMuda, borderRadius: BorderRadius.circular(12)),
              child: Icon(ikon, color: kBiru, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w500, color: kAbu)),
                  const SizedBox(height: 2),
                  Text(nilai,
                      style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w800, color: kTeks)),
                  if (ket != null)
                    Text(ket!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: kAbu)),
                ],
              ),
            ),
          ]),
        ),
      );
}

/// Bilah judul di atas halaman.
class HeaderBar extends StatelessWidget {
  final String judul;
  final String? sub;
  final bool kembali;
  final List<Widget> aksi;
  const HeaderBar({super.key, required this.judul, this.sub, this.kembali = false, this.aksi = const []});

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(bottom: BorderSide(color: kGaris)),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1400),
            child: Row(children: [
              if (kembali)
                IconButton(
                  tooltip: 'Kembali',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back, color: kTeks),
                )
              else
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kBiru, kNavy],
                    ),
                  ),
                  child: const Icon(Icons.markunread_mailbox_outlined, color: Colors.white, size: 22),
                ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(judul,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: kTeks)),
                  if (sub != null)
                    Text(sub!,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12, color: kAbu)),
                ]),
              ),
              ...aksi,
            ]),
          ),
        ),
      );
}

/// Dekorasi isian seragam (filter, pencarian): putih, sudut 10, fokus biru.
InputDecoration dekorIsian(String label, {Widget? awal}) {
  OutlineInputBorder b(Color c, [double w = 1]) => OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: c, width: w),
      );
  return InputDecoration(
    labelText: label,
    prefixIcon: awal,
    filled: true,
    fillColor: Colors.white,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    labelStyle: const TextStyle(fontSize: 13.5, color: kAbu),
    floatingLabelStyle: const TextStyle(fontWeight: FontWeight.w600, color: kBiruTua),
    border: b(kGarisIsian),
    enabledBorder: b(kGarisIsian),
    disabledBorder: b(kGaris),
    focusedBorder: b(kBiru, 1.6),
  );
}