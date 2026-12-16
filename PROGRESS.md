# Progres malam — Bandung 2077

## Dekorasi Penuh ChunkSimpang Standar Gang Braga (siap dicek) — 16 Desember 2026

- **Dekorasi `peta/chunk_simpang.gd`**:
  - Menambahkan kanopi bergaris + strip neon sepanjang fasad selatan kanan (`x = 2.8..11.8`) dan kiri (`x = -6.8..-2.8`) di `z = -15.08` menghadap simpang, jendela lantai atas memakai `interior.gdshader` + kusen/ambang, pintu & rolling door bergaris, meteran listrik, unit AC luar, tempat sampah/peti/pot ber-collision di tepi dinding, serta 2 lapis kabel gantung + bohlam hangat menyeberangi mulut gang.
  - Menambahkan `PapanNeon` (`"CIKAPUNDUNG"`, `"PASAR 24J"`), `PapanReklame` (`"WARUNG MALAM • 77"`), `Motor` parkir (`D 2077 CKP`), dan `Uap` saluran ventilasi.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 65,7 / 15,23 (15,95 / 16,79) | 65,3 / 15,32 (16,29 / 17,34) | 1116 / 2579 → 1144 / 2662 |
  | `cyber_toko` | 65,6 / 15,25 (16,39 / 25,04) | 65,5 / 15,28 (16,40 / 17,97) | 952 / 2166 → 964 / 2185 |
  | `warga` | 69,5 / 14,40 (15,56 / 17,30) | 68,6 / 14,57 (15,74 / 16,23) | 838 / 1967 → 867 / 2016 |
  | `kendaraan` | 61,9 / 16,15 (17,03 / 17,99) | 61,0 / 16,39 (17,21 / 17,86) | 1354 / 2929 → 1358 / 2933 |

- Nol error/warning skrip atau shader di `preview/dekor-simpang/sesudah.log` dan `foto_sesudah.log`, seluruh 4 titik lolos **≥ 60 FPS** pada preset Sedang 1920×1080.
- Kolase perbandingan Before vs After tersedia di `preview/dekor-simpang/banding_before_after.png`. Menunggu persetujuan pengguna. Belum commit/push.

## Dekorasi Penuh ChunkGangKedua Standar Gang Braga (siap dicek) — 16 Desember 2026

- **Dekorasi `peta/chunk_gang_kedua.gd`**:
  - Menambahkan kanopi bergaris + strip neon bibir kanopi sepanjang dinding utara (`z = 15.08`) dan selatan (`z = 19.42`), jendela lantai atas dengan `interior.gdshader` + kusen/ambang, pintu & rolling door bergaris, meteran listrik, unit AC luar, tempat sampah/peti/pot dengan `solid()` di tepi dinding, serta 2 lapis kabel gantung + bohlam hangat.
  - Menambahkan `PapanNeon` (`"KOPI 24J"`, `"SERVIS"`), `PapanReklame` (`"GANG SELATAN • 2077"`), `Motor` parkir di pelataran (`D 2077 BDG`), dan `Uap` saluran ventilasi.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 65,9 / 15,18 (16,18 / 17,83) | 65,4 / 15,28 (16,41 / 16,85) | 1116 / 2579 → 1116 / 2579 |
  | `cyber_toko` | 66,1 / 15,13 (16,44 / 17,34) | 65,6 / 15,24 (16,59 / 17,71) | 913 / 2097 → 952 / 2166 |
  | `warga` | 70,3 / 14,22 (15,27 / 15,88) | 68,5 / 14,60 (15,89 / 17,97) | 811 / 1926 → 838 / 1967 |
  | `kendaraan` | 62,8 / 15,92 (16,97 / 18,06) | 61,0 / 16,39 (17,16 / 18,47) | 1349 / 2917 → 1354 / 2929 |

- Nol error/warning shader atau skrip di `preview/dekor-gang-kedua/sesudah.log` dan `foto_sesudah.log`, seluruh 4 titik lolos **≥ 60 FPS** pada preset Sedang 1920×1080.
- Kolase perbandingan Before vs After tersedia di `preview/dekor-gang-kedua/banding_before_after.png`. Menunggu persetujuan pengguna sebelum lanjut ke dekorasi penuh `ChunkSimpang`. Belum commit/push.

## Uji Regresi Lengkap Pasca-Overhaul (siap dicek) — 16 Desember 2026

- Seluruh 5 skrip uji regresi dijalankan dengan `--headless --fixed-fps 60` (`preview/overhaul-regresi/regresi.log` & `preview/overhaul-regresi/regresi_lanjutan.log`), semuanya lolos `gagal=0`, `EXIT=0`:
  - `preview/tahap5-vfx/uji_vfx.gd`: `HASIL gagal=0`, `EXIT=0`
  - `preview/tahap4-material/uji_tahap4.gd`: `HASIL gagal=0`, `EXIT=0`
  - `preview/.uji-malam/uji_regresi_shooter_senyap.gd`: `UJI_SHOOTER_TAHAP1 gagal=0`, `EXIT=0`
  - `preview/.uji-malam/uji_combat_tahap2.gd` (diperbarui memanggil `munculkan_skuad()` karena `ZonaKonflikBraga.spawn_otomatis = false`): `UJI_COMBAT_TAHAP2 gagal=0`, `EXIT=0`
  - `preview/.uji-malam/uji_gameplay_osm.gd`: `HASIL gagal=0`, `EXIT=0`

## Upgrade Geometri & Material NPC Warga (siap dicek) — 16 Desember 2026

- **Geometri NPC (`assets/characters/buat_npc.py`, `assets/characters/npc_warga.glb`)**:
  - Memperhalus profil tubuh (`loft_profile` 20 segmen), menambahkan bevel pada detail kotak (`add_box`), memperbarui ransel urban + 2 tali bahu, rambut berlapis + alis, cincin transisi siku/lutut, dan kubah payung 16 sisi (total `3540 tris`, 5 bagian MultiMesh).
- **Material NPC & Payung (`material/npc_warga.gdshader`, `peta/pejalan_braga.gd`)**:
  - Shader *local-space dominant-axis* memakai `material/GenanganNoise.tres` (`peta_detail`) untuk tekstur tenunan kain, efek lembap hujan di bahu/atas, *micro-normal*, dan *rim light* (`RIM = 0.50`).
  - Payung warga (`adalah_payung = 1.0`) memakai *clearcoat* hujan (`0.88`) dan pola 16 rusuk radial tanpa menambah draw call.
- **Dokumentasi**: diperbarui di `MATERIAL.md`.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 67,4 / 14,83 (15,89 / 19,90) | 65,8 / 15,20 (15,92 / 16,60) | 1116 / 2561 → 1116 / 2561 |
  | `cyber_toko` | 68,4 / 14,63 (15,57 / 16,63) | 66,0 / 15,16 (16,09 / 17,00) | 913 / 2079 → 913 / 2079 |
  | `warga` | 72,8 / 13,74 (14,70 / 15,09) | 70,6 / 14,17 (15,57 / 16,32) | 811 / 1908 → 811 / 1908 |
  | `kendaraan` | 65,7 / 15,23 (16,20 / 17,90) | 61,7 / 16,20 (17,34 / 20,65) | 1349 / 2899 → 1349 / 2899 |

- Nol error/warning shader atau GPU di `preview/overhaul-npc/sesudah.log`, seluruh 4 titik lolos **≥ 60 FPS** pada preset Sedang 1920×1080.
- Kolase perbandingan Before vs After tersedia di `preview/overhaul-npc/banding_before_after.png`, dan foto close-up NPC di `preview/overhaul-npc/npc_closeup.png`. Menunggu review pengguna. Belum commit/push.

## Perapihan karakter/ Lama & Tekstur Bodi Angkot/Kendaraan (siap dicek) — 16 Desember 2026

- **Perapihan `karakter/` Lama (`AGENTS.md`)**:
  - Menghapus folder `karakter/` (`build_karakter.py`, `wanita_renda.png`, `wanita.glb`, dan `.import`-nya) yang sudah tidak dipakai dan memiliki 0 referensi; `AGENTS.md` diperbarui.
- **Shader Bodi Kendaraan (`material/bodi_kendaraan.gdshader`, `komponen/lalu_lintas_braga.gd`, `komponen/kendaraan_kendarai.gd`)**:
  - Membuat shader *local-space dominant-axis* menggunakan `material/GenanganNoise.tres` (`peta_detail`) untuk variasi cat metalik, *micro-normal* halus, garis celah panel pintu & trim bawah, cipratan *road grime* di bagian bawah bodi, dan *clearcoat* hujan.
  - Menambahkan strip livery krem angkot Bandung (`livery_angkot = 1.0`) untuk angkot lalu lintas maupun angkot yang dikendarai tanpa menambah draw call.
- **Dokumentasi**: diperbarui di `MATERIAL.md` dan `AGENTS.md`.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 68,5 / 14,60 (15,42 / 15,96) | 66,5 / 15,05 (17,90 / 20,76) | 1116 / 2561 → 1116 / 2561 |
  | `cyber_toko` | 69,2 / 14,46 (15,44 / 16,05) | 68,0 / 14,71 (15,73 / 17,87) | 913 / 2079 → 913 / 2079 |
  | `warga` | 74,0 / 13,52 (14,40 / 14,88) | 72,8 / 13,73 (14,63 / 14,97) | 811 / 1908 → 811 / 1908 |
  | `kendaraan` | 66,2 / 15,10 (15,96 / 17,03) | 65,8 / 15,19 (16,00 / 17,41) | 1349 / 2899 → 1349 / 2899 |

- Nol error/warning shader atau GPU di `preview/overhaul-kendaraan/sesudah.log`, seluruh 4 titik lolos **≥ 60 FPS** pada preset Sedang 1920×1080.
- Kolase perbandingan Before vs After tersedia di `preview/overhaul-kendaraan/banding_before_after.png`. Menunggu review pengguna sebelum lanjut ke upgrade geometri & material NPC warga. Belum commit/push.

## Overhaul Grafik Tahap 4 — Detail Material Musuh/NPC & VFX Tempur Sinematik (siap dicek) — 16 Desember 2026

- **Detail Material Musuh (`komponen/musuh_cyber.gd`)**:
  - `_buat_mat()` menambahkan *rim light* (`rim = 0.44–0.58`, `rim_tint = 0.55`), normal & roughness armor (`rusty_metal_06_nor_gl.jpg` / `rusty_metal_06_Rough.jpg` triplanar + `clearcoat = 0.52`), serta normal kain (`concrete_wall_001_nor_gl.jpg` triplanar).
- **Detail Material NPC Warga & Payung Basah (`peta/pejalan_braga.gd`)**:
  - Material `cat` warga memakai normal kain triplanar + *rim light* (`rim = 0.48`), dan `cat_payung` (`payung` & `g_payung`) memakai *clearcoat* basah hujan (`clearcoat = 0.85`, `roughness = 0.24`, `rim = 0.55`).
- **VFX Tempur Sinematik (`komponen/vfx_tempur.gd`, `komponen/sistem_tembak.gd`)**:
  - Menambahkan pool `AsapLaras` (`JUMLAH_ASAP = 3`, `GPUParticles3D`) yang dipicu saat tembakan dilepas (`VFX.asap_laras()`).
  - Muzzle flash ditingkatkan menjadi bintang 3 bidang bersilang *additive emissive* (`emission_energy_multiplier = 8.5`) dan `flash_lampu` diperkuat (`omni_range = 5.5`, `light_energy = 5.4`, durasi `0.065` dtk dengan decay halus) mengikuti warna elemen senjata (`EMP`, `API`, normal).
- **Dokumentasi**: diperbarui di `MATERIAL.md`.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 68,5 / 14,59 (15,41 / 16,21) | 67,9 / 14,73 (15,55 / 16,33) | 1116 / 2565 → 1116 / 2565 |
  | `cyber_toko` | 68,9 / 14,51 (15,48 / 15,89) | 69,0 / 14,50 (15,46 / 15,98) | 913 / 2083 → 913 / 2083 |
  | `warga` | 73,6 / 13,58 (14,48 / 14,72) | 73,1 / 13,68 (14,66 / 16,44) | 811 / 1912 → 811 / 1912 |
  | `kendaraan` | 65,9 / 15,17 (16,00 / 18,33) | 66,0 / 15,15 (16,03 / 16,95) | 1349 / 2903 → 1349 / 2903 |

- Nol error/warning shader atau GPU di `preview/overhaul-tahap4/sesudah.log`, seluruh 4 titik lolos **≥ 60 FPS** pada preset Sedang 1920×1080.
- Kolase perbandingan Before vs After tersedia di `preview/overhaul-tahap4/banding_before_after.png`, dan foto aksi tembakan + musuh di `preview/overhaul-tahap4/vfx_musuh_aksi.png`. Menunggu review pengguna. Belum commit/push.

## Overhaul Grafik Tahap 3 — Efek Basah Hujan Kendaraan, Kanopi & Trotoar (siap dicek) — 16 Desember 2026

- **Kendaraan (`komponen/kendaraan_kendarai.gd`, `komponen/lalu_lintas_braga.gd`, `komponen/motor.gd`)**:
  - Material `Bodi` dan `Kaca` pada kendaraan kendarai maupun lalu lintas Braga serta bodi skuter (`motor.gd`, di-cache per warna) kini memakai `clearcoat_enabled = true` (`clearcoat = 0.85–0.92`, `clearcoat_roughness = 0.06–0.10`, `metallic_specular = 0.82–0.90`, `roughness = 0.10–0.22`) untuk pantulan air hujan.
- **Kanopi Toko & Etalase (`komponen/toko.gd`, `komponen/etalase.gd`)**:
  - Atap kanopi toko gang (`mat_kanopi_basah`) dan kanopi etalase Jalan Braga (`cache_kanopi`) kini memakai material ber-*clearcoat* basah (`clearcoat = 0.75–0.78`, `clearcoat_roughness = 0.12`, `roughness = 0.30–0.34`).
- **Trotoar & Sinkronisasi Tombol Hujan (`material/TrotoarBraga.tres`, `cuaca.gd`)**:
  - `TrotoarBraga.tres` disetel lembap saat hujan (`albedo_color = Color(0.78, 0.82, 0.88, 1)`, `roughness = 0.62`, `metallic_specular = 0.80`, `clearcoat = 0.68`, `clearcoat_roughness = 0.14`) agar menyatu dengan aspal basah.
  - `cuaca.gd` (`atur_hujan()`) kini ikut mengatur status basah/kering (`clearcoat`, `roughness`, `metallic_specular`, dan `albedo_color`) pada `Beton.tres` dan `TrotoarBraga.tres`.
- **Dokumentasi**: diperbarui di `MATERIAL.md`.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 69,6 / 14,37 (15,41 / 18,83) | 68,9 / 14,51 (15,30 / 15,98) | 1116 / 2565 → 1116 / 2565 |
  | `cyber_toko` | 70,8 / 14,12 (15,13 / 15,56) | 68,8 / 14,53 (15,65 / 16,32) | 909 / 2079 → 913 / 2083 |
  | `warga` | 75,1 / 13,32 (14,27 / 15,25) | 73,5 / 13,61 (14,48 / 15,07) | 811 / 1912 → 811 / 1912 |
  | `kendaraan` | 64,3 / 15,55 (17,73 / 22,34) | 66,5 / 15,04 (16,09 / 16,48) | 1349 / 2903 → 1349 / 2903 |

- Nol error/warning shader atau GPU di `preview/overhaul-tahap3/sesudah.log`, dengan `lewat16_67 = 0` di seluruh 4 titik (semua lolos **≥ 60 FPS** pada preset Sedang 1920×1080).
- Kolase perbandingan Before vs After tersedia di `preview/overhaul-tahap3/banding_before_after.png`. Menunggu review pengguna sebelum Overhaul Tahap 4. Belum commit/push.

## Overhaul Grafik Tahap 2 — Pencahayaan Sinematik, Bayangan & Atmosfer (siap dicek) — 16 Desember 2026

- **Cahaya Bulan Berbayangan (`Braga.tscn`)**:
  - Menambahkan `Lampu/BulanMalam` (`DirectionalLight3D`, `light_color = Color(0.56, 0.71, 1, 1)`, `light_energy = 0.28`, `shadow_enabled = true`, `directional_shadow_mode = 0` orthogonal 1-split, `directional_shadow_max_distance = 28.0`, `directional_shadow_fade_start = 0.78`) untuk bayangan napak pada karakter, kendaraan, dan tiang.
  - Menonaktifkan `shadow_enabled` pada `IsiAwal`, `IsiTengah`, dan `IsiUjung` agar beban shadow cubemap tidak menumpuk di atas `BulanMalam`.
- **Kalibrasi Environment (`material/MalamBraga.tres`)**:
  - `ambient_light_energy = 0.10`, `tonemap_exposure = 0.98`, `tonemap_white = 5.0`, `adjustment_contrast = 1.10`, `adjustment_saturation = 1.12` (AgX tetap aktif).
  - Glow neon diperkuat (`glow_intensity = 0.62`, `glow_strength = 0.96`, `glow_bloom = 0.08`, `glow_hdr_threshold = 1.02`, `glow_levels` 1–5).
  - Volumetric fog tetap pada `length = 36.0` dengan `density = 0.011`, `ambient_inject = 0.30`, dan `anisotropy = 0.58`.
- **Uji SSIL & Skalabilitas Preset (`kualitas.gd`)**:
  - SSIL sempat diuji aktif pada preset **Sedang** (`ENV_SSIL_QUALITY_VERY_LOW`), namun FPS turun ke `58,2 FPS` (`awal`) dan `56,1 FPS` (`kendaraan`).
  - Untuk menjaga target **≥ 60 FPS** pada Sedang 1080p, `ssil_enabled` diatur aktif khusus preset **Tinggi** (`ENV_SSIL_QUALITY_MEDIUM`), dan `directional_shadow_atlas_set_size` disetel `1024` (Rendah/Sedang) dan `4096` (Tinggi).
- **Dokumentasi**: diperbarui di `PENCAHAYAAN.md`.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 65,4 / 15,29 (20,11 / 23,29) | 68,6 / 14,58 (15,52 / 18,40) | 977 / 2067 → 1116 / 2565 |
  | `cyber_toko` | 75,0 / 13,34 (15,11 / 19,73) | 67,9 / 14,73 (16,28 / 19,32) | 433 / 1155 → 930 / 2092 |
  | `warga` | 73,5 / 13,61 (16,00 / 33,89) | 67,1 / 14,91 (15,86 / 26,41) | 1572 / 3197 → 1274 / 3141 |
  | `kendaraan` | 70,8 / 14,12 (16,57 / 21,00) | 63,0 / 15,87 (17,35 / 18,32) | 871 / 2139 → 1459 / 3037 |

- Nol error/warning shader atau GPU di `preview/overhaul-tahap2/sesudah.log`. Seluruh 4 titik lolos **≥ 60 FPS** pada preset Sedang 1920×1080.
- Kolase perbandingan Before vs After tersedia di `preview/overhaul-tahap2/banding_before_after.png` (catatan: pada `warga`, karakter sempat terkena serangan dan respawn ke Gang Braga baik di BEFORE maupun AFTER). Menunggu review pengguna sebelum Overhaul Tahap 3. Belum commit/push.

## Overhaul Grafik Tahap 1 — Upgrade Material Fasad & Props (siap dicek) — 16 Desember 2026

- **Shader Fasad & Props (`material/benda.gdshader`, `komponen/detail_gang.gd`)**:
  - `komponen/detail_gang.gd` mengikat `material/GenanganNoise.tres` ke uniform `peta_detail` pada `material()`.
  - `material/benda.gdshader` kini menghitung proyeksi world-space dominant-axis (`wpos`, `wnorm`) untuk permukaan non-emissive (`nyala <= 0.01`): sampel makro/mikro untuk variasi tone plester/beton, *ground grime* pada bagian bawah dekat trotoar (`y = 0..1.45`), *micro-normal* bump halus, serta variasi `ROUGHNESS`/`SPECULAR` untuk kilau basah hujan pada permukaan atas dan bercak lembap tanpa menambah draw call.
- **Material Dasar Non-Emissive (`bentuk.gd`)**:
  - `paint()` untuk `glow == 0` diperbarui dari permukaan polos (`metallic = 0.25`, `roughness = 0.39`) menjadi material bertekstur beton world triplanar (`uv1_scale = 0.55`, filter anisotropik) menggunakan `textures/concrete_wall_001_nor_gl.jpg` (`normal_scale = 0.28`) dan `textures/concrete_wall_001_Rough.jpg` (`roughness = 0.76`, `metallic = 0.14`).
- **Dokumentasi**: diperbarui di `MATERIAL.md`.
- **Performa & Visual (`preview/.uji-malam/ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 73,5 / 13,61 (14,79 / 15,22) | 69,2 / 14,44 (15,50 / 15,96) | 977 / 2067 → 977 / 2067 |
  | `cyber_toko` | 84,3 / 11,86 (13,68 / 15,35) | 76,6 / 13,06 (14,21 / 16,72) | 415 / 1141 → 413 / 1129 |
  | `art_deco_timur` | 82,1 / 12,18 (14,56 / 28,95) | 73,9 / 13,53 (15,60 / 34,52) | 1480 / 3060 → 1479 / 3059 |
  | `warga` | 87,3 / 11,45 (12,87 / 15,28) | 80,6 / 12,40 (14,19 / 18,09) | 362 / 1283 → 362 / 1291 |

- Nol error/warning shader atau GPU di `preview/overhaul-tahap1/sesudah.log`. Semua 4 titik tetap ≥ 60 FPS pada preset Sedang 1920×1080.
- Kolase perbandingan Before vs After tersedia di `preview/overhaul-tahap1/banding_before_after.png` (catatan: pada `art_deco_timur`, karakter sempat terkena serangan musuh dan respawn ke Gang Braga baik pada BEFORE maupun AFTER). Menunggu review pengguna sebelum Overhaul Tahap 2. Belum commit/push.

## Tahap 5 — VFX Tempur `GPUParticles3D` (siap dicek) — 16 Desember 2026

- **Sistem VFX Pooled (`komponen/vfx_tempur.gd`, `Braga.tscn`)**:
  menambahkan node `VfxTempur` (grup `"vfx_tempur"`) berbasis `GPUParticles3D`
  native Godot 4.8 tanpa GDExtension eksternal, seluruh emitter mematikan
  `cast_shadow`.
  - **Pool Percikan Impak** (4 slot): 14 partikel `QuadMesh` billboard
    additive emissive mengikuti arah normal pantulan; warna mengikuti elemen
    peluru (standar emas/oranye, `EMP` cyan listrik, `API` bara merah-oranye).
  - **Pool Ledakan Cyber** (3 slot): 24 partikel ledakan + cincin kejut
    `TorusMesh` additive emissive yang membesar dan memudar selama 0,26 dtk.
- **Integrasi Gameplay**:
  - `komponen/sistem_tembak.gd`: `munculkan_impak()` memicu `VFX.percik()`
    sesuai elemen senjata aktif.
  - `komponen/musuh_cyber.gd`: `mati()` memicu `VFX.ledak_cyber()` (versi
    `kuat=true` untuk Drone Keamanan).
  - `komponen/destructible/kerusakan_kendaraan.gd`: memicu
    `VFX.ledak_cyber(..., true)` saat kendaraan memasuki kerusakan tingkat 3.
  - Material additive emissive dicatat di `MATERIAL.md`.
- **Uji Khusus & Regresi (`--headless --fixed-fps 60`, `preview/tahap5-vfx/regresi.log`)**:
  semua lolos `gagal=0`, `EXIT=0`: `preview/tahap5-vfx/uji_vfx.gd`,
  `uji_regresi_shooter_senyap.gd`, `uji_combat_tahap2.gd`, dan
  `uji_gameplay_osm.gd`.
- **Performa & Visual (`ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop)**:

  | Titik | FPS / ms (max) | Frame >16,67 ms |
  |---|---:|---:|
  | `awal` | 74,2 / 13,48 (14,99) | 0 |
  | `cyber_toko` | 73,1 / 13,68 (21,39) | 35 |
  | `kendaraan` | 82,3 / 12,15 (17,43) | 2 |

- Nol error/warning shader/GPU di `fps.log` maupun `foto_vfx.log`.
  Screenshot aksi VFX di `preview/tahap5-vfx/vfx_aksi.png` dan titik ukur di
  `preview/tahap5-vfx/sesudah_*.png`. Seluruh tahap 1–5 dari daftar item video
  selesai. Belum commit/push.

## Tahap 4 — Workflow Tekstur PBR Material Maker (siap dicek) — 16 Desember 2026

- **Template Material Maker (`tools/material_maker/trotoar_braga.ptex`)**:
  menyiapkan graph `.ptex` valid (`bricks` 4×4 + `fbm2` mikro-grain & lembap +
  `normal_map` OpenGL + `colorize` + `Material`) agar tekstur trotoar dapat
  disunting/ekspor ulang kapan saja di Material Maker (`RodZill4/material-maker`).
- **Generator PBR Offline & Aset 1K (`tools/buat_pbr_trotoar_braga.py`)**:
  membake 3 peta seamless 1024×1024 orisinal proyek (seed `2077`):
  `textures/trotoar_braga_albedo.png`, `textures/trotoar_braga_normal.png`
  (OpenGL `+Y`), dan `textures/trotoar_braga_rough.png` (kering ~0,64–0,76,
  nat ~0,88, bercak lembap hujan ~0,28), lalu diimpor ke Godot.
- **Material & Pemasangan (`material/TrotoarBraga.tres`, `peta/chunk_jalan_braga.gd`)**:
  memakai `StandardMaterial3D` world triplanar (`uv1_scale = 0.5`, sehingga
  1 ubin = 50×50 cm, 4 ubin melintang selebar trotoar 2 m) pada trotoar barat
  dan timur Jalan Braga menggantikan `Beton.tres`. Dokumentasi diperbarui di
  `MATERIAL.md`.
- **Uji Verifikasi (`preview/tahap4-material/uji_tahap4.gd`)**: lolos
  `HASIL gagal=0` (`TrotoarBraga.tres` 3 tekstur 1024×1024, world triplanar,
  terpasang di 2 trotoar `ChunkJalanBraga`).
- **Performa & Visual (`ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop)**:

  | Titik | FPS / ms (max) | Frame >16,67 ms |
  |---|---:|---:|
  | `awal` | 90,9 / 11,00 (18,49) | 1 |
  | `cyber_toko` | 81,4 / 12,28 (21,69) | 5 |
  | `warga` | 87,6 / 11,42 (16,05) | 0 |
  | `kendaraan` | 77,2 / 12,95 (20,24) | 18 |

- Nol error/warning shader di `preview/tahap4-material/fps.log`. Screenshot
  di `preview/tahap4-material/sesudah_*.png` menampilkan pola tegel trotoar
  yang proporsional dan memantulkan lampu toko/neon. Berhenti untuk review
  pengguna sebelum Tahap 5 (Effekseer / upgrade VFX tempur). Belum commit/push.

## Tahap 3 — Audit `meshoptimizer` & `FastNoiseLite` (siap dicek) — 16 Desember 2026

- **Audit `meshoptimizer` (`.import`)**: seluruh 11 aset 3D di `assets/`
  (`heroine_game.glb`, `npc_warga.glb`, `pecahan_props.glb`,
  `kendaraan_cyber.glb`, serta sumber FBX/GLB terkait) terkonfirmasi memakai
  `meshes/generate_lods=true`, `meshes/create_shadow_meshes=true`, dan
  `meshes/force_disable_compression=false`. Pemeriksaan runtime
  `RenderingServer.mesh_get_surface(...).get("lods")` mencatat **5 level LOD**
  aktif pada `heroine_game.glb` maupun `kendaraan_cyber.glb`.
- **Tuning LOD per Preset (`kualitas.gd`)**: `terapkan()` kini menyetel
  `viewport.mesh_lod_threshold` ke `2.5` (Rendah), `1.5` (Sedang), dan
  `1.0` (Tinggi).
- **`FastNoiseLite` untuk Aspal Basah (`material/GenanganNoise.tres`,
  `basah.gdshader`, `material/Aspal.tres`)**:
  - Membuat `material/GenanganNoise.tres` (`NoiseTexture2D` 512×512 seamless
    dengan `FastNoiseLite` `seed = 2077`, `frequency = 0.028`, FBM 4 oktaf).
  - Mengganti `noise2()` (yang sebelumnya menghitung 24 `sin()` per piksel)
    di `basah.gdshader` dengan lookup `peta_genangan` (`skala_genangan = 9.5`)
    untuk bentuk genangan dan riak. Dokumentasi diperbarui di `MATERIAL.md`.
- **Uji Verifikasi (`preview/tahap3-optimasi/uji_tahap3.gd`)**:
  lolos `HASIL gagal=0` untuk `GenanganNoise.tres`, binding `Aspal.tres`,
  `mesh_lod_threshold` ketiga preset, dan 5 level LOD `meshoptimizer`.
- **Performa & Visual (`ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop)**:

  | Titik | Tahap 2 FPS / ms | Sesudah Tahap 3 FPS / ms (max) | Frame >16,67 ms |
  |---|---:|---:|---:|
  | `awal` | 75,8 / 13,20 | 74,0 / 13,51 (15,03) | 0 |
  | `cyber_toko` | 87,2 / 11,46 | 83,9 / 11,92 (15,29) | 0 |
  | `kendaraan` | 81,8 / 12,22 | 78,5 / 12,73 (17,25) | 3 |

- Nol error/warning shader di `preview/tahap3-optimasi/fps.log`. Screenshot
  di `preview/tahap3-optimasi/sesudah_*.png` menunjukkan genangan organik
  dan pantulan neon terjaga. Berhenti untuk review pengguna sebelum
  Tahap 4 (Workflow Material Maker PBR). Belum commit/push.

## Tahap 2 — Recast Navigation & Fix Jolt `cast_motion` (siap dicek) — 16 Desember 2026

- **Fix Jolt `cast_motion` (`komponen/kendaraan_kendarai.gd`)**: `kursi`
  menjadi child dari `visual` yang dapat memiliki skala non-uniform saat
  bodi rusak. Kini `transform_kursi()` menormalisasi basis dengan
  `.orthonormalized()` dan `interpolasi_basis_pose()` mengembalikan rotasi
  orthonormal tanpa skala, sehingga `SpringArm3D` kurir selalu berskala
  `(1, 1, 1)`. Error `cast_motion` hilang total (`0` kemunculan di seluruh
  uji kendaraan).
- **Recast Navigation (`komponen/navigasi_braga.gd`, `Braga.tscn`)**:
  `NavigasiBraga` (`NavigationRegion3D`) ditambahkan di bawah `Peta` dan
  melakukan bake async pada `AABB(-8, -0.5, -28)`..`(28, 4.0, 32)` (Gang
  Pertama, Simpang, Jalan Braga, Gang Kedua) dengan `cell_size = 0.125`,
  `cell_height = 0.125`, `agent_radius = 0.375`, `agent_height = 1.75`,
  `agent_max_climb = 0.25`. Mengaktifkan ulang sinkronisasi peta dan
  menghasilkan **339 poligon** tanpa warning Recast.
- **Integrasi AI & Cover Dinamis**:
  - `komponen/jalur_senyap_neon.gd` memicu `rebake` pada grup
    `"navigasi_braga"` saat panel cover `JalurSenyapNeon` diaktifkan/dimatikan.
  - `komponen/navigasi_penjaga.gd` memprioritaskan Recast
    `NavigationServer3D.map_get_path` (dengan validasi sweep kapsul terhadap
    kendaraan dinamis) dan fallback ke graf `AStar3D` lokal bila NavMesh
    belum siap/terhalang kendaraan.
  - `komponen/musuh_cyber.gd` (`arah_gerak_tempur`) kini memakai rute Recast
    saat musuh tempur darat terhalang rintangan.
- **Uji Khusus & Regresi (`--headless --fixed-fps 60`)**:
  - `preview/tahap2-recast/uji_recast.gd` lolos `HASIL gagal=0`: bake async
    339 poligon, rute lintas Gang Braga → Jalan Braga (`size=40, sumber=recast`),
    dan rebake pasca cover aktif mengitari ujung cover ke belakang panel servis
    (`size=29, sumber=recast`).
  - Seluruh 8 uji regresi di `preview/tahap2-recast/regresi.log` lolos
    `gagal=0`, `EXIT=0`, dan `0` error `cast_motion`: `uji_kendarai_osm`
    (normal, `--lintas-cepat`, `--batas-laju`), `uji_regresi_kendaraan_senyap`,
    `uji_senyap_neon`, `uji_combat_tahap2`, `uji_crouch_mixamo -- --tanpa-senjata`,
    dan `uji_regresi_shooter_senyap`.
- **Performa & Visual (`ukur_malam.gd`, Sedang 1920×1080, Forward+, RTX 3050 Laptop)**:

  | Titik | Sebelum (Tahap 1) FPS / ms | Sesudah Tahap 2 FPS / ms (max) | Frame >16,67 ms |
  |---|---:|---:|---:|
  | `awal` | 75,9 / 13,18 | 75,8 / 13,20 (15,55) | 0 |
  | `cyber_toko` | 86,7 / 11,54 | 87,2 / 11,46 (15,86) | 0 |
  | `kendaraan` | 81,8 / 12,23 | 81,8 / 12,22 (15,57) | 0 |

- Screenshot di `preview/tahap2-recast/sesudah_*.png` dan log di
  `preview/tahap2-recast/`. Berhenti untuk review pengguna sebelum Tahap 3
  (Audit `meshoptimizer` + `FastNoiseLite`). Belum commit/push.

## Tahap 1 — Jolt Physics (siap dicek) — 16 Desember 2026

- Pemeriksaan awal `preview/tahap1-jolt/cek_jolt.gd` menunjukkan sebelumnya
  `physics/3d/physics_engine` bernilai `DEFAULT` dengan backend runtime
  `GodotPhysicsDirectSpaceState3D`.
- `project.godot` kini mengaktifkan `[physics]` `3d/physics_engine="Jolt Physics"`
  secara eksplisit; verifikasi ulang mencatat `JoltPhysicsDirectSpaceState3D`
  dan `ClassDB.class_exists("JoltPhysicsServer3D") = true`.
- Seluruh 9 uji regresi fisika headless (`--fixed-fps 60`) lolos `gagal=0`
  dan `EXIT=0`: `uji_kendarai_osm` (normal, `--lintas`, `--lintas-cepat`,
  `--batas-laju`), `uji_gameplay_osm`, `uji_crouch_mixamo -- --tanpa-senjata`,
  `uji_senyap_neon`, `uji_regresi_kendaraan_senyap`, dan
  `uji_regresi_shooter_senyap`.
- Catatan log Jolt: saat transisi turun `MobilBraga` dalam uji kendaraan,
  Jolt mencetak error `cast_motion` karena `ShapeCast3D` menerima skala
  non-uniform sesaat (`(1.01, 0.9798, 0.9402)` → dibulatkan Jolt); tidak
  memengaruhi hasil uji atau posisi turun.
- Perbandingan render `ukur_malam.gd` (Sedang 1920×1080, Forward+, RTX 3050
  Laptop, sampel 3 detik per titik):

  | Titik | Sebelum FPS / ms (max) | Sesudah Jolt FPS / ms (max) | Frame >16,67 ms |
  |---|---:|---:|---:|
  | `awal` | 76,2 / 13,12 (16,05) | 75,9 / 13,18 (14,89) | 0 → 0 |
  | `cyber_toko` | 87,4 / 11,44 (18,11) | 86,7 / 11,54 (15,52) | 2 → 0 |
  | `kendaraan` | 82,0 / 12,20 (15,09) | 81,8 / 12,23 (16,35) | 0 → 0 |

- Semua rerata >60 FPS dan 0 frame >16,67 ms setelah Jolt aktif. Bukti log
  dan screenshot ada di `preview/tahap1-jolt/` (`sebelum__*.png`,
  `sesudah__*.png`, `sebelum.log`, `sesudah.log`, `regresi_*.log`).
- Berhenti untuk review pengguna sebelum lanjut ke Tahap 2 (Recast Navigation
  bawaan Godot). Belum commit/push.

## Perbaikan crouch tanpa senjata — 16 Desember 2026

- Penyebab tangan tetap membidik: pose tersebut sudah ada dalam sumber
  `Crouch Walking`, bahkan ketika bobot IK senjata nol. Generator kini membake
  ayunan 24 tulang bahu/lengan/tangan dari unduhan pengguna `Crouched Walking`
  ke fase siklus jalan yang sama. Badan, kaki, root in-place, tempo, corrective
  rok, dan controller crouch sebelumnya dipertahankan.
- Tidak menambah klip/IK/modifier runtime: klip bantuan hanya dipakai offline,
  hasil tetap bernama `crouch_walk`. IK pistol yang ada aktif saat siaga/bidik,
  kemudian kembali ke animasi netral setelah timeout simpan senjata 4,5 detik.
- Uji `uji_crouch_mixamo.gd -- --preset=sedang --tanpa-senjata` diperluas untuk
  berjalan tanpa senjata, idle, membidik, reload dan kembali tanpa senjata.
  Headless `gagal=0`; rata-rata kedua tangan saat jalan berada 21–29 cm di
  bawah dada. Senjata tersembunyi dan bobot siaga nol setelah timeout asli.
  Root drift tetap <0,1 mm dan klip lama tetap tersedia.
- Audit attachment render sekarang membandingkan pose setelah frame selesai
  digambar; `process_frame` sendiri masih sebelum pembaruan attachment dan
  bisa memberi selisih satu frame palsu saat transisi animasi.
- Uji render juga `gagal=0`; posisi tangan kanan mencapai target dada saat
  bidik (<0,01 mm pada sampel), arah laras mengikuti arah bidik dan attachment
  tetap melekat saat transisi/reload. Screenshot tanpa senjata/bidik diperiksa.
  Sedang 1920×1080, Forward+, RTX 3050 Laptop, rerata 3 detik per titik:

  | Titik | Sebelum FPS / ms | Sesudah FPS / ms |
  |---|---:|---:|
  | Awal gang | 76,6 / 13,06 | 76,5 / 13,07 |
  | Crouch diam | 87,1 / 11,48 | 87,8 / 11,38 |
  | Crouch bidik | 82,0 / 12,20 | 66,9 / 14,95 |
  | Crouch jalan tanpa senjata | — | 73,3 / 13,64 |

  Semua rerata >60; lalu lintas/NPC tetap berjalan sehingga beban tiap sampel
  tidak identik, terutama setelah tambahan jeda timeout simpan senjata.
  Ini pengukuran kamera audit, bukan jaminan minimum seluruh frame/rute.
- Bukti/log/screenshot tahap ini di `preview/crouch-tanpa-senjata/`.
  Sumber tambahan dan SHA256 dicatat di `MATERIAL.md`. Belum commit/push.

## Status aktif 16 Desember — Crouch Mixamo terpasang

- Pengguna memilih `Crouch Walking.fbx` + `Crouch Idle.fbx`. Salinan sumber
  lokal ada di `assets/characters/sumber_crouch/`, dilindungi `.gdignore` dan
  ignore Git untuk FBX. Unduhan asli tetap utuh. Generator dapat dijalankan
  offline setelah sumber tersedia; game memakai GLB hasilnya.
- `bangun_heroine_game.py` meretarget dua klip ke rig heroine yang sama,
  menambahkan track `crouch_idle` / `crouch_walk`, membuang drift horizontal
  dan memusatkan awal root. Tinggi/bounce vertikal asli dipertahankan.
  Drift akhir yang diukur di Godot: idle ~7,45e-11 m, walk ~1,43e-8 m.
  Kecepatan alami walk 1,06954 m/s, durasi 1,16667 s; timeline direnggangkan
  menjadi ~1,3135 s untuk laju controller 0,95 m/s.
- State `jongkok` berupa BlendSpace1D idle/walk, dengan crossfade 0,20 s
  dari/ke locomotion berdiri. Pose badan prosedural `pose_jongkok.gd` dihapus.
  `bobot_jongkok` kini untuk kamera dan corrective rok, bukan mengubah tulang
  crouch. State disinkronkan kembali setelah mendarat bila Ctrl masih ditahan.
- Senjata tetap memakai BoneAttachment tangan kanan dengan ukuran/offset meter.
  IK tangan membaca pose hasil klip; tangan kiri menopang pistol saat crouch
  low-ready. Uji idle/jalan/bidik/recoil/reload/putar/transisi mencatat selisih
  grip <0,1 mm pada presisi log, orientasi dan ukuran model konsisten.
- Area rok yang dilingkari pengguna: skinning lama tidak cukup mengikuti paha
  pada tekukan dalam. Bobot dihaluskan, material kain dibuat dua sisi, dan
  `koreksi_rok.py` membangun dua corrective morph dari enam pose crouch sampel.
  Runtime hanya mencampur dua morph menurut sudut paha; tidak memakai simulasi
  kain. Corrective kembali nol saat berdiri/berkendara. Model sumber asli tetap
  utuh; perubahan hanya lewat generator hasil game. Ada satu slot material
  kain tambahan dan dua morph; GLB ~3,83 MB (sebelumnya ~3,18 MB).
- Uji `uji_crouch_mixamo.gd`: klip lama/baru tersedia, root motion <0,1 mm,
  tidak ada modifier crouch lama, tinggi pinggul normal, transisi, senjata,
  corrective rok aktif/nol, serta animasi tidak menggeser CharacterBody.
  Regresi shooter dan rute senyap juga lolos `gagal=0`: perjalanan pulang-pergi
  dengan controller asli, tidak terdeteksi/membunuh, HP penuh dan hadiah benar.
  Semua suite memakai save terisolasi. Import/parse tidak menambah warning baru.

  Sedang 1920×1080, Forward+, RTX 3050 Laptop; kamera dan warmup sebanding,
  sampel 3 detik sesudah antrean generator startup selesai:

  | Titik | Sebelum FPS / ms | Sesudah FPS / ms |
  |---|---:|---:|
  | Awal gang | 75,9 / 13,18 | 74,4 / 13,44 |
  | Crouch diam | 87,0 / 11,50 | 84,3 / 11,86 |
  | Crouch bidik | 81,8 / 12,22 | 80,8 / 12,37 |

  Semua rerata >60. Ini bukan jaminan seluruh frame/suhu/rute selalu ≥60.
  Uji FPS memakai kamera tetap; gerak perjalanan diuji terpisah headless.
- Bukti: `preview/crouch-mixamo/hasil/`, perbandingan patokan di `baseline/`,
  preview samping/detail rok di `blender/`, log `render.log`, `pose.log`,
  `senyap.log`, `generator.log` dan impor. Varian bobot rok disimpan untuk audit.
- Cara coba: F5, tahan Ctrl/LB untuk diam/jalan crouch, lepas untuk berdiri;
  RMB bidik, LMB tembak, R reload. Periksa tangan dan lipatan rok dari samping.
  Kain masih memakai deformasi skin/morph pada mesh asli, bukan cloth sim.
  Berhenti pada tahap ini untuk review. Belum commit/push.

## Audit kandidat crouch Mixamo — 16 Desember 2026

- Keenam FBX di Downloads diperiksa dan dipreview pada heroine tanpa mengganti
  aset/controller aktif. Rekomendasi: `Crouch Walking.fbx` + `Crouch Idle.fbx`.
  `Idle Crouching` dan `Idle Crouching Aiming` bertumpu pada satu lutut;
  `Crouch Idle` memakai kedua kaki berpijak dengan lutut di atas lantai.
- Ketiga walk masih punya root motion; hilangkan drift saat integrasi lewat
  pipeline yang sudah ada. Semua tulang target tersedia; tetap butuh retarget
  rest pose. Hasil, angka sendi, hash sumber dan preview empat fase jalan:
  `preview/audit-crouch-mixamo/HASIL.md`. Sumber FBX tidak diubah/disalin ke repo.
  Belum dipasang ke game, belum commit/push.

## Review 16 Desember — Perbaikan crouch dan senjata

- Keluhan pengguna direproduksi: crouch awal hanya menurunkan pelvis dan
  menekuk kaki, sehingga torso tegak. Pose senjata dihitung di `_process`
  sebelum modifier crouch selesai, membuat pistol tertinggal di atas tangan.
- `pose_jongkok.gd` sekarang mencondongkan pinggul 28° dan punggung 9° ke
  depan, mengimbangi arah kepala, serta menggeser pelvis sedikit ke belakang.
  IK mempertahankan posisi dan orientasi telapak dari animasi dasar. Sudut
  torso akhir yang terukur sekitar 24–27° ke depan pada crouch diam/jalan/bidik.
- Urutan pose sekarang AnimationTree → PoseJongkok → PoseSenjata → attachment
  dan skin. `pose_senjata.gd` menjalankan IK lengan di dalam SkeletonModifier3D
  sesudah crouch. Pistol/SMG/shotgun memakai pivot bersama di BoneAttachment3D
  tangan kanan dengan offset lokal tetap; skala impor rig tidak diwariskan
  agar ukuran senjata/offset tetap meter. Penempatan global manual dihapus.
- `uji_pose_crouch.gd` merekam tulang dari sinyal `skeleton_updated` (pose akhir
  skin), memeriksa posisi/orientasi grip, ukuran dan visibility senjata, torso
  membungkuk, berdiri, crouch diam/jalan/bidik, recoil, reload, putar karakter,
  transisi setengah bobot dan berdiri kembali. Selisih grip final <0,1 mm
  pada log empat desimal, tanpa drift selama sampel. Uji pose, regresi shooter,
  dan seluruh rute stealth lama lolos `gagal=0` dengan save uji terisolasi.
- Screenshot sebelum/sesudah, bukti FPS dan log:
  `preview/perbaikan-crouch/{sebelum,sesudah}/`. Kamera audit bebas dipakai
  agar seluruh tubuh/tangan terlihat. Sumber input status senjata dikontrol
  harness dan input desktop diblok saat audit supaya tidak membajak kendaraan.
  Jalan pada uji pose berupa animasi berjalan; perjalanan fisik divalidasi
  terpisah oleh `uji_senyap_neon.gd` memakai controller asli.
- FPS Sedang 1920×1080 Forward+, RTX 3050 Laptop, sampel 3 detik: awal gang
  73,4 / 13,63 ms; crouch diam 82,2 / 12,17 ms; crouch bidik 74,8 / 13,37 ms.
  Audit final menunggu antrean generator OSM selesai + pemanasan 3 detik.
  Run sebelum perbaikan mencatat awal 68,2 / 14,67 ms; foto pose lama memakai
  sudut kamera berbeda, sehingga angka crouch tidak menjadi perbandingan biaya
  GPU langsung. Satu run setelah edit yang diukur saat startup mencatat awal
  58,8 FPS (`sesudah/render-startup-58.log`); sesudah pemuatan/pemanasan rerata
  kembali di atas 60. Ini tidak menjamin setiap frame/startup/suhu ≥60 FPS.
  Foto pose menyembunyikan panel debug agar fokus pada tangan; foto `fps_*`
  menyimpan HUD pada titik ukur. Readback/penulisan PNG di luar sampel FPS.
- Model/animasi GLB, lampu dan material dunia tidak diubah. Pose masih
  prosedural; belum menambah klip crouch khusus. Tahan Ctrl/LB untuk mencoba,
  RMB untuk bidik dan R untuk reload; transisi melepaskan crouch harus tetap
  menjaga genggaman. Belum commit/push.

## Status aktif 16 Desember — Data di Balik Neon, tahap 2

Implementasi crouch, patroli/pencarian, indikator dan jalur senyap. Tidak ada
commit/push. Berhenti sesudah tahap ini untuk review pengguna.

- Tahan **Ctrl / LB** untuk crouch; **C / B** tetap Dash. Ctrl tidak lagi menjadi
  alternatif Dash. Kapsul turun dari 1,54 ke 1,10 m, kamera turun 0,44 m,
  laju crouch 0,95 m/s. Sprint, lompat dan permintaan Dash ditolak saat crouch.
  Pemeriksaan kapsul penuh menolak berdiri di bawah atap. Pose pelvis/kaki
  berupa SkeletonModifier3D dengan IK di atas Mixamo; model/GLB tidak diubah.
- Penjaga misi data memakai turunan `penjaga_neon.gd` dari `musuh_cyber.gd`:
  patroli dua titik + jeda, bidang pandang 100°, LOS dada/kepala, radius pandang
  14 m berdiri / 10,5 m crouch. Deteksi naik bertahap (1,65/dtk berdiri,
  0,65/dtk crouch); kontak <1,5 m dengan LOS memicu deteksi segera.
- Siklus AI: PATROLI → CURIGA → TEMPUR; LOS hilang → CARI posisi terakhir
  selama 6 detik → PATROLI. Ingatan hanya diperbarui saat sampel sensor melihat
  pemain (10 Hz), sehingga musuh tidak mengikuti posisi pemain di balik tembok.
  Sprint dekat <5,5 m atau tembakan <22 m memicu pencarian. Penjaga yang
  tertembak masuk tempur. Musuh dari kontrak lain tetap memakai AI combat lama.
- Navigasi penjaga memakai graf waypoint AStar3D lokal koridor Braga, disaring
  dengan sweep badan collision. Jika jalur langsung tertutup, penjaga mengitari
  ujung cover; bila kendaraan menutup jalur, mereka menunggu/menghitung ulang.
  Tidak membutuhkan bake navmesh seluruh OSM; graf ini khusus koridor Braga.
- HUD menampilkan MENGENDAP/BERDIRI, AMAN/CURIGA/TERDETEKSI/MENCARI dan meter
  deteksi. Label 3D di atas penjaga mengikuti keadaan dan tidak menembus tembok.
  Penjaga dapat menembak kepala yang terlihat di atas cover; peluru tetap
  berbenturan dengan cover, dan titik bidik mengikuti tinggi crouch.
- Rute alternatif: gang pertama → simpang utara → tepi timur simpang →
  trotoar timur di belakang panel JARINGAN BRAGA → terminal depan ROTI SARI /
  BUTIK NONA. Tahan crouch ketika melewati panel; berdiri membuka siluet kepala.
  Pulang lewat jalur yang sama. Sepuluh panel rendah di bahu/trotoar timur
  hanya aktif selama misi, tidak menghapus/memindah toko maupun lampu lama.
  Tidak ada lampu/tekstur/aset eksternal baru; material dicatat di MATERIAL.md.
- Perbaikan interaksi yang diperlukan rute: E/Y memprioritaskan Fixer/data
  saat dalam jangkauan. Kendaraan tidak dapat dinaiki/dibajak melalui cover
  atau tembok. Tombol menyalin data tidak sekaligus membajak kendaraan lewat;
  saat kursor dilepas/menu terbuka, polling tombol kendaraan tidak mengambil
  alih input. Uji kendaraan juga mengungkap error lama slerp pada basis kursi
  berskala saat turun dari mobil rusak. Interpolasi kini memisahkan rotasi
  dan skala; motor/mobil tetap berhasil naik, berjalan, mengerem dan turun.
- Uji `uji_senyap_neon.gd`: crouch/collision atap, cover vs siluet berdiri,
  FOV, ambang deteksi, pencarian posisi terakhir, patroli, pendengaran,
  waypoint dan gerak penjaga mengitari cover. Seluruh rute misi pulang-pergi
  dijalankan oleh controller asli dengan sumber input otomatis (tanpa teleport
  selama rute), melewati collision, props dan tiang lama. Hasil: tanpa deteksi,
  tanpa membunuh, HP penuh, data disalin/diserahkan, hadiah tepat 400 kredit.
  Test memilih sela trotoar lewat pencarian grid kapsul; itu alat audit, bukan
  fitur auto-walk pemain. Uji terpisah state AI memakai penempatan terkontrol.
- Regresi shooter, combat, kontrak lama, checkpoint data dan pengendaraan
  semuanya lolos `gagal=0`, memakai save uji terisolasi; save pemain tidak
  dibaca/ditulis oleh suite baru ini. `git diff --check` lolos. Uji senyap
  headless dan render final tidak mengeluarkan parse/shader/error baru.
  Harness kendaraan lama masih mencetak resource/ObjectDB saat keluar
  (cleanup audio); assertion gerak/naik/turun lolos dan error basis telah hilang.
- Bukti dan log: `preview/data-neon-tahap-2/`.
  Patokan sebelum edit tahap ini (Sedang 1920×1080, Forward+, RTX 3050 Laptop):
  awal 74,2 FPS / 13,48 ms, kontrak aktif 73,7 / 13,57, terminal 94,2 / 10,62.
  Audit final setelah edit (sampel 3 detik setelah pemanasan):

  | Titik | FPS | ms/frame | p95 ms | Maks ms |
  |---|---:|---:|---:|---:|
  | Awal, sebelum kontrak | 75,6 | 13,22 | 14,18 | 14,80 |
  | Awal, kontrak aktif | 74,8 | 13,38 | 14,59 | 17,45 |
  | Crouch, jalur servis | 123,1 | 8,12 | 10,12 | 10,73 |
  | Deteksi/tempur, jalan terbuka | 104,5 | 9,57 | 11,83 | 17,52 |

  Semua rerata di atas 60; ada frame >16,67 ms sehingga bukan jaminan tiap
  frame ≥60. Kamera titik awal sama dengan patokan; sudut terminal/crouch
  berbeda sehingga FPS terminal lama tidak menjadi pembanding visual setara.
  AI/kendaraan tetap aktif saat render. Pemain diam dan kebal pada sampel
  tempur agar kamera tidak respawn; deteksi/serangan penjaga berjalan normal.
  FPS juga terlihat di HUD debug pada screenshot final (F3 debug, F4 preset
  pada kontrol aktual saat ini). Tes rute headless memakai fixed-fps 60 dan
  tidak dipakai untuk angka benchmark.
- Batas: pose crouch masih prosedural; navigasi penjaga ini bukan sistem
  navmesh kota. Rute senyap teruji otomatis, belum playtest manual panjang
  dengan semua variasi posisi kendaraan dan input gamepad fisik. Checkpoint
  tahap 1 tetap: mati/muat ulang mengembalikan objektif pengambilan dan penjaga.
- Cara coba: F5 → E pada Fixer → DATA DI BALIK NEON → keluar lewat simpang
  utara, belok ke trotoar timur → tahan Ctrl/LB di belakang panel → E/Y salin
  data → kembali ke Raka → E/Y serahkan. Coba berdiri di depan penjaga untuk
  melihat meter naik, lalu putus LOS dan amati pencarian. Hadiah tidak berulang.
- Tahap berikutnya setelah review: satu upgrade yang dapat dibeli dan
  pemolesan reward/checkpoint; belum dikerjakan pada tahap ini.

## Status aktif 16 Desember — Data di Balik Neon, tahap 1

Permintaan terbaru diterapkan bertahap sesuai AGENTS.md. Tahap ini khusus
alur misi paling sederhana; menunggu review pengguna sebelum tahap berikut.

- Memakai third-person, pistol/aim/reload/Dash, HP, HUD, minimap, inventori,
  dan Fixer yang sudah tersedia. Area Braga tidak diganti/dihapus.
- Kontrak baru `gig_data_neon`: terima dari Kang Raka → ambil data terminal
  servis di depan Gedung Merapi (trotoar timur, x22,65 z3,5) → kembali dan
  tekan E/Y pada Fixer → hadiah 400 kredit. Dua penjaga memakai tipe Penembak
  yang ada; membunuh mereka bukan syarat objektif.
- Fase `AMBIL_DATA` dan `LAPOR_DATA` ditambahkan tanpa mengganti angka fase
  lama. HUD/minimap mengikuti target. Radius + raycast menolak interaksi jauh
  dan melalui tembok. Kontrak aktif tidak bisa ditimpa kontrak lain. Hadiah
  dan kontrak data yang selesai terkunci, termasuk sesudah muat save.
- Daftar Fixer kini bisa digulir agar empat kontrak tetap dapat diakses.
- Checkpoint `checkpoint_neon` ikut `user://save_rpg.json`, kompatibel dengan
  save lama. Saat mati: respawn di Gang Braga, HP penuh, medkit minimal dua
  (perilaku lama), Tas Misi hangus, data hilang, dua penjaga pulih, kembali ke
  objektif ambil data. Ammo magasin/cadangan kembali ke snapshot penerimaan
  jika senjata checkpoint masih dipakai; bila berganti gear, ammo gear baru
  tetap. Equip, stash dan kredit mengikuti perilaku RPG yang sudah ada.
- Saat keluar dan memuat ulang sebelum menyerahkan data: mulai di Gang Braga,
  pengambilan data dan penjaga diulang. Status selesai disimpan bersama kredit
  hadiah. Progres kontrak lama belum ikut diperluas persistensinya pada tahap ini.
- Placeholder terminal berupa BoxMesh dan Label3D orisinal offline, tanpa
  lampu/tekstur/aset eksternal. Ganti isi visual `PerangkatDataNeon` di
  `_bangun_perangkat_data()`; logika, posisi dan interaksi tetap pada SistemGig.
- Uji `preview/.uji-malam/uji_data_neon.gd`: urutan salah, jarak, penghalang,
  nonlethal, respawn, ammo, hadiah sekali, simpan/muat aktif dan selesai.
  `uji_regresi_gig_neon.gd` menggunakan uji Tahap 4 lama dengan save terisolasi.
  Keduanya lolos `gagal=0`; save pemain tidak dibaca/ditulis saat uji ini.
- Screenshot dan log render: `preview/data-neon-tahap-1/`.
  Run render final, Sedang 1920×1080 Forward+, RTX 3050 Laptop:
  sebelum kontrak 75,6 FPS / 13,22 ms; sesudah menerima 75,6 / 13,23;
  terminal data 98,4 / 10,17. Ini pembanding sebelum/sesudah aktivasi kontrak
  pada build yang sama, bukan benchmark terhadap salinan kode lama. Rerata
  sampel 3 detik; musuh dibekukan untuk kamera terminal, bukan benchmark tempur.
- Batas: musuh masih AI combat lama (deteksi jarak/LOS, chase/strafe/serang),
  belum patroli/pencarian/indikator deteksi; belum crouch, rute stealth yang
  diverifikasi, atau pembelian upgrade pasti. Pengambilan berada di terminal
  trotoar; belum interior bangunan. Pengujian memakai teleport untuk validasi
  state dan render, belum membuktikan rute misi dengan input manual menyeluruh.
- Cara cek: F5 → E di Fixer awal gang → pilih DATA DI BALIK NEON → ikuti
  minimap ke terminal depan ROTI SARI/BUTIK NONA → E menyalin → kembali ke
  Fixer → E menyerahkan. Tab/I memeriksa kredit. Mati sebelum penyerahan
  harus meminta ambil ulang; interaksi berikutnya tidak menambah hadiah.
- Lanjutan setelah review: controller crouch + AI patroli/cari/indikator dan
  validasi jalur alternatif, lalu upgrade tunggal dan pemolesan checkpoint.
  Belum commit/push.

Branch `malam/braga-hidup`. Titik aman `6533c97`. Instruksi sesi ini berjalan
urut P0–P4 dengan commit lokal per tugas yang selesai. Lanjut dari tugas aktif
di bawah. Jalankan Godot 4.8 Forward+, preset Sedang, 1920×1080 di RTX 3050.
Target ≥60 FPS. Jika gagal tiga kali, catat dan lewati tugas yang gagal.

## Checklist

- [x] Baca AGENTS.md, buat titik aman, dan periksa lima foto lokal.
- [x] P0. Uji satu blok untuk cahaya hangat, neon, pantulan dan kabut. Terapkan preset ke generator dan cek kurir serta motor.
- [x] P1a. Buat satu blok contoh dengan enam fasad, sudut lengkung, genteng, variasi lebar/jeda dan kedai kopi fiktif.
- [x] P1b. Terapkan generator, isi sisi/belakang/jendela dan interior, periksa tetangga, clipping, pijakan dan performa.
- [x] P2. Buat jalan/plaza hidup dengan paving, kerb, pohon, tiang jam, bangku, huruf BRAGA, gerobak, sepeda/motor, orang dan suara.
- [x] P3. Selesaikan cakupan Braga, Asia Afrika dan Alun-alun dari OSM, streaming, minimap, dan kredit.
- [x] P4a. Uji dan rapikan pengendaraan mobil dan motor.
- [x] P4b. Periksa objek hancur, tingkat kerusakan kendaraan, dan pengaturan efek darah.
- [x] Tulis LAPORAN_MALAM.md dan tautkan tangkapan tiap prioritas.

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


## P1b selesai

- Perluas profil pilot ke seluruh chunk. Hindari profil sama pada tapak
  berdekatan, batasi tonjolan ke jalan, ganti nama usaha asli pada scene.
- File sasaran: peta/fasad_osm.gd, peta/peta_osm.gd, peta/detail_osm.gd,
  peta/ChunkJalanBraga.tscn dan material/fasad_osm.gdshader.
- FPS patokan pilot 80,3. Berikutnya cek semua chunk dan satu foto blok.
- Hasil: 87 chunk dirakit, 1.298 tapak, 2.335 muka toko/pintu servis, keenam profil muncul. Nama usaha utama diganti fiktif. Kaca kopi menampilkan bar terakota dan siluet di dua kedalaman. Uji headless uji_fasad_osm.gd gagal=0. Foto preview/malam-p1. Gang 65,8 FPS, OSM contoh akhir 78,9 FPS, sudut atap 99,4 FPS. Pemindaian headless menjamin cakupan generator. Pemeriksaan benturan visual menyeluruh terhadap seluruh tapak sumber belum terotomasi.
- Berikutnya P2, plaza contoh di Taman Braga (0,2).


## P2 selesai

- Plaza contoh Taman Braga: paving basah, kerb hitam putih, jam, huruf BRAGA,
  bangku, pohon, sepeda, gerobak, motor, dua pejalan dan pengunjung duduk.
- File sasaran: peta/plaza_braga.gd, peta/peta_osm.gd, material/paving_braga.gdshader,
  MATERIAL.md, PENCAHAYAAN.md, dan skrip audit. Terapkan pola ke Alun-alun
  setelah ruang plaza Taman Braga dan performanya lolos.
- Patokan OSM (0,2) 101,7 FPS. Berikutnya foto dari pintu masuk taman.
- Hasil: pola plaza dibangun dari nama taman OSM di Braga dan Alun-alun, memakai modul properti dan warga yang ada. Huruf BRAGA dibuat dari geometri asli setelah TextMesh font gagal. Warga duduk memakai model warga dan kaki berpola prosedural. Kendaraan baru di plaza berupa motor parkir, lalu lintas aktif tetap di koridor lama. Foto preview/malam-p2. Gang 65,3 FPS, Taman Braga 98,0, Alun-alun 107,1.
- Berikutnya P3, audit data dan perbaiki minimap/kredit.


## P3 selesai

- Rapikan cakupan minimap Braga, Asia Afrika, Alun-alun dan ruas tepi dari
  data chunk yang sama. Pulihkan kredit OSM pada panel dengan tautan lisensi.
- Cek sambungan dari ujung Braga, pijakan di batas dan pelepasan streaming.
- File sasaran: komponen/minimap_hud.gd, skrip audit, sumber/kredit di MATERIAL.md
  dan perbaikan sambungan peta jika uji menemukan celah.
- FPS patokan plaza 98,0 / 107,1. Berikutnya ukur mode peta setempat dan kota.
- Hasil: minimap menggambar seluruh ruas dari chunk yang sama dengan dunia, mode M setempat → kota → sembunyi, kredit OSM di panel dan tautan ODbL. Uji koridor ray: Braga 275,3 m, sambungan Asia Afrika 467,9 m, Alun-alun 893,9 m tanpa celah/hambatan pusat dan 15/87 chunk aktif di akhir. Rute pintas Alun-alun memotong dua tapak bangunan sumber; uji memakai rute jalan yang mengitarinya. Foto preview/malam-p3. FPS 81,3–126,1 pada tiga sudut peta kota.
- Berikutnya P4a, kemudi mobil/motor dan turun aman.


## P4a selesai

- Perhalus gas/kemudi, beri waktu melihat sekitar sebelum kamera kembali,
  tangani tombol interaksi sekali tekan, dan cari pijakan aman saat turun.
- File sasaran: komponen/kendaraan_kendarai.gd dan skrip uji kendaraan.
- Patokan sudut tetap OSM 81,3 FPS. FPS sambil berkendara belum diukur.
- Berikutnya uji kendaraan berangkat, berhenti, turun, dan tangkap FPS bergerak.
- Hasil: tombol interaksi memakai tepi tekan, kamera menahan arah pandang, gas naik bertahap, mundur dibatasi, dan kendaraan mengerem sebelum memilih sisi turun yang punya lantai dan ruang kapsul. Uji headless dan render: keduanya naik, jalan, rem, turun. Motor 85,2 FPS/23,6 m, mobil 86,5 FPS/30,5 m, Sedang 1080p. Awalnya uji salah membaca tinggi root bodi sebagai tinggi roda, sekarang memeriksa kontak roda. Foto preview/malam-p4a.
- Berikutnya P4b, hubungkan kerusakan ke game utama dan tambahkan pengaturan efek darah.


## P4b selesai

- Hubungkan komponen tiga tingkat kerusakan ke kendaraan game utama, tambahkan
  pot/peti pecah di plaza, dan buat pengaturan efek darah yang tersimpan.
- File sasaran: komponen/kendaraan_kendarai.gd, komponen/destructible,
  komponen/efek_gore.gd, kualitas.gd, peta/plaza_braga.gd dan skrip uji.
- FPS patokan bergerak 85,2 motor / 86,5 mobil. Berikutnya uji kerusakan saat
  benturan, umur pecahan, pengaturan, dan ambil foto tahap akhir.
- Hasil: mobil dan motor game utama melewati tiga tingkat uji; benturan pot/peti plaza memakai pool dan serpihan hilang setelah 10 detik. F6 mengatur efek darah dan membersihkan efek aktif. Uji logika tanpa menulis preferensi pengguna. Hasil render plaza 89,1 FPS, foto preview/malam-p4b/plaza-destruksi.jpg.
- Berikutnya audit akhir 87 chunk dan laporan malam.


## Audit akhir selesai

- Ulangi render kamera tetap pada 87 chunk setelah P4, kemudian cek foto dan
  tulis LAPORAN_MALAM.md. Bandingkan dengan hasil sebelum perubahan.
- File sasaran: AGENTS.md, LAPORAN_MALAM.md, PROGRESS.md dan preview/malam-final.
- Patokan auditan sebelum sesi 66,2–116,7 FPS. P4 bergerak 85,2–86,5 FPS.
- Berikutnya catat batas verifikasi dan commit laporan bila data tersedia.

## Koreksi performa selesai

- Audit akhir: 87 gambar, 86 titik 62,1–119,8 FPS. Satu sampel perpindahan
  kamera (0,1) 15,7 FPS menjadi 74,5 saat diuji ulang. Gang akhir sesi 58,0 FPS.
- Kendaraan melewati batas z 120. Motor 65,3 FPS dengan satu frame 402,42 ms,
  mobil 75,8 FPS dengan maksimum 14,91 ms.
- File disentuh: kualitas.gd mengurangi biaya pantulan Sedang. peta/peta_osm.gd
  menjadwalkan chunk tujuan lebih awal untuk kendaraan dekat batas.
- Berikutnya ukur lagi gang dan lintas chunk sebelum menyelesaikan laporan.
- Uji sesudah koreksi: gang 62,4 FPS, (0,1) 81,1 dan (1,2) 74,5. Lintas z 120: motor 80,9 FPS, p95 13,55 ms, maksimum 38,38 ms, mobil 80,3 FPS, p95 13,15 ms, maksimum 13,57 ms. Frame lambat sesekali masih mungkin.

## Handoff akhir

- P0–P4 dan koreksi performa sudah disimpan sebagai commit lokal. Lanjutkan dari commit terakhir di branch malam/braga-hidup.
- 87 foto dan tiga lembar kontak ada di preview/malam-final. Uji fasad terakhir 1.298 tapak, 2.335 muka, 0 tetangga kembar. Performa dan bukti fase akhir ada di LAPORAN_MALAM.md.
- Sisa: verifikasi preferensi F6 lintas peluncuran, penelusuran setiap cabang/trotoar, dan pengurangan frame lambat di lebih banyak batas streaming. Jalan pintas Alun-alun beririsan dengan tapak sumber, rute uji mengitarinya.


## Tahap 1 — Stutter motor z 120 (siap dicek)

- Patokan historis Sedang 1080p: maksimum 38,38 ms, p95 13,55 ms.
- Profil CLI Godot 4.8 (`--profiling`) dengan monitor `Performance`, waktu
  antar-frame dari `RenderingServer.frame_post_draw`, dan penanda waktu
  GDScript pada ruas, gedung, collision, batch, dan pemasangan node. Monitor
  fisika adalah sampel bawaan Godot. Monitor pipeline menunjukkan jumlah
  kompilasi, bukan lamanya. [Dokumentasi monitor Godot](https://docs.godotengine.org/en/stable/classes/class_performance.html)
- Pembanding dingin memakai peta dan plaza dari `b156e2d` dengan penanda
  waktu, dan rute yang sama dengan perbaikan. Area dasar disiapkan sebelum
  pengukuran, sedangkan strip berikutnya (`0,2` dan dua tetangganya) mulai
  kosong. Motor dan kamera melintasi batas z 120 di Sedang 1920×1080 pada
  RTX 3050 Laptop. [Log sebelum](preview/stutter/pembanding-dingin.log) ·
  [Log sesudah](preview/stutter/perbaikan-dingin.log).

| Kondisi | Maksimum sebelum | Maksimum sesudah | p95 sebelum → sesudah |
|---|---:|---:|---:|
| Motor pelan, termasuk prefetch | 111,50 ms | 11,46 ms | 10,99 → 11,16 ms |
| Motor ngebut, ruas yang sudah dekat | 12,28 ms | 12,93 ms | 11,82 → 12,14 ms |
| Melintasi z 120 dengan strip dingin | 111,35 ms | 12,52 ms | 11,03 → 11,36 ms |

- Tiga frame di atas 16,67 ms sebelum perbaikan pada uji lintas dingin, nol
  dari 405 frame sesudah. Tiga pengulangan tambahan sesudah perbaikan
  mencatat maksimum 12,34–13,45 ms, semuanya melewati z 120.
- Frame lintas terburuk lama terjadi saat **prefetch** pada posisi motor
  z 108,67. Untuk chunk `0,2`, thread utama mencatat 21,60 ms membuat
  gedung dan 36,62 ms memasang node, dengan tujuh kompilasi pipeline
  permukaan. Fisika terpantau 1,23 ms. Pemecahan batch saja belum cukup.
  Trace tahap antara masih menangkap **72,71 ms** saat paving plaza pertama
  dibuat, dengan empat kompilasi pipeline permukaan dan durasi spawn
  warga 1,54 ms pada frame lain.
- `peta/peta_osm.gd` kini mencicil jalan dan bangunan, dengan target kerja
  1,4 ms per potongan dan satu pekerjaan chunk antrean pada satu waktu.
  Dua plaza tetap disiapkan saat startup dan dipakai lagi saat chunk
  dilepas atau dimuat. `peta/plaza_braga.gd` mengaktifkan lampu dan partikel
  dekoratif dalam jarak 60 m. Ini memindahkan pembuatan plaza ke startup.
- Regresi headless lolos untuk koridor, pijakan, 87 chunk/fasad, serta
  pot/peti dan efek darah. Render gang 70,6 FPS, Plaza Braga 101,1 FPS,
  dan Alun-alun 114,2 FPS. [Foto melintasi batas](preview/stutter/lintas.jpg).
  Batas verifikasi: hasil ini untuk ruas dan durasi uji, belum mencakup
  semua batas chunk serta semua suhu perangkat.
- Ulangi uji dengan
  `godot --path . --profiling --script preview/.uji-malam/profil_stutter_osm.gd -- --preset=sedang --dingin --foto=lintas`.
  Hilangkan `--dingin` untuk mengukur tiga kondisi.
- Berhenti di tahap 1 untuk review. Tahap 2 cyberpunk, tahap 3 fasad,
  dan perpindahan atribusi OSM ke Kredit menunggu giliran.

## Tahap 2 — Blok cyberpunk (siap dicek)

- Blok contoh mencakup pertokoan di kedua sisi Jalan Braga, z 0–15 m.
  `peta/blok_cyber_braga.gd` merakit 12 papan neon vertikal, dua hologram,
  jembatan servis dengan layar iklan dua sisi, kabel, pipa dan uap.
  `peta/ChunkJalanBraga.tscn` memasang modul dan mengarahkan orbit drone
  di bawah jembatan lewat `peta/suasana_braga.gd`.
- Tiga shader baru di `material/` mengatur layar, hologram, dan kabut.
  `material/langit_malam.gdshader` menggelapkan langit di sekitar blok.
  `basah.gdshader` dan `peta/chunk_jalan_braga.gd` menguatkan pantulan
  aspal lokal. Dokumentasi ada di `PENCAHAYAAN.md` dan `MATERIAL.md`.

Sedang 1920×1080, RTX 3050 Laptop, hujan aktif. Tiga detik per kamera
tetap dan empat detik berlari dengan kontrol normal, dari z 1 ke 17,35.

| Sudut | FPS sebelum | FPS sesudah | p95 sesudah (ms) | Maks sebelum → sesudah (ms) |
| --- | ---: | ---: | ---: | ---: |
| Masuk blok | 82,4 | 79,9 | 13,40 | 13,61 → 15,05 |
| Etalase | 79,2 | 73,4 | 14,61 | 14,60 → 15,23 |
| Arah balik | 74,7 | 72,2 | 14,71 | 14,65 → 15,17 |
| Gang pertama | 63,6 | 63,1 | 16,27 | 17,25 → 16,76 |
| Lari di bawah jembatan | — | 71,9 | 15,09 | — → 15,64 |

- Screenshot [sebelum](preview/tahap2-cyberpunk/sebelum_cyber_masuk.png),
  [sesudah](preview/tahap2-cyberpunk/sesudah_cyber_masuk.png),
  [etalase](preview/tahap2-cyberpunk/sesudah_cyber_toko.png),
  [arah balik](preview/tahap2-cyberpunk/sesudah_cyber_balik.png), dan
  [gang pertama](preview/tahap2-cyberpunk/sesudah_awal.png).
- Regresi motor dingin z 108–143,55, melintasi z 120, menghasilkan p95
  11,302 ms dan maksimum 13,809 ms dari 407 frame. Maksimum uji tahap 1
  12,522 ms. Kedua sampel memiliki nol frame di atas 16,67 ms.
  [Log motor](preview/tahap2-cyberpunk/regresi_motor.log).
- Godot mencatat kegagalan menulis cache shader saat startup dalam
  sesi uji. Scene dan shader tetap tampil dan pengambilan data selesai.
  Log pengukuran ada di `preview/tahap2-cyberpunk/`.
- Ulangi pengukuran dengan
  `godot --path . --script preview/.uji-malam/ukur_malam.gd -- --preset=sedang --points=awal,cyber_masuk,cyber_toko,cyber_balik,cyber_lintas`.
  Untuk cek manual, susuri Jalan Braga lewat akses dari pelataran
  gang pertama, lalu lihat jembatan dari kedua arah saat hujan aktif.
- Berikutnya tunggu review blok contoh sebelum menyentuh fasad tahap 3
  atau memperluas dekorasi. Pemindahan atribusi OSM ke Kredit masih antre.

## Tahap 3 — Fasad Art Deco (siap dicek)

- Empat gedung di blok contoh z 0–15, dua di setiap sisi, memakai
  `fasad_berelief` di `peta/ChunkJalanBraga.tscn`. Modul
  `komponen/gedung_art_deco.gd` memakai batch DetailGang untuk ceruk
  jendela, sudut membulat, lis bertingkat, penyangga balkon, atap genteng
  dan antena. Detail fasad memudar dengan jarak, dan bentuk atap tetap
  terbaca dari jauh. `komponen/etalase.gd` menambah ambang, kusen dan
  pegangan untuk pintu pajangan. Pintu itu elemen visual dan interior
  etalase tetap memakai ruang yang sudah ada.
- [Sebelum di trotoar](preview/tahap3-fasad/sebelum_cyber_toko.png),
  [sesudah di trotoar](preview/tahap3-fasad/sesudah_cyber_toko.png),
  [fasad dari arah Merapi](preview/tahap3-fasad/sesudah_art_deco_timur.png),
  [atap sebelum](preview/tahap3-fasad/sebelum_art_deco_atap.png) dan
  [atap sesudah](preview/tahap3-fasad/sesudah_art_deco_atap.png).

Perbandingan pada Sedang 1920×1080, RTX 3050 Laptop, hujan aktif.
Baseline memakai scene yang sama dengan `--tanpa-relief`. Sampel
tiga detik per titik diam dan empat detik untuk lari.

| Sampel | FPS baseline → hasil | p95 baseline → hasil (ms) | Maks baseline → hasil (ms) |
| --- | ---: | ---: | ---: |
| Gang awal | 63,3 → 61,8 | 17,34 → 17,19 | 19,05 → 18,66 |
| Etalase | 75,3 → 67,1 | 14,20 → 15,78 | 14,76 → 21,82 |
| Lari melintasi blok | 70,9 → 63,2 | 16,07 → 18,54 | 19,21 → 20,36 |
| Arah Rumah Dansa | 70,6 → 65,4 | 15,38 → 16,44 | 16,53 → 20,36 |
| Arah Merapi | 80,1 → 77,7 | 14,30 → 14,02 | 16,28 → 16,15 |
| Atap | 85,0 → 77,4 | 13,43 → 15,01 | 15,00 → 16,62 |

- Gang awal sempat 56,9 FPS pada percobaan pertama. Pengukuran A/B punya
  beberapa frame di atas 16,67 ms. GPU mencapai 87 °C saat uji A/B.
  Godot juga mencatat kegagalan tulis cache shader saat startup,
  render selesai dan screenshot berhasil disimpan.
- Setelah posisi pelat tahun dirapikan, uji akhir sudut blok mendapat
  69,5–84,2 FPS dan gang awal 59,4 FPS (maks 18,59 ms).
  [Log verifikasi akhir](preview/tahap3-fasad/verifikasi_akhir.log).
- Uji khusus gang awal dengan urutan dibalik menghasilkan 60,1 FPS
  (maks 19,97 ms) saat [relief aktif](preview/tahap3-fasad/gang_relief_aktif.log)
  dan 60,0 FPS (maks 17,71 ms) saat
  [relief nonaktif](preview/tahap3-fasad/gang_relief_nonaktif.log).
  Target setiap frame di bawah 16,67 ms belum tercapai di gang awal.
- Putaran kapsul kurir 25,30 detik, y terendah −0,003 m. Sembilan dari
  sepuluh pengecekan batas lolos. Tes lama masih meminta pagar selatan
  memblokir jalan, sementara pagar itu dilepas ketika koridor OSM aktif.
- Ulangi dengan
  `godot --path . --script preview/.uji-malam/ukur_malam.gd -- --preset=sedang --points=awal,cyber_toko,cyber_lintas,art_deco_barat,art_deco_timur,art_deco_atap`.
  Log dan screenshot ada di `preview/tahap3-fasad/`.
- Berhenti untuk review sebelum menerapkan relief ke ruas Braga lain.
  Kredit OSM masih antre.

## Perluasan Jalan Braga dan kecepatan kendaraan (lolos uji headless)

- `peta/ChunkJalanBraga.tscn` mengaktifkan relief pada semua 11 gedung.
  `peta/blok_cyber_braga.gd` memakai ulang generator di utara dan
  selatan untuk tujuh papan neon, empat kabel lintas jalan dan dua
  hologram. Jembatan dan drone tetap terpusat di blok tengah. Kabut,
  langit dan pantulan basah sekarang mengikuti ruas z −15 sampai 30,5.
  Catatan aset dan pencahayaan ada di `MATERIAL.md` dan `PENCAHAYAAN.md`.
- `komponen/kendaraan_kendarai.gd` menaikkan daya mesin dan batas
  kecepatan horizontal tipe kendaraan yang dikendarai. Gas melemah
  mendekati batas, fisika membatasi laju total horizontal, dan HUD
  menampilkan laju aktual serta batas tipe kendaraan. Mobil, motor,
  dan angkot mengaktifkan deteksi tabrakan kontinu. Kendaraan NPC
  pada rute pendek memakai kecepatan lalu lintas semula.

| Kendaraan yang dikendarai | Batas lama (km/j) | Batas baru (km/j) | Gas penuh di lintasan uji (km/j) |
| --- | ---: | ---: | ---: |
| Motor | 46,8 | 64,8 | 61,1 |
| Mobil | 52,2 | 61,2 | 58,4 |
| Angkot | 46,1 | 53,3 | 50,8 |

- `uji_kendarai_osm.gd` lolos untuk `--lintas`, `--lintas-cepat`, dan
  `--batas-laju`. Uji cepat mulai pada 93% batas dan menyeberangi z 120;
  uji lurus memeriksa batas setelah dorongan tambahan serta rem dan
  turun dari laju tinggi. `uji_p6.gd` menemukan 23/23 etalase hidup dan
  kedua trotoar terhubung penuh 44,60 m. `uji_gameplay_osm.gd` lolos
  untuk kerusakan kendaraan, benda plaza, dan pengaturan efek.
- Semua tes berjalan dengan `--headless --fixed-fps 60`. Angka 60 di
  perintah adalah laju simulasi uji. FPS GPU Sedang 1080p, lonjakan
  render, dan screenshot perlu dicek saat boleh membuka game.
- Atribusi OSM tetap di lokasi semula sesuai arahan terbaru.

## Verifikasi visual dan performa Jalan Braga

Sedang 1920×1080, Vulkan Forward+, RTX 3050 Laptop, hujan aktif.
Screenshot [utara](preview/verifikasi-braga/braga_utara.png),
[tengah](preview/verifikasi-braga/braga_cyber_toko.png),
[selatan](preview/verifikasi-braga/braga_selatan.png),
[etalase Bioskop Surya](preview/verifikasi-braga/braga_rialto.png)
dan [gang awal](preview/verifikasi-braga/braga_awal.png).

| Sampel | FPS rata-rata | p95 (ms) | Maksimum (ms) |
| --- | ---: | ---: | ---: |
| Gang awal | 64,2 | 16,20 | 16,88 |
| Etalase blok tengah | 73,0 | 15,40 | 16,67 |
| Lari melintasi blok | 69,9 | 16,08 | 17,18 |
| Jalan Braga utara | 71,8 | 15,70 | 16,78 |
| Jalan Braga selatan | 67,5 | 15,80 | 16,95 |
| Bioskop Surya | 79,1 | 14,95 | 17,13 |

Motor diuji melintasi z 120 dengan strip berikut belum dimuat. Mayoritas
frame di semua sudut visual berada di bawah 16,67 ms.

| Skenario motor | Puncak km/j | p95 (ms) | Maksimum (ms) | Frame >16,67 ms |
| --- | ---: | ---: | ---: | ---: |
| Gas normal, pertama | 60,5 | 12,93 | 27,49 | 4/383 |
| Gas normal, ulang | 60,5 | 11,41 | 12,32 | 0/406 |
| Dekat batas laju, pertama | 61,1 | 13,35 | 21,25 | 1/225 |
| Dekat batas laju, ulang | 61,1 | 11,82 | 12,63 | 0/230 |
| Dekat batas laju, verifikasi akhir | 61,1 | 11,58 | 15,50 | 0/231 |

- Di sekitar z 120 (±2 m pada motor atau kamera), maksimum pada uji
  di atas berada pada 11,17–14,16 ms. Frame 27,49 ms tercatat saat motor
  di z 117,42 dan kamera di z 114,19, tanpa pekerjaan chunk atau kompilasi
  pipeline yang tercatat di frame itu. Frame 21,25 ms terjadi di z 112,28
  dengan satu potongan generasi jalan 1,88 ms dan nol kompilasi.
  Kedua lonjakan tidak terulang dalam sampel ulangan.
- Uji akhir menyelaraskan riwayat kecepatan dengan laju awal yang
  ditetapkan profiler supaya motor tidak menerima kerusakan semu.
  Maksimum sekitar z 120 adalah 12,60 ms. Uji headless cepat dengan
  penyiapan yang sama lolos untuk motor dan mobil, termasuk rem dan turun.
  [Screenshot motor dan HUD](preview/verifikasi-braga/motor-cepat-final.jpg),
  [log akhir](preview/verifikasi-braga/motor-cepat-final.log).
- Rata-rata semua titik visual di atas 60 FPS. Sebagian titik masih
  sesekali melewati anggaran 16,67 ms, jadi hasil belum menunjukkan
  60 FPS terkunci pada setiap frame. Angka ini hanya berlaku untuk
  rute dan durasi yang diuji.

## Stabilitas 60 FPS di Sedang 1080p

- Diagnosis membandingkan langkah SSR, filter bayangan, resolusi kabut,
  dan skala render. SSR 48 saja memberi p95 17,13 ms. Kombinasi SSR,
  filter dan kabut pada render 3D 100% memberi 17,44 ms. Saat kombinasi
  memakai skala 90%, p95 turun ke 15,05 ms (0/349 lewat 16,67 ms).
  [Log diagnosis](preview/stabil-60/diagnosis.log).
- `gang.gd` menggabungkan mesh statis berulang per toko atau per ruas
  trotoar 10 m, dengan mesh, material, layer dan bayangan dari komponen asli.
  `kualitas.gd` menerapkan skala 90%, SSR 48 langkah, fog volume 48 dengan
  kedalaman proyek, serta filter bayangan posisional Low pada preset Sedang.
  Viewport dan HUD tetap 1920×1080, render dunia 3D menjadi 1728×972.
- Uji berikut memakai kamera gang pertama dikunci, hujan aktif, Vulkan
  Forward+, RTX 3050 Laptop, dan masing-masing sampel 10 detik setelah
  pemanasan. Urutan sesi sebelum, sesudah, sesudah, sebelum.

| Gang awal | FPS | Rata-rata (ms) | p95 (ms) | p99 (ms) | Maks (ms) | >16,67 ms |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Sebelum 1 | 62,4 | 16,03 | 16,83 | 17,54 | 17,95 | 49/625 |
| Sesudah 1 | 73,6 | 13,59 | 14,55 | 15,36 | 16,73 | 1/737 |
| Sesudah 2 | 71,8 | 13,92 | 15,06 | 16,79 | 24,66 | 9/719 |
| Sebelum 2 | 57,6 | 17,37 | 18,16 | 18,56 | 20,08 | 545/576 |

[Sebelum](preview/stabil-60/ab-sebelum-1_awal.png) dan
[sesudah](preview/stabil-60/ab-sesudah-1_awal.png). Rata-rata dan p95 membaik,
dengan lonjakan 24,66 ms pada salah satu pengulangan.

Lari dari z 11,2 sampai sekitar z −5 di gang awal, empat detik. Sebelum
69,6 FPS, p95 16,01 ms, maksimum 17,16 ms, dan 5/279 lewat 16,67 ms.
Sesudah 81,1 FPS, p95 13,86 ms, maksimum 15,39 ms, dan 0/325 lewat 16,67 ms.
[Log lari sebelum](preview/stabil-60/gerak-sebelum.log) dan
[sesudah](preview/stabil-60/gerak-sesudah.log).

Uji motor memakai gas 0,78 selama 4,4 detik, berangkat dari z 108 dengan
strip berikut belum dimuat. Puncak 60,5 km/j di semua sampel.

| Motor | p95 (ms) | Maks (ms) | Maks sekitar z 120 (ms) | >16,67 ms |
| --- | ---: | ---: | ---: | ---: |
| Sebelum 1 | 30,93 | 35,04 | 35,04 | 177/191 |
| Sebelum 2 | 36,85 | 40,18 | 39,76 | 160/167 |
| Sesudah 1 | 11,07 | 14,50 | 11,14 | 0/442 |
| Sesudah 2 | 10,17 | 11,35 | 10,21 | 0/451 |

- Lonjakan kelas 27,49 ms muncul lagi pada baseline, dengan 35,04 ms
  saat motor di z 119,23 dan kamera di z 116,00. Sampel kedua
  mencapai 40,18 ms jauh sebelum batas (motor z 108,02), menunjukkan
  perlambatan ini tidak terkunci pada posisi z 120. Pada dua frame
  maksimum itu trace tidak mencatat potongan chunk atau kompilasi
  pipeline; penyebab lonjakan belum terisolasi. Perubahan tahap ini
  mengurangi beban render, bukan perubahan logika streaming.
- [Log awal](preview/stabil-60/motor-sebelum-1.log) dan
  [log akhir](preview/stabil-60/motor-sesudah-1.log).
- Regresi headless lolos pada tiga koridor OSM tanpa celah atau hambatan,
  serta uji rem dan turun setelah motor dan mobil melintasi z 120 dengan
  cepat. Putaran kapsul 25,30 detik, y minimum −0,003 m. Pengecekan
  yang masih gagal di uji putaran lama adalah pagar selatan yang memang
  terbuka ke koridor OSM.

## Catatan arah pengembangan

- Misi antar paket (Tahap 7) ditunda dulu.
- Fokus saat ini adalah gameplay sandbox dan memperkuat feel petualangan serta eksplorasi kota sebelum masuk ke sistem misi.

## Atmosfer Bandung, cuaca menyeluruh & kehidupan kota OSM

- **Cuaca & hujan menyeluruh (`cuaca.gd`)**: memperbaiki kondisi area barat (`absf(p.x) > 3.2`) agar hujan visual aktif di seluruh Bandung (termasuk Alun-alun Bandung, Masjid Raya, Asia Afrika barat, dan Cikapundung), memperluas volume partikel (`amount = 640`, box `22×26 m`), dan menambah prediksi gerak/hadap kamera agar hujan tetap rapat saat berkendara cepat. Gang pertama tetap memakai emitter aslinya.
- **Identitas jalan Bandung (`peta/detail_osm.gd`, `peta/peta_osm.gd`)**: menambah ornamen bola batu trotoar khas Asia Afrika di koridor Asia Afrika–Alun-alun memakai batch `DetailGang` tanpa bayangan, serta 11 plang nama jalan/kawasan 3D Bandung dua sisi di `PetaOSM/PlangBandung` (dengan strip neon cyan dan jarak visibilitas 48 m, tanpa `OmniLight3D` atau collision).
- **Pejalan kaki & lalu lintas seluruh ruas OSM (`peta/kehidupan_osm.gd`, `peta/audio_braga.gd`)**:
  - Pool 18 pejalan kaki (5 `MultiMeshInstance3D` tanpa bayangan, payung otomatis tersembunyi saat hujan dimatikan, reaksi kaget saat didekati kendaraan/kurir berlari).
  - Pool 6 kendaraan visual ringan tanpa fisika (3 angkot trayek Bandung `01 CICAHEUM`, `02 DAGO`, `05 CIROYOM` dan 3 motor dengan pengendara & lampu depan/rem emissive) berjalan di lajur kiri jalan OSM, bersambung antar-segmen, dan melambat/berhenti otomatis jika kurir atau kendaraan pemain berada di depannya.
  - Nonaktif penuh (`0 ms`) saat kamera di dalam zona inti (`DETAIL.INTI` / Gang Awal).
  - `audio_braga.gd` menambahkan sumber mesin kendaraan OSM terdekat dan suara obrolan warga OSM di luar Jalan Braga inti.
- **Penanda kawasan dinamis (`komponen/minimap_hud.gd`)**: judul minimap mode setempat (`M`) kini mengikuti kawasan/jalan terdekat secara dinamis, disertai banner transisi kawasan di atas layar saat berpindah wilayah.

### Verifikasi & performa (Sedang 1920×1080, Forward+, RTX 3050 Laptop, hujan aktif)

- Uji headless (`--fixed-fps 60`) lolos `gagal=0`: `uji_bandung_hidup.gd` (`plang=11 warga=18 kend=6`), `uji_fasad_osm.gd` (87 chunk, 1298 gedung, 2335 muka, tetangga kembar=0), `uji_koridor_osm.gd` (Braga 275,3 m, Asia Afrika 467,9 m, Alun-alun 893,9 m), `uji_kendarai_osm.gd`, dan `uji_gameplay_osm.gd`.
- Lintasan motor dingin `z=108..155` melewati `z=120` (`profil_stutter_osm.gd`): `472` frame, `p95=10,38 ms`, `max=12,66 ms`, `0` frame >16,67 ms ([foto](preview/stutter/bandung-hidup-z120.jpg)).

| Titik ukur | FPS rata-rata | Rata-rata (ms) | p95 (ms) | Maks (ms) | Frame >16,67 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Gang awal (`awal`) | 71,1 | 14,06 | 16,01 | 20,50 | 6/214 |
| Lari gang (`gang_lari`) | 85,6 | 11,68 | 13,34 | 14,99 | 0/343 |
| Lintas Braga (`cyber_lintas`) | 89,0 | 11,24 | 12,62 | 13,81 | 0/356 |
| Braga utara (`utara`) | 92,2 | 10,84 | 11,66 | 12,37 | 0/277 |
| Braga selatan (`selatan`) | 83,2 | 12,02 | 14,31 | 17,20 | 2/250 |
| Taman Braga (`taman_braga`) | 89,9 | 11,12 | 13,81 | 15,85 | 0/270 |
| Jl. Asia Afrika (`asia_afrika`) | 110,2 | 9,08 | 9,76 | 16,87 | 1/331 |
| Alun-Alun Bandung (`alun_alun`) | 123,4 | 8,10 | 9,28 | 10,09 | 0/371 |

- Screenshot: [gang awal](preview/bandung-hidup/inti_awal.png), [Taman Braga](preview/bandung-hidup/taman_braga.png), [Jl. Asia Afrika](preview/bandung-hidup/asia_afrika.png), [Alun-Alun Bandung](preview/bandung-hidup/alun_alun.png).

## Dekorasi realistis Jalan Braga dan jalan utama Bandung

- **Trotoar Jalan Braga inti (`peta/chunk_jalan_braga.gd`)**: menambah `DekorasiKhasBraga` (3 lapak lukisan trotoar miring bersandar ke dinding dengan kanvas multi-warna, bollard besi cor hitam aksen emas sepanjang kerb di luar mulut gang kedua, tempat sampah pilah 3 warna Bandung, serta planter box bunga warna-warni; `cast_shadow = OFF`, `visibility_range_end = 36 m`, tanpa collision).
- **Perabot jalan realistis di ruas OSM (`peta/detail_osm.gd`)**:
  - Lampu PJU besi cor klasik heritage Bandung di jalan utama (`setengah >= 3,0 m`) serta kawasan Braga, Asia Afrika, dan Alun-Alun; jalan kecil tetap memakai lampu tiang biasa agar kontras kawasan terjaga.
  - Bola batu granit hitam berpinggiran kuningan di koridor Jalan Asia Afrika dan Alun-Alun.
  - Bollard klasik, lapak lukisan trotoar, dan meja-kursi kafe outdoor berlampu hangat di koridor Jalan Braga OSM.
  - Tempat sampah pilah 3 warna dan planter box bunga kota kembang di ruas utama. Semua memakai batch `DetailGang` tanpa bayangan.
- **Landmark ikonik Bandung (`peta/peta_osm.gd`, `PetaOSM/LandmarkBandung`)**:
  - `BenderaKAA` + `PlakatGedungMerdeka` (`GEDUNG MERDEKA • KAA 1955`): 6 tiang bendera peserta KAA di trotoar utara depan Gedung Merdeka.
  - `JPO_KutipanBandung`: jembatan penyeberangan melintang Jalan Asia Afrika bertuliskan *"DAN BANDUNG BAGIKU BUKAN CUMA MASALAH GEOGRAFIS"*.
  - `MenaraMasjidRaya_0` & `MenaraMasjidRaya_1`: menara kembar setinggi ~50 m berkubah emas di sisi barat Alun-Alun Bandung (`visibility_range_end = 420 m`).
  - `HalteTMB_AsiaAfrika` & `HalteTMB_Braga`: dua halte Trans Metro Bandung di tepi trotoar aman.
- **Verifikasi & performa (Sedang 1920×1080, Forward+, RTX 3050 Laptop, hujan aktif)**:
  - Uji headless lolos (`gagal=0`): `uji_bandung_hidup.gd` (`plang=11 warga=18 kend=6`), `uji_p6.gd` (trotoar barat/timur Braga `44,60/44,60 m` bebas hambatan), `uji_fasad_osm.gd`, `uji_koridor_osm.gd`, `uji_kendarai_osm.gd`, dan `uji_gameplay_osm.gd`.
  - Motor dingin melewati `z=120`: `455` frame, `p95=11,76 ms`, `max=16,22 ms`, `0` frame >16,67 ms ([foto](preview/stutter/bandung-dekor-z120.jpg)).

| Titik ukur | FPS rata-rata | Rata-rata (ms) | p95 (ms) | Maks (ms) | Frame >16,67 ms |
| --- | ---: | ---: | ---: | ---: | ---: |
| Gang awal (`awal`) | 77,5 | 12,91 | 14,50 | 20,49 | 1/233 |
| Etalase Braga (`cyber_toko`) | 91,1 | 10,97 | 12,48 | 13,09 | 0/274 |
| Lintas Braga (`cyber_lintas`) | 88,9 | 11,25 | 12,54 | 13,81 | 0/356 |
| Braga utara (`utara`) | 89,9 | 11,13 | 12,09 | 14,24 | 0/270 |
| Braga selatan (`selatan`) | 83,1 | 12,04 | 13,06 | 14,39 | 0/250 |
| Koridor Braga OSM (`braga_selatan`) | 106,3 | 9,41 | 10,59 | 11,34 | 0/319 |
| Depan Gedung Merdeka (`gedung_merdeka`) | 111,4 | 8,97 | 9,68 | 10,41 | 0/335 |
| JPO Asia Afrika (`jpo_asia_afrika`) | 115,3 | 8,67 | 9,48 | 10,00 | 0/346 |
| Alun-Alun / Masjid Raya (`alun_alun`) | 109,9 | 9,10 | 11,43 | 12,57 | 0/330 |

- Screenshot: [etalase Braga](preview/bandung-dekor/inti_cyber_toko.png), [Braga OSM](preview/bandung-dekor/braga_selatan.png), [Gedung Merdeka & KAA](preview/bandung-dekor/gedung_merdeka.png), [JPO Asia Afrika](preview/bandung-dekor/jpo_asia_afrika.png), [Alun-Alun & Masjid Raya](preview/bandung-dekor/alun_alun.png).

## Perapian posisi, orientasi, & proteksi ruang

- **Proteksi anti-tabrakan & orientasi (`peta/detail_osm.gd`)**:
  - Menambah `aman_ruang()` dan `benda_terpasang` untuk menjaga jarak antar-perabot jalan, pohon, lampu, tepi jalan, tapak gedung, serta `zona_larangan` global (plang jalan, Bendera KAA, JPO, Halte TMB, dan Plaza).
  - Membalik sandaran bangku ke sisi luar (`-0.22 * s_sign`) agar bangku menghadap ke jalan dengan kaki sejajar arah ruas.
  - Merapikan `meja_kafe()` dengan daun meja bundar (`tabung`) dan dua kursi bersandaran luar yang menghadap ke meja.
- **Validasi plang & zona larangan global (`peta/peta_osm.gd`)**: `titik_aman_plang()` memastikan seluruh 11 `PlangBandung` berada di luar poligon gedung dan badan jalan, lalu mendaftarkan plang, plaza, Bendera KAA, kaki JPO, Halte TMB, dan Menara Masjid Raya ke `zona_larangan_global`.
- **Kerapian Braga inti (`peta/chunk_jalan_braga.gd`, `peta/hidup_braga.gd`)**: merapikan posisi lapak lukisan, memberi jarak aman bollard dari lampu/bangku/pot/sampah/motor, dan hanya memunculkan lampu proyek kuning pagar selatan jika `PetaOSM` tidak aktif.
- **Verifikasi**: seluruh 6 uji headless lolos (`UJI_BANDUNG_HIDUP plang=11 warga=18 kend=6 benda=36 bentrok=0/0 gagal=0`); benchmark Sedang 1920×1080 mencatat `0` frame >16,67 ms di seluruh titik: `awal` 74,3 FPS (maks 15,48 ms), `cyber_toko` 87,4 FPS, `utara` 84,4 FPS, `selatan` 84,3 FPS, `braga_selatan` 100,5 FPS, `gedung_merdeka` 114,9 FPS, `jpo_asia_afrika` 110,9 FPS, dan `alun_alun` 129,9 FPS.
- Screenshot rapi: [Braga utara](preview/bandung-rapi/inti_utara.png), [Braga selatan](preview/bandung-rapi/inti_selatan.png), [Braga OSM](preview/bandung-rapi/braga_selatan.png), [Gedung Merdeka](preview/bandung-rapi/gedung_merdeka.png), [JPO Asia Afrika](preview/bandung-rapi/jpo_asia_afrika.png), [Alun-Alun](preview/bandung-rapi/alun_alun.png).

## Perombakan UI/HUD kompak & pemindahan kredit OSM

- **Bahasa desain HUD seragam (`kurir.gd`, `kualitas.gd`, `cuaca.gd`, `Cuaca.tscn`, `komponen/kendaraan_kendarai.gd`)**:
  - Menyeragamkan panel HUD (`Color("0a101dd2")` / `Color("0a101dcc")`, sudut 5 px, garis tepi 1 px + aksen kiri 2 px, margin tepi 18 px, font 11–13 px).
  - Merampingkan badge kiri atas (`BDG · 2077`), mengganti gaya tombol `H Hujan · Nyala/Mati` dengan `StyleBoxFlat` (menghapus kotak abu-abu bawaan), merapikan bar kontrol/FPS kanan bawah (`F3 Sedang · FPS · ms`), notifikasi `F6`, serta prompt kendaraan (`offset -86..-58`).
- **Minimap kompak & penghapusan sementara kredit OSM (`komponen/minimap_hud.gd`)**:
  - Memperkecil minimap menjadi `172×172` px (`skala = 0,56`) dengan strip header gelap, garis tepi tipis + 4 aksen sudut cyan, dan banner transisi kawasan yang lebih ramping (`12 px`).
  - Menghilangkan `AtribusiPeta` (`© OpenStreetMap contributors`) dari minimap untuk sementara; atribusi akan dipasang kembali di End Credit.
- **Verifikasi**: `uji_koridor_osm.gd` (memastikan `AtribusiPeta` tidak tampil di minimap), `uji_bandung_hidup.gd`, `uji_kendarai_osm.gd`, dan `uji_gameplay_osm.gd` lolos `gagal=0`. Benchmark Sedang 1920×1080: `awal` 80,3 FPS (0/242 >16,67 ms), `cyber_toko` 92,8 FPS, `selatan` 113,0 FPS, `braga_selatan` 116,3 FPS, `gedung_merdeka` 120,3 FPS, `jpo_asia_afrika` 130,8 FPS, dan `alun_alun` 142,6 FPS.
- Screenshot: [gang awal](preview/ui-kompak/inti_awal.png), [berkendara](preview/ui-kompak/inti_cyber_toko.png), [banner kawasan](preview/ui-kompak/inti_selatan.png), [JPO Asia Afrika](preview/ui-kompak/jpo_asia_afrika.png), [Alun-Alun](preview/ui-kompak/alun_alun.png).

## UI Cyberpunk (Theme Tunggal, Chamfer, Menu, & Pengaturan Skala)

- **Font Google Fonts OFL & kredit ([CREDITS.md](CREDITS.md))**: mengunduh `Rajdhani-Bold.ttf` (judul/angka), `Exo2-Regular.ttf` & `Exo2-SemiBold.ttf` (teks/dialog), berpasangan dengan `ShareTechMono-Regular.ttf` (data kecil), semuanya dicatat di `CREDITS.md`.
- **Theme tunggal & komponen chamfer (`ui/tema_cyber.gd`, `ui/tema_cyber.tres`, `ui/panel_chamfer.gd`, `ui/tombol_cyber.gd`)**:
  - Palet: latar hitam kebiruan 80% opak, aksen cyan `#00E5FF`, peringatan magenta `#FF2E93`, sorotan kuning `#FFD23F`, teks `#E8F6FF` dengan drop shadow agar terbaca di atas neon.
  - Panel chamfered dengan sudut terpotong, garis tepi 1–2 px, dan glow tipis.
- **HUD utama (`ui/hud_cyber.gd`)**:
  - Lokasi & waktu di kiri atas, minimap di kanan atas (`komponen/minimap_hud.gd`), kesehatan tersegmentasi di kiri bawah, speedometer besar di kanan bawah (tampil saat berkendara), dialog cyberpunk (`DialogCyber`), petunjuk tombol otomatis 5 detik saat awal/pertama berkendara atau toggle `F1`, serta overlay Debug (FPS/ms/draw/objek) tersembunyi default dan toggle lewat `F3` (pintasan preset grafis dipindah ke `F4`).
  - HUD lama di `kurir.gd` dan `cuaca.gd` disembunyikan agar tidak ganda; gameplay tidak berubah.
- **Menu Utama, Pause, & Pengaturan (`ui/menu_cyber.gd`)**:
  - Judul glitch halus (`BANDUNG 2077` / `JEDA // 2077`), tombol hover + navigasi keyboard dan mouse, serta pengaturan **Ukuran Teks** (`Kecil` 0,85× / `Sedang` 1,0× / `Besar` 1,20×), **Grafik**, **Efek Darah**, dan **Cuaca Hujan**.
- **Verifikasi & screenshot**: seluruh uji headless (`uji_ui_cyber.gd`, `uji_bandung_hidup.gd`, `uji_koridor_osm.gd`, `uji_kendarai_osm.gd`, `uji_gameplay_osm.gd`) lolos `gagal=0`; benchmark Sedang 1920×1080 mencatat `awal` 78,9 FPS dan `cyber_toko` 87,3 FPS.
- Screenshot: [menu utama](preview/ui-cyber/menu_utama.png), [pengaturan](preview/ui-cyber/menu_pengaturan.png), [HUD jalan](preview/ui-cyber/hud_jalan.png), [HUD berkendara + debug F3 + F1](preview/ui-cyber/hud_berkendara_debug.png), [dialog cyberpunk](preview/ui-cyber/dialog_cyber.png).

## Tipografi 3D Gedung & Papan Nama Realistis

- **Font baru OFL ([CREDITS.md](CREDITS.md))**: menambahkan `Marcellus-Regular.ttf` (serif prasasti/kolonial untuk mahkota & plakat Art Deco) dan `BebasNeue-Regular.ttf` (papan nama toko, gerbang, halte, dan plang).
- **Huruf timbul 3D (`bentuk.gd`)**: menambah `huruf_timbul()` berbasis `TextMesh` ter-cache (`curve_step = 1.8`, tanpa bayangan) serta `paint_pbr()` untuk material logam/perunggu, sekaligus mempertahankan integrasi `update_palette()` pada huruf neon. `words()` diberi `TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC` agar `Label3D` tetap tajam di sudut miring.
- **Penerapan di gedung & jalan (`komponen/gedung_art_deco.gd`, `komponen/etalase.gd`, `komponen/toko.gd`, `komponen/papan_neon.gd`, `komponen/papan_reklame.gd`, `komponen/rolling_door.gd`, `komponen/gerbang.gd`, `komponen/halte.gd`, `peta/peta_osm.gd`)**:
  - Nama dan tahun mahkota `GedungArtDeco`, `PlakatGedungMerdeka`, dan `JPO_KutipanBandung` memakai `TextMesh` berbahan perunggu/kuningan atau pendaran lembut.
  - Papan nama `Etalase`, `Toko`, `PapanReklame`, `PapanNeon`, `Gerbang`, dan `Halte` memakai huruf timbul 3D plus lis bingkai logam tipis atas/bawah.
  - Cat nama di `RollingDoor` (`BUBUT CIKAPUNDUNG`) dan plang jalan `PetaOSM` memakai `shaded = true` serta menerima sorot lampu agar menyatu dengan pencahayaan malam.
- **Verifikasi & performa (Sedang 1920×1080, RTX 3050 Laptop)**:
  - Uji headless (`uji_ui_cyber.gd`, `uji_bandung_hidup.gd`, `uji_koridor_osm.gd`, `uji_kendarai_osm.gd`, `uji_gameplay_osm.gd`) lolos `gagal=0` dengan 0 error `TextMesh`.
  - Benchmark Sedang 1920×1080: `awal` 79,1 FPS (maks 14,68 ms, `0/238` >16,67 ms; ulangan berturut 77,0 & 71,8 FPS) dan `cyber_toko` 89,5 FPS (`0/269` >16,67 ms; ulangan kedua 82,2 FPS, `1/247` >16,67 ms).
- Screenshot: [gang bengkel & neon](preview/tipografi-gedung/gang_bengkel_neon.png), [etalase Braga miring](preview/tipografi-gedung/braga_etalase_miring.png), [mahkota gedung Art Deco](preview/tipografi-gedung/braga_mahkota_gedung.png).

## Penggantian seluruh audio — siap didengar user (15 Desember 2026)

- Seluruh 17 file audio aktif diganti aset CC0: hujan beton, kota cyberpunk,
  radio lo-fi, gumaman restoran, penggorengan, motor listrik, langkah beton,
  klakson, penutup kendaraan, ban bergesek, benturan dan pecahan. Dua varian
  langkah tambahan menjadikan 19 file. Runtime tetap luring, total OGG 2,55 MB.
- Sumber: Kenney Impact Sounds, BigSoundBank, OpenGameArt (TinyWorlds,
  cinameng, YCbCr, rubberduck). Lisensi, adaptasi foley, sumber asli dan
  SHA-256 dicatat di MATERIAL.md, CREDITS.md dan assets/audio/SUMBER.json.
- Hujan/kota stereo; sumber 3D mono 44,1 kHz. Crossfade loop, trim transien,
  normalisasi RMS/peak, empat variasi langkah, dan fase loop acak. Hujan dan
  langkah lebih terbaca; musik radio direndahkan. Radio gang memakai pitch
  asli musik. Tidak mengubah karakter, kontrol, collision atau pencahayaan.
- `uji_audio_cc0.gd`: 19 stream termuat dan diputar, durasi impor sesuai,
  hujan aktif/mati, kota tetap aktif, langkah sekali putar dan diam saat
  mengemudi; gagal=0. Pemeriksaan FFmpeg: seluruh file valid, tidak clipping.
- Sedang 1920×1080 RTX 3050, kamera/titik ukur skrip yang sama:
  gang awal 79,4 → 76,7 FPS (12,59 → 13,04 ms); etalase 92,4 → 91,0 FPS
  (10,83 → 10,99 ms). Satu dari 230 frame gang melewati 16,67 ms (maks
  28,31 ms); etalase nol dari 274. Angka ini sampel singkat, bukan jaminan
  semua frame ≥60 FPS; pengaruh audio tidak terisolasi dari variasi GPU/scene.
- Screenshot dan log: preview/audio-baru/sebelum_* dan sesudah_*.
  Contoh audio 42 detik: preview/audio-baru/contoh-audio.ogg, berupa montase
  aset dengan lapisan hujan/kota, bukan rekaman gameplay. Urutan: 0 dtk hujan/
  kota, 8 radio, 15 masak/keramaian, 25 langkah, 29 kendaraan/SFX, 37 pecahan.
- Batas: obrolan rekaman Prancis dipakai pelan sebagai gumaman, bukan dialog
  Indonesia; penutup kap diadaptasi untuk pintu mobil dan batu pecah untuk
  pot terakota. Kualitas rasa audio perlu dinilai user langsung. Tidak ada
  commit/push. Berhenti pada tahap audio untuk review.

## Koreksi mix dan klakson tahan — siap dicek

- Review pengguna: hujan menutupi mesin dan klakson mengulang bunyi pendek.
  Hujan kini −8 dB dari mix sebelumnya, mesin kendaraan pemain +6 dB dan
  mesin lalu lintas/OSM +5 dB. Batas volume lalu lintas melaju tetap dibatasi.
- Klakson F / B gamepad memakai pemutar sendiri dengan nada stabil dari
  rekaman CC0 yang sama. Loop body 0,215 detik dengan crossfade 25 ms,
  tanpa jeda/beep ulang. Lepas tombol meredam dalam sekitar 65 ms; turun
  kendaraan menghentikannya. Efek rem/benturan tetap dapat berbunyi bersamaan.
- Uji `preview/.uji-malam/uji_klakson_tahan.gd`: mobil dan motor ditahan
  1,5 detik, dilepas, ditekan lagi, dibunyikan bersamaan dengan benturan,
  serta berhenti setelah turun; gagal=0. Uji 19 aset audio juga gagal=0.
  Uji input harus memanggil flush_buffered_events setelah event sintetis.
- Analisis klakson: setiap jendela 10 ms pada berkas terdengar kontinu
  secara sinyal (RMS 0,186–0,241), peak 0,519, tanpa sampel clipping.
- Sedang 1080p: gang 78,5 → 112,1 FPS (12,75 → 8,92 ms), sudut motor
  84,9 → 105,9 FPS (11,78 → 9,44 ms). Ini pengukuran singkat dua peluncuran;
  jumlah objek render berbeda sehingga tidak membuktikan peningkatan performa
  akibat audio. Sesudah: gang dua frame >16,67 ms, maks 19,10 ms; motor nol,
  maks 13,37 ms. Tidak ada perubahan geometri atau kualitas grafis pada tahap ini.
- Log dan screenshot: `preview/audio-koreksi/`. Perubahan belum di-commit
  atau di-push. Berhenti pada koreksi audio untuk didengar pengguna.

## Mesin motor, mobil, dan angkot berbeda — siap didengar

- Mix hujan/mesin dan klakson tahap sebelumnya disetujui pengguna.
- Enam loop baru dari tiga sumber CC0 elektronik: mobil alphatone (Electronic
  Engine Idle 1), motor faxcorp (Charge), angkot YCbCr (Generator). Bukan
  simulasi rekaman kendaraan nyata. Sumber, hash, pengolahan dan lisensi ada
  di MATERIAL.md, CREDITS.md dan assets/audio/SUMBER.json.
- `komponen/suara_mesin.gd` dipakai bersama untuk kendaraan pemain/bajakan,
  lalu lintas Braga, serta sumber terdekat OSM. Satu lapis idle dan satu
  beban dicampur menurut gas/laju dengan perubahan pitch bertahap. Saat
  lepas gas, beban turun tetapi dengung gulir mengikuti laju. Bobot amplitudo
  berjumlah satu; kedua pemutar berhenti di luar jangkauan/ketika parkir.
- Hujan tetap −25,5/−23 dB; mesin pemain tetap −12 sampai −6 dB; batas level
  lalu lintas tetap. Source kendaraan.ogg lama tidak dirujuk runtime lagi.
  Input kemudi, gas/rem, collision dan pencahayaan tidak berubah.
- Uji profil: tiga sumber berbeda, idle/gas/meluncur, pitch halus, batas
  level gabungan, stop kedua lapis, profil pemain/Braga/OSM; gagal=0.
  Uji 25 aset audio dan regresi klakson tahan gagal=0. Regresi pengendaraan:
  motor 28,9 m dan mobil 34,8 m, roda menapak, rem sebelum turun dan kamera
  kembali ke kurir; gagal=0. Tes menunggu thread audio selesai sebelum quit.
- Sedang 1920×1080 RTX 3050: gang 78,7 → 86,0 FPS (12,70 → 11,63 ms),
  sudut motor 87,5 → 105,9 FPS (11,43 → 9,45 ms). Sesudah p95 gang 12,49 ms,
  motor 11,45 ms; nol frame >16,67 ms pada kedua sampel tiga detik. Pengujian
  singkat, jumlah objek render berbeda dan kondisi GPU tidak diisolasi:
  angka ini tidak membuktikan peningkatan FPS akibat perubahan audio.
- Log/screenshot ada di preview/mesin-berbeda. Contoh audio diambil langsung
  dari modul Godot pada jarak 2 m: mobil.wav, motor.wav, angkot.wav, masing-
  masing tujuh detik (diam 0–2, gas 2–5, lepas gas 5–7). Gabungan:
  perbandingan-mesin.ogg, urutan mobil → motor → angkot. Ini demo modul
  tanpa suara hujan/kota, bukan rekaman berkendara di peta.
- Analisis keenam file: RMS −18,98 sampai −20,43 dBFS, tanpa clipping atau
  jeda senyap. Rekaman pemutar juga diperiksa peak <1. Rasa suara tetap
  memerlukan telinga pengguna. Tidak commit/push; berhenti untuk review.

## Suara IENBA dan desain kendaraan versi 2 — siap dicek

- Pengguna memilih Electric Scooter oleh IENBA (CC0), lalu meminta desain
  motor/mobil diperbaiki dengan daftar kendaraan Cyberpunk 2077 GamesAtlas
  sebagai referensi. Model baru orisinal proyek; tidak mengambil aset game itu.
- Dua loop motor memakai rekaman asli detik 3,0–6,2 dari IENBA, bukan bagian
  olahan sci-fi paruh kedua. Hasil loop 3 detik, crossfade 0,2 detik; parameter
  gas/laju, level mesin, hujan, dan klakson tetap. Sumber dan SHA-256 diperbarui
  pada assets/audio/SUMBER.json; lisensi dan kredit pada MATERIAL.md/CREDITS.md.
- Mobil menjadi coupe bersudut dengan lengkung roda, kabin/kaca menyempit,
  fender berlapis, rumah lampu, side skirt, gagang pintu dan spoiler. Motor
  menjadi streetfighter dengan fairing, baterai, rangka, swingarm, suspensi,
  dan spion. Roda memakai ban gelap dan pelek logam, tanpa cakram neon besar.
- Pembangun Blender: assets/vehicles/buat_kendaraan.py memanggil
  desain_kendaraan_v2.py. GLB: 7 mesh tetap, 13 material, 13.220 segitiga
  (sebelum 5.764), 487 KB. Nama/pivot pintu, grip, poros stang, dan titik roda
  mengikuti rig lama. Bodi angkot tetap, pelek shared ikut baru. Tidak mengubah
  collision, massa, kemudi, animasi karakter, atau lampu runtime.
- Regresi pengendaraan motor/mobil: naik, berjalan, rem, turun, kontak roda
  dan kamera kembali; gagal=0. Uji gameplay kerusakan tingkat 1–3, material
  kaca/lampu, pool pecahan, dan darah; gagal=0. Uji 25 aset audio gagal=0.
  Analisis suara motor: RMS sekitar −19 dBFS, tanpa clipping/jeda senyap.
- Sedang 1920×1080 RTX 3050, sampel kamera tetap 3 detik: gang 78,2 → 100,0 FPS
  (12,79 → 10,00 ms); sudut motor 88,0 → 112,2 FPS (11,37 → 8,91 ms).
  Sesudah p95 12,02/10,83 ms; maksimum 13,40/15,10 ms, nol frame >16,67 ms.
  Perbedaan GPU/simulasi/jumlah objek tidak diisolasi, jadi angka ini hanya
  memastikan target pada dua sampel, bukan bukti peningkatan FPS akibat model.
- Preview studio depan/belakang dan foto di game: preview/kendaraan-v2/.
  Studio memakai pencahayaan/bayangan khusus agar bentuk terbaca, sedangkan
  game_MotorBraga.png dan game_MobilBraga.png memakai dunia asli.
  Audio modul motor yang terpasang: preview/kendaraan-v2/motor_ienba.wav
  (diam 0–2 dtk, gas 2–5, lepas gas 5–7; tanpa hujan/kota).
- Blender mencatat cache ekstensi tidak dapat ditulis dan peringatan use_nodes
  akan dihapus di Blender 6; ekspor GLB dan impor Godot berhasil. Uji kendarai
  lama kadang mencatat resource audio masih dipakai saat shutdown; tidak ada
  kegagalan uji gameplay. Belum commit/push. Berhenti untuk review pengguna.

## AFK tahap 1 — pose motor dan naik/turun

Pengguna mengizinkan seluruh pekerjaan yang diusulkan berjalan bertahap tanpa
berhenti untuk persetujuan, lalu AFK. Tidak ada izin commit/push.

- Posisi duduk dipindah ke jok; kedua kaki memakai IK dua ruas ke pijakan,
  lutut mengarah keluar fairing. Telapak tangan diarahkan ke bar, jari index
  ditekuk pada rig yang tersedia. Bahu mengikuti belokan dan tubuh bergeser
  kecil di atas jok supaya tangan tidak terlepas saat stang berputar.
- Transisi prosedural 0,90 s naik / 0,82 s turun mendekat lewat sisi motor,
  lalu kaki seberang diayunkan melalui belakang jok. Karakter GLB asli dan
  kontrol berjalan tidak diubah. Cache indeks tulang ditambahkan.
- Uji pose dengan stang 0 dan ±0,65 rad: galat pergelangan netral <0,01 mm,
  terburuk 6,1 mm; kaki pada target <8 mm, lutut tidak menyilang. Uji turun
  mengembalikan collision/AnimationTree/kontrol, lalu dapat naik lagi; gagal=0.
  Uji pengendaraan motor dan mobil lama diperpanjang menunggu transisi baru;
  bergerak, rem, turun dan kamera kembali lolos.
- FPS Sedang 1080p: gang 76,4 → 77,4 (13,08 → 12,92 ms), sudut motor
  84,2 → 84,5 (11,88 → 11,83 ms). Ini sampel kamera tetap, bukan uji seluruh
  suhu/rute. Screenshot, pose log dan fase naik ada di preview/pose-pengendara.
- Lanjut tahap 2 interior mobil sesuai izin AFK pengguna. Animasi merupakan
  pose/IK prosedural, bukan klip mocap baru. Uji lama sesekali mencatat resource
  audio masih dipakai ketika shutdown; tidak ada kegagalan logika pengendaraan.

## AFK tahap 2 — interior mobil (selesai)

- Dua jok dengan sandaran kepala, lantai kabin, konsol, pedal, dashboard,
  ventilasi, layar instrumen, panel dalam pintu dan setir berporos terpisah
  dibangun dari geometri asli proyek. Bodi tengah dilubangi untuk kabin dan
  bukaan pintu; panel dalam mengikuti pintu yang sudah dapat dibuka.
- Kaca mobil transparan alpha 0,38 dengan depth pre-pass. Setir mengikuti
  steering kendaraan. Interior/setir memakai visibility range 24 m, tanpa
  lampu dinamis/tekstur tambahan. GLB 9 mesh, 16.600 segitiga, 13 slot material;
  tujuh nama mesh/pivot lama tetap tersedia. Generator/impor dan Python AST
  berhasil. MATERIAL.md, PENCAHAYAAN.md dan AGENTS.md diperbarui.
- Uji interior `uji_interior_mobil.gd`: dua mesh berkaca transparan, interior
  tersedia, setir bergerak dan kembali ke tengah; gagal=0. Screenshot kondisi
  tertutup, pintu terbuka, dan dashboard ada di preview/interior-mobil.
- Pengemudi mobil masih disembunyikan saat berkendara seperti sebelumnya;
  tahap ini menambah interior dan gerak setir, bukan pose karakter mobil atau
  kamera kokpit baru. Pose motor tetap prosedural pada rig yang sudah ada.

### Verifikasi akhir kedua tahap

- `uji_pose_pengendara.gd` dengan `--prefix=sesudah`: tangan mengikuti grip
  pada stang 0 / ±0,65 rad, kaki di pijakan, lutut di luar bodi, kontrol pulih
  setelah turun dan dapat naik lagi. Foto termasuk tiga fase ayunan kaki.
  Log akhir: preview/pose-pengendara/sesudah.log.
- `uji_kendarai_osm.gd` (render, Sedang, 1920×1080, RTX 3050 Laptop): motor
  110,6 FPS, p95 10,82 ms, maksimum 14,26 ms; mobil 113,3 FPS, p95 10,09 ms,
  maksimum 11,59 ms. Bergerak 30,0 / 36,2 m dengan roda menyentuh jalan;
  naik, rem sebelum turun, kamera kembali dan posisi turun lolos, gagal=0.
  Foto dan log: preview/interior-mobil/berkendara dan berkendara.log.
- Kamera tetap setelah interior, sampel 3 s: awal 75,6 FPS / 13,23 ms,
  p95 14,89 ms; cyber_toko 92,5 FPS / 10,81 ms; sudut motor 89,6 FPS /
  11,16 ms. Rerata semua titik di atas 60 FPS, tetapi ada 2 frame awal
  >16,67 ms (maksimum 19,34 ms) dan 1 frame sudut motor 40,35 ms. Ini bukan
  jaminan setiap frame/rute/suhu selalu 60 FPS. Data di interior-mobil/fps.log.
- `uji_gameplay_osm.gd` headless: sentuhan ringan, kerusakan tingkat 1–3,
  asap/lampu rusak mobil dan motor, pot/peti serta pengembalian pool lolos,
  gagal=0. `git diff --check` lolos (Git mengingatkan konversi LF ke CRLF).
- Batas lingkungan uji: Godot kadang gagal menulis cache shader
  (`_save_to_cache`, f.is_null) dan log user:// di lingkungan ini; render dan
  uji tetap selesai. Uji gameplay lama masih mencatat resource/ObjectDB saat
  keluar. Tidak ada parse error atau kegagalan assertion pada hasil akhir.
- Kedua tahap AFK selesai tanpa commit/push. Audio IENBA, mix hujan dan
  klakson tahan tetap memakai hasil yang telah disetujui pengguna.

## Shooter RPG Tahap 1 — Fondasi Tembak, Bidik, Dash & HUD (siap dicek)

- Modul baru `komponen/sistem_tembak.gd` terpasang pada `Kurir`: pistol cyber
  **KUJANG-9** (model orisinal dengan slide blowback, magasin bergerak, dan
  strip emisi cyan), kamera Over-the-Shoulder saat membidik (Klik Kanan / LT),
  tembak semi-otomatis (Klik Kiri / RT), reload bertahap (`R` / X, reset posisi
  dipindah ke `F8`), dan Dash (`C` atau `Ctrl` / B gamepad).
- Animasi upper-body prosedural/IK di atas rig Mixamo `heroine_game.glb`
  (membidik dua tangan, hentakan recoil, tangan kiri meraih magasin saat reload),
  efek pool (muzzle flash + lampu sesaat tanpa bayangan, 6 tracer, 6 percikan
  impak), dan 7 audio DSP prosedural orisinal (`AudioStreamWAV` offline).
- `ui/hud_cyber.gd` menambah **Crosshair dinamis** (bloom + busur progres
  reload + hitmarker) dan **PanelSenjata** di kanan bawah (nama senjata, tier,
  peluru/cadangan, bar segmen, serta bar cooldown Dash; otomatis bergantian
  dengan speedometer saat mengemudi).
- Uji otomatis `preview/.uji-malam/uji_shooter_tahap1.gd` pada Godot 4.8
  Forward+, preset Sedang, 1920×1080 (RTX 3050 Laptop): `UJI_SHOOTER_TAHAP1
  gagal=0`.
- FPS rata-rata 3 detik (Sedang 1080p): awal gang **76,1 FPS** (13,14 ms, p95
  15,71 ms); saat membidik **83,9 FPS** (11,91 ms, p95 13,20 ms).
- Screenshot verifikasi: `preview/shooter-tahap-1/` (`bidik.png`, `tembak.png`,
  `reload.png`, `samping_pose.png`). Belum commit/push; berhenti untuk review
  pengguna sebelum lanjut Tahap 2 (Musuh, HP & Damage Juice).

## Shooter RPG Tahap 2 — Musuh Geng Cyber, Drone, HP & Damage Juice (siap dicek)

- Modul musuh `komponen/musuh_cyber.gd` dengan 3 arketipe: **Geng Penembak**
  (HP 75, strafe + proyektil plasma merah), **Geng Rusher** (HP 65, kejar cepat +
  serangan jarak dekat baton neon), dan **Drone Keamanan** (HP 55, terbang orbit +
  proyektil). Semuanya mendukung **headshot/crit 1,75×**, *hit-flash*, *stagger*,
  *telegraph* serangan singkat (memberi jendela Dash), health bar 3D, animasi
  tumbang, dan sinyal `tumbang` siap untuk loot drop Tahap 3.
- `kurir.gd` dan `ui/hud_cyber.gd` menambah HP pemain (`100`), kekebalan singkat
  (*i-frame*) saat Dash, **Medkit (`V` / D-Pad Kanan, +45 HP, stok awal x2)**,
  kilas layar merah/hijau, *floating damage numbers* (`CRIT!` emas), hitmarker
  audio & visual X, serta respawn aman di Gang Braga saat HP habis.
- `komponen/zona_konflik_braga.gd` dipasang pada `Braga.tscn` di koridor Jalan
  Braga (2 Penembak, 1 Rusher, 1 Drone) agar Gang Braga awal tetap aman.
- Uji otomatis `preview/.uji-malam/uji_combat_tahap2.gd` pada Godot 4.8
  Forward+, preset Sedang, 1920×1080 (RTX 3050 Laptop): `UJI_COMBAT_TAHAP2
  gagal=0`.
- FPS rata-rata (Sedang 1080p): awal gang **74,2 FPS** (13,47 ms) · zona konflik
  Braga **83,2 FPS** (12,02 ms).
- Screenshot verifikasi: `preview/combat-tahap-2/skuad_braga.png` dan
  `tembak_crit.png`. Belum commit/push; berhenti untuk review pengguna sebelum
  Tahap 3 (Sistem Loot RPG, Inventori & Auto-Save).

### Catatan Sumber Audio Senjata (15 Desember 2026)

- Rujukan utama tambahan untuk SFX senjata (pistol, SMG, shotgun, reload,
  mekanik): `https://github.com/buddingmonkey/FreeFirearmsSFXLibrary` (CC0,
  dapat diambil per berkas untuk Tahap 3 dan seterusnya).
- Rujukan utama SFX UI, *hitmarker*, *loot chime*, sci-fi, impact & RPG:
  `https://kenney.nl/assets/category:Audio` (CC0).
- Rujukan tambahan soundboard SFX: `https://www.lotsofsounds.com/soundboard`
  (pastikan cek lisensi sebelum dipakai untuk rilis komersial).
- Rujukan tambahan koleksi SFX: `https://3dvalley.com/sound-effects`
  (cek lisensi per berkas sebelum dipakai untuk rilis komersial).

## Shooter RPG Tahap 3 — Sistem Loot 4 Tier, 3 Tipe Senjata, Cyberware, Inventori & Auto-Save (siap dicek)

- `komponen/data_rpg.gd` mengelola **4 tier rarity** (Umum Hijau, Langka Biru,
  Epik Ungu, Legendaris Emas), **3 jenis senjata** (`PISTOL` KUJANG-9 semi-auto,
  `SMG` SIKU-45 full-auto, `SHOTGUN` BEDIL-12 6 pelet menyebar) beserta elemen
  **EMP** (+45% damage & stun ke Drone) dan **API** (damage bakar 3 tick),
  **3 slot Cyberware pasif** (`OPTIK` Crit, `RANGKA` HP Maks, `KAKI` Lari),
  Kredit, **Tas Misi**, **Stash Aman**, serta auto-save `user://save_rpg.json`.
- `komponen/loot_dunia.gd` menampilkan loot 3D hasil musuh tumbang dengan
  animasi *pop arc*, **pilar cahaya vertikal rarity** (tanpa lampu dinamis),
  label nama saat dekat, auto-pickup, notifikasi toast HUD, dan chime berbeda
  untuk Umum/Langka vs Epik/Legendaris.
- Audio baru CC0 di `assets/audio/senjata/`: `smg_tembak.ogg` (PPSh),
  `shotgun_tembak.ogg` (Mossberg, dari `FreeFirearmsSFXLibrary`), serta
  `loot_drop.ogg`, `loot_epik.ogg`, dan `loot_ambil.ogg` (dicatat di
  `assets/audio/SUMBER.json`).
- `ui/inventori_cyber.gd` (buka dengan `Tab` atau `I`) menampilkan Senjata &
  Cyberware terpasang, Statistik, Kredit, Tas Misi, tombol Simpan ke Stash, dan
  Stash Aman.
- Uji otomatis `preview/.uji-malam/uji_loot_rpg_tahap3.gd` pada Godot 4.8
  Forward+, preset Sedang, 1920×1080 (RTX 3050 Laptop): `UJI_LOOT_RPG_TAHAP3
  gagal=0`.
- FPS rata-rata dengan 4 pilar loot aktif di Braga: **82,3 FPS** (12,15 ms,
  p95 16,15 ms).
- Screenshot verifikasi: `preview/loot-tahap-3/loot_pilar.png` dan
  `inventori.png`. Belum commit/push; berhenti untuk review pengguna sebelum
  Tahap 4 (Loop Gig, Fixer di Gang Braga & Ekstraksi).

## Shooter RPG Tahap 4 — Loop Gig, Terminal Fixer, Bos Elite & Ekstraksi (selesai, siap dicek)

- `komponen/sistem_gig.gd` + `ui/fixer_cyber.gd`: Terminal Fixer **Kang Raka**
  di Gang Braga (`Tekan E`), 3 kontrak Gig (Braga Utara +350, Braga Selatan
  +500, Simpang Cikapundung +750) masing-masing dengan **Bos Elite** (HP 185,
  skala 1,22×, jaminan drop Epik/Legendaris), serta Toko Suplai (Medkit 120,
  Amunisi 60, Peti Epik/Legendaris 450).
- `ui/hud_cyber.gd` menambah **PanelMisi** kiri atas + jarak real-time;
  `komponen/minimap_hud.gd` menambah penanda tujuan berkedip di minimap;
  `ui/inventori_cyber.gd` + `komponen/data_rpg.gd` menambah tombol **JUAL**
  pada kartu item (`+50 / +120 / +260 / +550 KREDIT`).
- Mekanik **Ekstraksi** otomatis saat kembali ke Pos Aman Gang Braga (pilar
  hijau menyala saat membawa Tas Misi), dan penalti mati di `kurir.gd`
  menghanguskan isi Tas Misi sementara Equip & Stash tetap aman.
- Seluruh 4 uji otomatis (`uji_shooter_tahap1.gd`, `uji_combat_tahap2.gd`,
  `uji_loot_rpg_tahap3.gd`, `uji_gig_ekstraksi_tahap4.gd`) lolos **`gagal=0`**.
- FPS Sedang 1920×1080 (RTX 3050 Laptop): Gang Fixer **72,0 FPS** (13,88 ms),
  Tempur Gig + Bos **81,1 FPS** (12,33 ms).
- Ringkasan lengkap & keputusan opsional dicatat di `CATATAN_MALAM.md`.
  Screenshot di `preview/gig-tahap-4/`. Belum commit/push.
