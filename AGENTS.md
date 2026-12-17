# AGENTS.md — Bandung 2077 (nama kerja)

Panduan ringkas untuk melanjutkan project ini. Baca file ini sebelum mengubah kode.
Status aktif ada di `PROGRESS.md`. Arsip historis & laporan lama ada di `docs/arsip/`.

## Ringkasan

Game 3D cyberpunk berlatar Bandung tahun 2077: peta putaran 4 area (Gang Braga, Simpang Cikapundung, Jalan Braga, Gang Kedua) serta jaringan jalan OSM sekitar Braga, dengan kontrol third-person, sistem tembak/combat, kendaraan yang dapat dikendarai, dan misi Gig.

- Engine: **Godot 4.8 stable**, renderer **Forward+**, fisika **Jolt Physics** (`project.godot`).
- Bahasa: **GDScript** saja.
- Main scene: `res://Braga.tscn`.
- Remote git: `github.com/aqshalzakki/bandung-2077`, branch `main`.

## Aturan project (wajib)

1. **Godot 4 saja.** Jangan pakai API Godot 3 (`KinematicBody`, `Spatial`, `yield`, `onready var` tanpa `@`, `export var`, `tool` tanpa `@`, `connect("signal", self, "method")`, `PoolStringArray`, `rect_position`, `instance()`). Pakai padanan Godot 4 (`CharacterBody3D`, `Node3D`, `await`, `@onready`, `@export`, `@tool`, `signal.connect(callable)`, `PackedStringArray`, `position`, `instantiate()`).
2. **Target minimal 60 FPS** pada preset grafis *Sedang* (`1920×1080`). Cek FPS dan ms/frame sebelum dan sesudah perubahan; jika turun di bawah 60 FPS, perbaiki atau laporkan sebelum lanjut.
3. **Satu tahap per satu waktu.** Kerjakan satu tahap, lalu berhenti menunggu review dan persetujuan user. Jangan mulai tahap berikutnya sendiri.
4. **Jangan commit atau push** kecuali user memintanya secara langsung.
5. **Bahasa:** komunikasi dengan user dalam bahasa Indonesia. Nama node, variabel, dan dokumen mengikuti gaya campuran Indonesia yang ada.
6. **Aset:** hanya aset berlisensi jelas (CC0 atau milik user; catatan atribusi Meshy CC BY 4.0 untuk heroine ada di `MATERIAL.md`). Catat sumber dan lisensi di `MATERIAL.md`. Game harus bisa jalan tanpa internet.
7. **Dokumentasi ikut diperbarui.** Jika mengubah lampu, environment, atau material, perbarui `PENCAHAYAAN.md` / `MATERIAL.md` di tahap yang sama.
8. **Screenshot hasil** tiap tahap disimpan di `preview/` (punya `.gdignore`, tidak diimpor Godot).
9. **Saran pesan commit one-liner.** Setiap kali selesai membuat perubahan file, selalu sertakan satu baris saran pesan commit (one-liner) di akhir balasan chat.
10. **Hemat konteks/token.** Jangan membaca folder `docs/arsip/` kecuali diminta/dibutuhkan untuk investigasi historis; baca `PROGRESS.md` dan `MATERIAL.md` per bagian seperlunya; pindahkan entri lama `PROGRESS.md` ke `docs/arsip/PROGRESS_ARSIP_2026-12.md` bila melebihi ~150 baris.

## Struktur file aktif

```
project.godot            Konfigurasi (Forward+, TAA, occlusion culling, shadow atlas 2048, Jolt)
Braga.tscn               Scene utama: GangBraga (gang.gd), Cuaca, Kualitas, MC (kurir.gd),
                         WorldEnvironment "Malam Braga", node Lampu (BulanMalam + 10 OmniLight3D),
                         node Pantulan (3 ReflectionProbe), Peta, HUD/Menu, ZonaKonflikBraga, SistemGig, VfxTempur
Cuaca.tscn + cuaca.gd    Hujan (GPUParticles3D), tombol H, sinkron basah/kering Aspal, Beton, TrotoarBraga
gang.gd       (@tool)    Merakit GangBraga dari komponen/ + DetailGang build() & cables()
bentuk.gd     (@tool)    "Kit" pembuat bentuk dasar + cache mesh/material/font + tekstur beton non-emissive
kurir.gd      (@tool)    MC / Pemain (Female heroine_game.glb / Male neon_sentinel_game.glb), AnimationTree + crouch Mixamo
kualitas.gd              Preset Rendah/Sedang/Tinggi (F4 / D-Pad↓, --preset=...), SSIL khusus Tinggi, penghitung FPS
komponen/                Scene & skrip modular: Toko, Tembok, Pintu, RollingDoor, PapanNeon, PapanReklame,
                         Gerobak, LampuJalan, LampuKlasik, KabelLampu, Halte, Gerbang, GedungLatar, Simpang,
                         Motor, Barikade, PagarProyek, GedungArtDeco, Etalase, AcKipas, Uap, DetailGang,
                         kendaraan_kendarai.gd, lalu_lintas_braga.gd, musuh_cyber.gd, sistem_tembak.gd,
                         sistem_gig.gd, bangkai_kendaraan.gd (proksi fisika kendaraan lalu lintas yang ditabrak), vfx_tempur.gd, navigasi_braga.gd, zona_konflik_braga.gd
material/                MalamBraga.tres, Aspal.tres (basah.gdshader), TrotoarBraga.tres, Bata/Beton/Logam/Neon.tres,
                         benda.gdshader, bodi_kendaraan.gdshader, npc_warga.gdshader, interior.gdshader,
                         kaca.gdshader, neon_kedip.gdshader, fasad_jauh.gdshader, fasad_osm.gdshader,
                         kabut_simpang.gdshader, poster.gdshader, sorot_kabut.gdshader, GenanganNoise.tres
peta/                    4 chunk putaran + jaringan OSM (peta_osm.gd, detail_osm.gd, pejalan_braga.gd, hidup_braga.gd)
assets/                  heroine_game.glb, neon_sentinel_game.glb, npc_warga.glb, kendaraan_cyber.glb, audio CC0, font
textures/                4 set tekstur Poly Haven 1K (CC0) + tekstur trotoar_braga 1K
```

## Peta putaran & koordinat

Putaran (~120 m): Gang Braga (`z = 15 → -15`) → Simpang (`belok timur`) → Jalan Braga (`z = -15 → 15`) → Gang Kedua (`belok barat`) → pelataran → Gerbang BANDUNG (`z = 15`) → titik awal (`z = 11.2`). `Peta/LantaiPengaman` (`y = -1.5`) menahan kurir bila ada celah.

| Chunk | Area dunia (x, z) | Tersambung ke | Batas |
|---|---|---|---|
| A Gang Braga (`gang.gd`) | `-2.5..2.5, -15..15` | B di `z -15`, D lewat gerbang `z 15` | tembok toko |
| B Simpang (`ChunkSimpang`) | `-7..26, -27..-15` | A di `x -2..2`, C di `x 12..24` | `PagarProyek` `x -7`, `Barikade` `x 26`, dinding `z -26.9` |
| C Jalan Braga (`ChunkJalanBraga`) | `12..24, -15..30` | B di `z -15`, D di `z 15..19.5` | blok `x 2.55..12` & `24..32`, `PagarProyek` `z 30` |
| D Gang Kedua (`ChunkGangKedua`) | `-6..12, 15..20` | C di `x 12`, A lewat gerbang | `Barikade` `x -6`, menara `z 20`, blok selatan `z 19.5` |

## Cara menjalankan dan mengecek

- Buka folder project di Godot 4.8, tekan `F5`. Pada salinan baru tanpa `.godot/`, jalankan dulu: `godot --headless --path "<folder>" --import`.
- **Kontrol Keyboard/Mouse:** `WASD` gerak, `Shift` lari, tahan `Ctrl` crouch, `Spasi` lompat, `C` dash, `RMB` bidik, `LMB` tembak, `R` reload, `E` interaksi/naik-turun kendaraan, `H` hujan, `F3` FPS, `F4` preset grafis, `F6` efek darah, `F8` reset posisi, `F9` toggle gelombang musuh, `M` minimap.
- **Syarat lolos tiap tahap:** 0 error/warning baru, FPS ≥ 60 pada preset *Sedang* `1920×1080`, screenshot before/after di `preview/`, dan jalur utama Gang Braga (`|x| < 0.9`, `z = -14.5..14.5`, kecuali gerobak) bebas collision.
- **Referensi detail:** `PROGRESS.md` (progres terkini), `MATERIAL.md` (daftar shader & lisensi aset), `PENCAHAYAAN.md` (WorldEnvironment & lampu), `docs/arsip/` (catatan audit & log lama).
