-- ARSIP SURAT KELUAR PUSKESMAS - jalankan seluruh file ini di Supabase > SQL Editor
-- (untuk PROJEK BARU. Database yang sudah berjalan cukup menjalankan migrasi_penomoran_per_golongan.sql)

-- 1. Tabel referensi (isinya bisa ditambah lewat aplikasi)
create table sifat_naskah (id serial primary key, kode text not null unique, nama text);
create table pengelola    (id serial primary key, nama text not null unique);

insert into sifat_naskah (kode) values ('B');
insert into pengelola (nama) values ('PCARE');

-- 2. Pengguna: dikelola di Supabase > Authentication > Users. Semua pengguna punya akses yang sama.

-- 3. Penghitung nomor urut: satu baris per (tahun, golongan).
--    Golongan = angka depan kode klasifikasi (400.7.1 -> 400).
create table penomoran_golongan (
  tahun int not null,
  golongan text not null,
  nomor_terakhir int not null,
  primary key (tahun, golongan)
);

-- 4. Surat keluar
create table surat_keluar (
  id bigserial primary key,
  tahun int not null,
  nomor_urut int not null,
  sub_nomor int not null default 0,  -- hanya untuk surat lama bernomor tambahan (mis. 18.1); surat baru selalu 0
  sifat_id int not null references sifat_naskah(id),
  kode_klasifikasi text not null,
  golongan text generated always as (split_part(btrim(kode_klasifikasi), '.', 1)) stored,
  tanggal_surat date not null,
  perihal text not null,
  ditujukan text not null,
  pengelola_id int not null references pengelola(id),
  tanggal_diteruskan date,
  dibuat_oleh uuid default auth.uid() references auth.users(id),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  constraint surat_keluar_tahun_golongan_nomor_key unique (tahun, golongan, nomor_urut, sub_nomor)
);
create index on surat_keluar (tahun, tanggal_surat);
create index on surat_keluar (tahun, golongan);

-- Nomor urut otomatis, dihitung PER ANGKA DEPAN kode (golongan) per tahun. Tahun dari TANGGAL SURAT.
--    Baris penghitung terkunci selama transaksi, jadi dua petugas yang menyimpan bersamaan
--    pada golongan yang sama tidak mungkin mendapat nomor kembar. Simpan gagal = nomor ikut batal.
create or replace function set_nomor_urut() returns trigger
language plpgsql security definer set search_path = public as $$
declare g text;
begin
  new.kode_klasifikasi := btrim(new.kode_klasifikasi);
  new.tahun := extract(year from new.tanggal_surat)::int;
  new.sub_nomor := 0;
  g := split_part(new.kode_klasifikasi, '.', 1);
  insert into penomoran_golongan (tahun, golongan, nomor_terakhir)
  values (new.tahun, g, 1)
  on conflict (tahun, golongan) do update
    set nomor_terakhir = penomoran_golongan.nomor_terakhir + 1
  returning nomor_terakhir into new.nomor_urut;
  return new;
end $$;
create trigger trg_nomor_urut before insert on surat_keluar
  for each row execute function set_nomor_urut();

-- Saat edit: nomor, tahun, dan golongan dikunci; kode di belakang angka depan boleh dikoreksi
create or replace function jaga_surat_update() returns trigger
language plpgsql as $$
begin
  if extract(year from new.tanggal_surat)::int <> old.tahun then
    raise exception 'Tahun pada tanggal surat tidak boleh diubah (nomor urut terikat tahun %).', old.tahun;
  end if;
  if split_part(btrim(new.kode_klasifikasi), '.', 1) <> old.golongan then
    raise exception 'Angka depan kode klasifikasi tidak boleh diubah dari % (nomor urut terikat angka depan itu).', old.golongan;
  end if;
  new.kode_klasifikasi := btrim(new.kode_klasifikasi);
  new.tahun := old.tahun;
  new.nomor_urut := old.nomor_urut;
  new.sub_nomor := old.sub_nomor;
  new.dibuat_oleh := old.dibuat_oleh;
  new.created_at := old.created_at;
  new.updated_at := now();
  return new;
end $$;
create trigger trg_jaga_update before update on surat_keluar
  for each row execute function jaga_surat_update();

-- Saat surat dihapus: penghitung golongan itu turun ke nomor terbesar yang tersisa.
--    Yang dihapus surat terakhir -> nomornya dipakai lagi; di tengah -> urutan jadi bolong.
create or replace function surat_setelah_hapus() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  update penomoran_golongan
     set nomor_terakhir = coalesce((
           select max(s.nomor_urut) from surat_keluar s
           where s.tahun = old.tahun and s.golongan = old.golongan), 0)
   where tahun = old.tahun and golongan = old.golongan;
  return old;
end $$;
create trigger trg_setelah_hapus after delete on surat_keluar
  for each row execute function surat_setelah_hapus();

-- Perkiraan nomor berikutnya di form (angka final ditentukan saat simpan)
create or replace function nomor_berikutnya(p_tanggal date, p_kode text) returns int
language sql stable security definer set search_path = public as $$
  select coalesce((
    select nomor_terakhir from penomoran_golongan
    where tahun = extract(year from p_tanggal)::int
      and golongan = split_part(btrim(p_kode), '.', 1)
  ), 0) + 1
$$;
grant execute on function nomor_berikutnya(date, text) to authenticated;


-- 5. Hak akses (Row Level Security)
alter table sifat_naskah   enable row level security;
alter table pengelola      enable row level security;
alter table penomoran_golongan enable row level security;  -- tanpa policy: hanya lewat fungsi di atas
alter table surat_keluar   enable row level security;

create policy "baca" on sifat_naskah for select to authenticated using (true);
create policy "baca" on pengelola    for select to authenticated using (true);
create policy "tambah" on sifat_naskah for insert to authenticated with check (true);
create policy "tambah" on pengelola    for insert to authenticated with check (true);
-- Data referensi bisa diubah dan dihapus dari halaman Data Referensi
create policy "ubah"  on sifat_naskah for update to authenticated using (true) with check (true);
create policy "ubah"  on pengelola    for update to authenticated using (true) with check (true);
create policy "hapus" on sifat_naskah for delete to authenticated using (true);
create policy "hapus" on pengelola    for delete to authenticated using (true);

create policy "baca" on surat_keluar for select to authenticated using (true);
create policy "tambah" on surat_keluar for insert to authenticated with check (true);
create policy "ubah" on surat_keluar for update to authenticated using (true) with check (true);
-- Aplikasi menyediakan tombol Hapus surat. Hapus baris di bawah bila surat tidak boleh dihapus.
create policy "hapus" on surat_keluar for delete to authenticated using (true);

-- 6. Izin akses tabel untuk pengguna yang sudah login
grant usage on schema public to authenticated;
grant select, insert, update, delete on surat_keluar to authenticated;
grant select, insert, update, delete on sifat_naskah, pengelola to authenticated;
grant usage, select on all sequences in schema public to authenticated;
grant execute on function nomor_berikutnya(date, text) to authenticated;

-- 7. Kode klasifikasi (bisa ditambah dari halaman Data Referensi)
--    Setelah menjalankan file ini, jalankan juga klasifikasi_seed.sql untuk mengisi 2855 kode awal.
create table klasifikasi (
  id serial primary key,
  kode text not null unique,
  nama text not null
);
alter table klasifikasi enable row level security;
create policy "baca"   on klasifikasi for select to authenticated using (true);
create policy "tambah" on klasifikasi for insert to authenticated with check (true);
create policy "ubah"   on klasifikasi for update to authenticated using (true) with check (true);
create policy "hapus"  on klasifikasi for delete to authenticated using (true);
grant select, insert, update, delete on klasifikasi to authenticated;
grant usage, select on all sequences in schema public to authenticated;