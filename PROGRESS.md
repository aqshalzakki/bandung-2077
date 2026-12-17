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
