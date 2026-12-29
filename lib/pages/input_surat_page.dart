import 'package:flutter/material.dart';
import '../pegawai.dart';
import 'form_dialog.dart';
import 'identitas_page.dart';

/// Langkah 2: form data surat. Memakai form yang sama dengan admin, ditampilkan sebagai halaman.
class InputSuratPage extends StatelessWidget {
  final Pengisi pengisi;
  const InputSuratPage({super.key, required this.pengisi});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Input Surat Keluar'),
          actions: [
            TextButton.icon(
              onPressed: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(builder: (_) => const IdentitasPage()),
              ),
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              icon: const Icon(Icons.swap_horiz, size: 18),
              label: const Text('Ganti pengisi'),
            ),
            const SizedBox(width: 8),
          ],
        ),
        body: Center(child: FormSuratDialog(pengisi: pengisi)),
      );
}