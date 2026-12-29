import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../config.dart';
import 'admin_login_page.dart';
import 'shell.dart';

/// Pintu ke area admin: belum masuk -> halaman masuk, sudah masuk -> menu admin (Shell).
class AdminGate extends StatelessWidget {
  const AdminGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<AuthState>(
        stream: db.auth.onAuthStateChange,
        builder: (context, _) =>
            db.auth.currentSession == null ? const AdminLoginPage() : const Shell(),
      );
}