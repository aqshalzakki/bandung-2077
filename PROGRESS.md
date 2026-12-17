# Progres — Bandung 2077

**Status Terkini (16 Desember 2026):** Overhaul Grafik Tahap 1–4, perapihan `karakter/` lama, shader bodi kendaraan (`bodi_kendaraan.gdshader`), upgrade geometri & material NPC (`npc_warga.glb` + `npc_warga.gdshader`), uji regresi, dekorasi penuh `ChunkGangKedua` & `ChunkSimpang`, Layar Kredit & Lisensi di menu, serta **Pemilih Karakter MC (Female / Male)** + penggantian nama node `Kurir` → `MC` telah selesai (≥ 60 FPS pada preset *Sedang* `1920×1080`). Riwayat progres lama diarsipkan utuh di [`docs/arsip/PROGRESS_ARSIP_2026-12.md`](docs/arsip/PROGRESS_ARSIP_2026-12.md).

## Pemilih Karakter MC (Female / Male) & Rename Node Kurir → MC (siap dicek) — 16 Desember 2026

- **Aset Karakter Male (`assets/characters/neon_sentinel_game.glb`)**: dirakit via `assets/characters/neon_sentinel/bangun_neon_sentinel.py` dari Meshy + 6 animasi Mixamo (`idle`, `walk`, `run`, `crouch_idle`, `crouch_walk`, `lompat_awal/udara/mendarat`, tekstur PBR 1K).
- **Pilih Karakter (`kualitas.gd`, `kurir.gd`, `ui/menu_cyber.gd`, `komponen/sistem_tembak.gd`, `komponen/kendaraan_kendarai.gd`)**: menambahkan pilihan `KARAKTER` (**Female** / **Male**) di Menu Utama & Pengaturan yang tersimpan di `user://preferensi.cfg` (atau `--karakter=male|female`), dengan re-bind otomatis `Skeleton3D`, pistol, dan kendaraan.
- **Rename Node `Kurir` → `MC`**: node pemain di `Braga.tscn`, `UjiDestructible.tscn`, dan seluruh referensi skrip aktif serta uji diperbarui menjadi `MC`.
- **Verifikasi**: 4 uji regresi (`uji_ui_cyber`, `uji_regresi_shooter_senyap`, `uji_combat_tahap2`, `uji_gameplay_osm`) lolos `gagal=0`, `EXIT=0`; FPS MC Male Sedang 1080p: `awal` `67,7 FPS` (`14,76 ms`), `cyber_toko` `68,0 FPS` (`14,72 ms`). Screenshot: `preview/pilih-karakter/{menu_pilih_karakter,mc_female,mc_male}.png`.

## Layar Kredit & Lisensi Aset di Menu (siap dicek) — 16 Desember 2026

- **`ui/menu_cyber.gd`**: menambahkan `ModeMenu.KREDIT`, tombol `▸ KREDIT & LISENSI` pada Menu Utama & Menu Pause, serta `PanelKredit` (`ScrollContainer` + tombol `◂ KEMBALI` & dukungan `Esc`) yang menampilkan atribusi Godot 4.8, Meshy 6 Lite (CC BY 4.0), Poly Haven & trotoar (CC0 1.0), OpenStreetMap (ODbL), Audio CC0 1.0, dan Google Fonts (SIL OFL 1.1).
- **Verifikasi**: `preview/.uji-malam/uji_ui_cyber.gd` lolos `gagal=0`, `EXIT=0`; screenshot di `preview/menu-kredit/layar_kredit.png`.

## Dekorasi Penuh ChunkSimpang Standar Gang Braga (siap dicek) — 16 Desember 2026

- **Dekorasi `peta/chunk_simpang.gd`**:
  - Kanopi bergaris + strip neon sepanjang fasad selatan kanan (`x = 2.8..11.8`) dan kiri (`x = -6.8..-2.8`) di `z = -15.08`, jendela atas `interior.gdshader` + kusen/ambang, pintu & rolling door, meteran, AC, tempat sampah/peti/pot ber-collision di tepi dinding, serta 2 lapis kabel gantung + bohlam hangat menyeberangi mulut gang.
  - `PapanNeon` (`"CIKAPUNDUNG"`, `"PASAR 24J"`), `PapanReklame` (`"WARUNG MALAM • 77"`), `Motor` parkir (`D 2077 CKP`), dan `Uap` saluran ventilasi.
- **Performa & Visual (`ukur_malam.gd`, Sedang 1920×1080, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 65,7 / 15,23 (15,95 / 16,79) | 65,3 / 15,32 (16,29 / 17,34) | 1116 / 2579 → 1144 / 2662 |
  | `cyber_toko` | 65,6 / 15,25 (16,39 / 25,04) | 65,5 / 15,28 (16,40 / 17,97) | 952 / 2166 → 964 / 2185 |
  | `warga` | 69,5 / 14,40 (15,56 / 17,30) | 68,6 / 14,57 (15,74 / 16,23) | 838 / 1967 → 867 / 2016 |
  | `kendaraan` | 61,9 / 16,15 (17,03 / 17,99) | 61,0 / 16,39 (17,21 / 17,86) | 1354 / 2929 → 1358 / 2933 |

- Nol error di `preview/dekor-simpang/sesudah.log` & `foto_sesudah.log`. Kolase: `preview/dekor-simpang/banding_before_after.png`.

## Dekorasi Penuh ChunkGangKedua Standar Gang Braga (siap dicek) — 16 Desember 2026

- **Dekorasi `peta/chunk_gang_kedua.gd`**:
  - Kanopi bergaris + strip neon sepanjang dinding utara (`z = 15.08`) dan selatan (`z = 19.42`), jendela atas `interior.gdshader`, pintu & rolling door, meteran, AC, tempat sampah/peti/pot ber-collision di tepi dinding, serta 2 lapis kabel gantung + bohlam hangat.
  - `PapanNeon` (`"KOPI 24J"`, `"SERVIS"`), `PapanReklame` (`"GANG SELATAN • 2077"`), `Motor` parkir (`D 2077 BDG`), dan `Uap` saluran ventilasi.
- **Performa & Visual (`ukur_malam.gd`, Sedang 1920×1080, RTX 3050 Laptop, `--kamera-tetap`)**:

  | Titik | BEFORE FPS / ms (p95 / max) | AFTER FPS / ms (p95 / max) | Draw / Objek (BEFORE → AFTER) |
  |---|---:|---:|---|
  | `awal` | 65,9 / 15,18 (16,18 / 17,83) | 65,4 / 15,28 (16,41 / 16,85) | 1116 / 2579 → 1116 / 2579 |
  | `cyber_toko` | 66,1 / 15,13 (16,44 / 17,34) | 65,6 / 15,24 (16,59 / 17,71) | 913 / 2097 → 952 / 2166 |
  | `warga` | 70,3 / 14,22 (15,27 / 15,88) | 68,5 / 14,60 (15,89 / 17,97) | 811 / 1926 → 838 / 1967 |
  | `kendaraan` | 62,8 / 15,92 (16,97 / 18,06) | 61,0 / 16,39 (17,16 / 18,47) | 1349 / 2917 → 1354 / 2929 |

- Nol error di `preview/dekor-gang-kedua/sesudah.log` & `foto_sesudah.log`. Kolase: `preview/dekor-gang-kedua/banding_before_after.png`.

## Uji Regresi Lengkap Pasca-Overhaul (lolos) — 16 Desember 2026

- Seluruh 5 skrip uji regresi (`--headless --fixed-fps 60`, log di `preview/overhaul-regresi/`) lolos `gagal=0`, `EXIT=0`:
  `uji_vfx.gd`, `uji_tahap4.gd`, `uji_regresi_shooter_senyap.gd`, `uji_combat_tahap2.gd` (memanggil `munculkan_skuad()` karena `spawn_otomatis = false`), dan `uji_gameplay_osm.gd`.

## Upgrade Geometri & Material NPC Warga (selesai) — 16 Desember 2026

- `assets/characters/buat_npc.py` → `npc_warga.glb` (`3540 tris`, Blender 5.3): `loft_profile` 20 segmen, bevel detail, ransel + 2 tali bahu bebas *clipping*, rambut berlapis, kubah payung 16 sisi.
- `material/npc_warga.gdshader` (`peta/pejalan_braga.gd`): tenunan kain + lembap bahu + *rim light* (`0.50`), payung ber-*clearcoat* (`0.88`) & 16 rusuk. FPS Sedang 1080p: `65,8–70,6 FPS` (`kendaraan` `61,7 FPS`). Kolase: `preview/overhaul-npc/banding_before_after.png`, close-up: `preview/overhaul-npc/npc_closeup.png`.

## Perapihan `karakter/` Lama & Tekstur Bodi Angkot/Kendaraan (selesai) — 16 Desember 2026

- Menghapus folder `karakter/` lama (0 referensi).
- `material/bodi_kendaraan.gdshader` (`lalu_lintas_braga.gd`, `kendaraan_kendarai.gd`): shader *local-space* untuk variasi cat metalik, strip livery krem angkot Bandung, garis panel pintu, *road grime*, dan *clearcoat* hujan tanpa tambahan draw call. FPS Sedang 1080p: `65,8–72,8 FPS`. Kolase: `preview/overhaul-kendaraan/banding_before_after.png`.

## Tekstur gedung kota (17 Desember 2026, siap dicek)

- `fasad_osm.gdshader` kini bertekstur bata/beton gang (albedo + roughness) untuk
  1298 gedung OSM; `chunk.gd` `blok()` memakai `Bata.tres` bertint. Detail di `MATERIAL.md`.
- Screenshot: `preview/tekstur-kota/` (6 titik). FPS Sedang 1920x1080: gang 71,6,
  chunk 0,0 98,4, 1,0 102,6 (sebelum/sesudah gang sama: 71,5/71,6).
- `audit_osm.gd --sampel` melaporkan gagal=4 (lampu/toko belum selesai dibangun saat cek);
  identik tanpa perubahan ini. Belum commit/push.

- Lanjutan (17 Des): detail gang lain ke gedung OSM (AC, pipa, stiker, benda depan toko),
  lihat `MATERIAL.md`. Screenshot `preview/gedung-standar-gang/`. FPS Sedang 1080p sebelum -> sesudah:
  chunk 0,0 98,4 -> 78,7; 1,0 102,6 -> 87,6; 1,2 87,2 -> 75,4; gang 71,6 -> 65,1 (min 65,1).

- Variasi gedung kota (17 Des, AFK): warna per gedung, noda/alur/lumut, balkon+jemuran+pot,
  neon vertikal, bendera, mural, tanaman rambat, tenda/rolling door toko, perabot atap.
  Detail di `MATERIAL.md`, screenshot `preview/variasi-gedung/`. FPS Sedang 1080p: gang 68,6,
  chunk 0,0 82,2, 1,0 88,1, 0,2 106,0, -1,-1 96,7, 1,2 77,9 (min 68,6). Belum commit/push.

- Palet gedung kota diganti ke 12 warna pekat (tidak ada putih) + lebih banyak variasi warna neon, kanopi,
  pintu, rangka, pipa, cahaya jendela. FPS Sedang 1080p min 68,7 (gang 68,7; 0,0 80,4; 1,0 88,8; 1,2 77,1).
  Screenshot `preview/variasi-gedung/`. Belum commit/push.

- Jalan kota lebih ramai + warga hanya di trotoar (17 Des). Uji baru `preview/.uji-malam/uji_npc_trotoar.gd`:
  perilaku lama 5.632 sampel di aspal (chunk 1,2), sesudah 0 di semua 5 chunk. `uji_koridor_osm` gagal=0,
  `uji_kendarai_osm` gagal=0, `uji_fasad_osm` gagal=0. FPS Sedang 1080p min 67,2 (gang 67,2; 0,0 78,4; 1,0 83,2;
  0,2 102,3; -1,-1 90,9; 1,2 75,6). Screenshot `preview/jalan-hidup/`. Belum commit/push.

- Warga OSM berjalan terus + bisa ditabrak (17 Des). Tes baru `preview/.uji-malam/uji_npc_jalan.gd` (5 chunk, 25 s
  tiap chunk): hilang_terlihat=0, lompat=0, putar=0, run aspal maks 10 m, tabrakan terjadi dan pulih. `uji_bandung_hidup`
  gagal=0, `uji_kendarai_osm` gagal=0, `uji_gameplay_osm` gagal=0. FPS Sedang 1080p min 67,0 (gang 67,0; 0,0 77,4;
  1,0 83,0; 0,2 98,9; -1,-1 89,1; 1,2 70,2). Belum commit/push.

- Zebra cross, bajak dan tabrak kendaraan lalu lintas OSM, tabrakan fisika (17 Des). Tes baru
  `preview/.uji-malam/uji_kendaraan_tabrak.gd` gagal=0 (zebra 312 titik; motor dan angkot OSM tertabrak, terpental,
  pulih; bajak; mobil diam ikut rusak; motor lebih rusak dari mobil; pengendara motor terlempar; angkot Braga
  terpental dengan proksi). `uji_gameplay_osm`, `uji_bandung_hidup`, `uji_kendarai_osm`, `uji_koridor_osm`,
  `uji_npc_jalan` gagal=0. FPS Sedang 1080p berfluktuasi antar-jalan (gang 59,0-68,7; 1,2 60,5-86,5), min 59,0.
  Belum commit/push.

- Lalu lintas menerus (17 Des): `LaluLintasBraga` (putaran tertutup depan gang) dimatikan; lalu lintas OSM kini masuk
  Jalan Braga, menyambung antar-ruas tanpa teleport/hilang, putar balik di ujung buntu. Tes baru
  `preview/.uji-malam/uji_lalu_lintas_menerus.gd` gagal=0 (lompat=0, hilang=0). Proksi tabrak yang jatuh di tepi area
  termuat langsung dipulihkan; HUD kecepatan tidak lagi error pada kendaraan tanpa `dikendarai`. Belum commit/push.

- Polish kota OSM tahap A–D (17 Des): kabut kedalaman kota, volume cahaya palsu lampu/toko + kerucut kabut, lantai
  mundur, cornice, ceruk jendela, contact shadow kaki dinding, blob shadow warga/kendaraan, shader kain gang untuk warga
  OSM. Screenshot `preview/polish-a..d/` (sebelum: `preview/jalan-hidup/`). Regresi: lalu_lintas_menerus,
  kendaraan_tabrak, bandung_hidup, kendarai_osm, koridor_osm, gameplay_osm, fasad_osm, mesin_berbeda gagal=0;
  `uji_npc_jalan` sempat kadang gagal=1 (`putar=1`), diperbaiki di entri berikut.
  FPS Sedang 1080p: gang 61,4; 0,0 69,3; 1,0 75,5; 0,2 94,6; -1,-1 83,9; 1,2 64,0 (min 61,4). Belum commit/push.

- Warga OSM tidak lagi berbalik di ujung jalur (17 Des): `lanjutkan_jalur()` menyambung ke ruas trotoar terdekat
  (<= 14 m, paling searah, belok boleh) mulai dari posisi warga; jalur yang awalnya terpangkas aspal ditolak (anti-lompat).
  Berbalik hanya di jalan benar-benar buntu, dan putar badan dibatasi 5 rad/s (frame tersendat tidak membuat putar
  instan). `uji_npc_jalan` gagal=0 berulang (sambung 4 : balik 1 per run, sebelumnya 0 : 5). Belum commit/push.

- Gaya visual kota tahap 1–4 (17 Des, referensi video malam cyberpunk path-traced; dikejar suasananya, bukan disalin):
  LUT grading `material/grading_kota.png` (`tools/buat_lut_grading.py`), palet gedung kusam, normal map + noda lembap
  + plester lapuk di fasad, tangga darurat jeruji, iklan raksasa bercahaya, seng (kanopi/tambalan/gubuk atap), haze
  teal kota, SDFGI khusus Tinggi. Unduhan: 3 set Poly Haven CC0 1K (9 JPG, ±6,1 MB). Screenshot `preview/gaya-1..4/`,
  banding `preview/gaya-4/banding-sebelum-sesudah.jpg`. Regresi 8 uji gagal=0. FPS Sedang 1080p (laptop panas setelah
  ±25 run beruntun; gang yang tak berubah ikut turun 65,7 → 59,7): gang 59,7; 0,0 63,7; 1,0 65,3; 0,2 80,0; -1,-1 75,4;
  1,2 58,8. A/B: volume cahaya palsu ±4–6 FPS di chunk padat toko → sudah dipangkas (kotak setinggi bohlam, discard,
  jangkauan toko 3,0 m, OmniLight toko 4 → 2). Perlu audit ulang saat laptop dingin. Belum commit/push.

## Catatan tertunda (17 Desember 2026)

- Pendar neon toko di kota lebih redup setelah grading + palet kusam (volume cahaya mengalikan dinding yang kini gelap).
  Opsi: naikkan `kuat` di `material/genangan_cahaya.gdshader` atau beri neon toko porsi aditif lebih besar (`dasar`).
- Papan iklan raksasa yang dekat kamera masih agak pucat (`material/iklan.gdshader`, emisi 1,35).
- Audit FPS ulang saat laptop dingin: run terakhir gang 59,7 / chunk 1,2 58,8 di kondisi panas (gang tak berubah ikut
  turun dari 65,7). Target ≥ 60 di Sedang 1080p.

## Tampilan kendaraan & NPC kota (17 Desember 2026, siap dicek)

- Angkot & motor OSM memakai `bodi_kendaraan.gdshader` (standar Braga: cat metalik, panel, kotoran, livery angkot),
  lampu depan yang menerangi aspal + kerucut kabut, plat nomor kode D fiktif.
- `npc_warga.gdshader` uniform `bagian`: rambut/jilbab, rongga mata, kerah, ritsleting/pita hoodie, tangan warna kulit,
  sepatu + sol sneakers. Berlaku di gang & kota. Model tetap low-poly. Screenshot `preview/mobil-npc/closeup-*`.
  Regresi 6 uji gagal=0. FPS Sedang 1080p: gang 62,7; 0,0 65,8; 1,0 66,8; 0,2 82,0; -1,-1 79,4; 1,2 58,3 (masih < 60,
  sama seperti sebelum tahap ini 58,8–60,5).
- Fix FPS chunk 1,2: profil (`preview/.uji-malam/profil_chunk.gd`, `--segitiga` untuk hitung segitiga DetailGang)
  menunjukkan GPU hanya ±7,8 ms; DetailGang 1,7 jt segitiga (~2,5 ms/frame). Rel/pipa tipis `link()` r ≤ 5 cm kini mesh
  `batang` (6 sisi tanpa tutup, 12 vs 40 segitiga) dan gumpalan `daun` memakai `bola_kasar` (48 vs 80) → 1,03 jt.
  FPS Sedang 1080p: gang 64,6/62,8; 0,0 73,3/68,9; 1,0 73,6/70,5; 0,2 87,5/84,8; -1,-1 83,1/80,2; 1,2 63,6/61,0.
  Belum commit/push.
