import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AppConfig {
  // Isi dari Supabase > Project Settings > API
  static const supabaseUrl = 'https://utwzakqtmvjewxgtohoy.supabase.co';
  static const supabaseAnonKey = 'sb_publishable_L8-UWy8XD4DnVeSRGyrW2A_9hpEOyLx';
  // Isi domain email puskesmas tanpa @, contoh: 'puskesmasbalaraja.go.id'. Kosong = semua email boleh daftar.
  static const domainEmail = '';
  static const namaPuskesmas = '[PUSKESMAS BALARAJA]';
}

SupabaseClient get db => Supabase.instance.client;

const namaBulan = [
  'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
  'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember',
];

String fmtTanggal(DateTime? d) => d == null ? '' : DateFormat('dd-MM-yyyy').format(d);
String isoTanggal(DateTime d) => DateFormat('yyyy-MM-dd').format(d);