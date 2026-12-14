# Progres malam — Bandung 2077

Branch `malam/braga-hidup`. Titik aman `6533c97`. Instruksi sesi ini berjalan
urut P0–P4 dengan commit lokal per tugas yang selesai. Lanjut dari tugas aktif
di bawah. Jalankan Godot 4.8 Forward+, preset Sedang, 1920×1080 di RTX 3050.
Target ≥60 FPS. Jika gagal tiga kali, catat dan lewati tugas yang gagal.

## Checklist

- [x] Baca AGENTS.md, buat titik aman, dan periksa lima foto lokal.
- [x] P0. Uji satu blok untuk cahaya hangat, neon, pantulan dan kabut. Terapkan preset ke generator dan cek kurir serta motor.
- [x] P1a. Buat satu blok contoh dengan enam fasad, sudut lengkung, genteng, variasi lebar/jeda dan kedai kopi fiktif.
- [ ] P1b. Terapkan generator, isi sisi/belakang/jendela dan interior, periksa tetangga, clipping, pijakan dan performa.
- [ ] P2. Buat jalan/plaza hidup dengan paving, kerb, pohon, tiang jam, bangku, huruf BRAGA, gerobak, sepeda/motor, orang dan suara.
- [ ] P3. Selesaikan cakupan Braga, Asia Afrika dan Alun-alun dari OSM, streaming, minimap, dan kredit.
- [ ] P4a. Uji dan rapikan pengendaraan mobil dan motor.
- [ ] P4b. Periksa objek hancur, tingkat kerusakan kendaraan, dan pengaturan efek darah.
- [ ] Tulis LAPORAN_MALAM.md dan tautkan tangkapan tiap prioritas.

## P0 selesai

- Acuan foto: pasangan neon dan kaca hangat, ornamen klasik, etalase terasa
  berpenghuni. Foto hanya dipakai sebagai referensi bentuk dan suasana.
- Target perubahan: preset/titik lampu dalam `peta/peta_osm.gd`,
  `peta/detail_osm.gd`, `peta/preset_osm.gd`, dan dokumentasi.
- FPS awal: audit lama 60,8 di gang pertama, 72,7 di OSM (0,0), 71,7 dengan motor.
- Berikutnya: bandingkan blok OSM (0,0), gang pertama dan motor dengan
  `preview/.uji-malam/audit_osm.gd`.
- Hasil: lampu etalase lokal berwarna campuran cahaya hangat dan neon toko, lebih rendah ke arah trotoar. Pool lampu dan environment bersama dipakai semua chunk. Cuplikan di preview/malam-p0. Sedang: gang 63,5 FPS, OSM 75,7, motor 73,6. Pesan cache shader sandbox tetap ada.
- Berikutnya P1a pada blok (0,0).


## P1a selesai

- Blok contoh (0,0). Bentuk putih/genteng, art deco streamline, lengkung,
  variasi kanopi dan kopi kaca patri dari foto. Nama toko fiktif.
- File sasaran: peta/fasad_osm.gd, peta/peta_osm.gd, peta/detail_osm.gd,
  komponen/detail_gang.gd, material/fasad_osm.gdshader, MATERIAL.md.
- FPS patokan 63,5 gang / 75,7 contoh. Berikutnya uji pilot sebelum perluasan.
- Hasil: pilot 43 bangunan, 64 muka toko atau pintu servis. Enam profil, lengkung, atap, kaca patri dan bola lampu pada Kopi Sela. Foto preview/malam-p1a. Gang 66,2 FPS dan pilot 80,3 FPS. Satu percobaan parse gagal, tipe variabel diperbaiki.
- Berikutnya P1b memperluas profil dan mengganti nama usaha asli yang tampil.

