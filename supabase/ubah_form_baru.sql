-- Jalankan SEKALI di Supabase SQL Editor (untuk database yang sudah dibuat sebelumnya)

-- Sifat naskah cukup satu isian (kode), nama jadi opsional
alter table sifat_naskah alter column nama drop not null;
update sifat_naskah set nama = null;

-- Kode klasifikasi diketik manual (tidak lagi memilih dari daftar)
alter table surat_keluar add column kode_klasifikasi text;
update surat_keluar s set kode_klasifikasi = k.kode
  from klasifikasi k where k.id = s.klasifikasi_id;
alter table surat_keluar alter column kode_klasifikasi set not null;
alter table surat_keluar drop column klasifikasi_id;

-- Nomor surat = nomor urut, jadi kolom nomor_surat tidak diperlukan lagi
alter table surat_keluar drop column nomor_surat;
