# AGENTS.md — Bandung 2077 (nama kerja)

Panduan untuk siapa pun (manusia atau AI) yang melanjutkan project ini.
Baca seluruh file ini sebelum mengubah apa pun.

## Ringkasan

Game 3D cyberpunk berlatar Bandung tahun 2077. Saat ini berisi satu gang di
Braga yang bisa dijelajahi dengan kontrol third-person, plus persimpangan
Cikapundung di ujung gang (baru visual, belum bisa dimasuki).

- Engine: **Godot 4.8 stable**, renderer **Forward+** (`project.godot`).
- Bahasa: **GDScript** saja.
- Main scene: `res://Braga.tscn`.
- Remote git: `github.com/aqshalzakki/bandung-2077`, branch `main`.

## Aturan project (wajib)

1. **Godot 4 saja.** Jangan pakai API Godot 3. Contoh yang dilarang:
   `KinematicBody`, `Spatial`, `yield`, `onready var` tanpa `@`, `export var`,
   `tool` tanpa `@`, `connect("signal", self, "method")`, `PoolStringArray`,
   `rect_position`, `instance()`. Pakai padanannya di Godot 4
   (`CharacterBody3D`, `Node3D`, `await`, `@onready`, `@export`, `@tool`,
   `signal.connect(callable)`, `PackedStringArray`, `position`, `instantiate()`).
2. **Target minimal 60 FPS** pada preset grafis *Sedang* (F3). Cek angka FPS
   dan ms/frame di HUD kanan bawah sebelum dan sesudah setiap perubahan.
   Jika sebuah perubahan menurunkan FPS di bawah 60, perbaiki atau laporkan
   sebelum lanjut.
3. **Satu tahap per satu waktu.** Kerjakan satu tahap dari daftar "Yang belum",
   lalu berhenti dan tunggu user mengecek dan menyetujui. Jangan mulai tahap
   berikutnya sendiri.
4. **Jangan commit atau push** kecuali user memintanya secara langsung.
5. **Bahasa:** komunikasi dengan user dalam bahasa Indonesia. Nama node,
   variabel, dan dokumen mengikuti gaya yang ada (campuran Indonesia, misalnya
   `gang.gd`, `kurir.gd`, `Kualitas`, `Lampu`).
6. **Aset:** hanya aset berlisensi jelas (CC0 atau milik user). Catat sumber dan
   lisensi di `MATERIAL.md`. Game harus bisa jalan tanpa internet.
7. **Dokumentasi ikut diperbarui.** Jika mengubah lampu, environment, atau
   material, perbarui `PENCAHAYAAN.md` / `MATERIAL.md` di tahap yang sama.
8. **Screenshot hasil** tiap tahap disimpan di `preview/` (folder ini punya
   `.gdignore`, jadi tidak diimpor Godot).

## Struktur file

```
project.godot            Konfigurasi (Forward+, TAA, atlas bayangan 2048)
Braga.tscn               Scene utama: GangBraga (gang.gd), Cuaca, Kualitas,
                         Kurir, WorldEnvironment "Malam Braga", node Lampu
                         (13 OmniLight3D), node Pantulan (3 ReflectionProbe)
Cuaca.tscn + cuaca.gd    Hujan (GPUParticles3D), uap panci gerobak, tombol HUD
                         hujan (tombol H). Mengubah parameter hujan_aktif di
                         material Aspal.
gang.gd       (@tool)    Membangun SELURUH geometri gang dan persimpangan lewat
                         kode saat _ready: jalan, 12 toko, rolling door,
                         gerobak batagor, papan neon, kabel, gerbang, simpang,
                         halte, gedung latar (MultiMesh), FogVolume.
                         Ekspor "Permukaan bercahaya" untuk warna neon & emisi.
bentuk.gd     (@tool)    "Kit" pembuat bentuk: box (rounded mesh), pill, tube,
                         words (Label3D), solid (collision), shadow, group.
                         Cache mesh dan material per instance Kit. Palet warna
                         INK, STEEL, IVORY, GOLD, MINT, PINK.
kurir.gd      (@tool)    Karakter pemain sementara (robot dari bentuk.gd),
                         kamera SpringArm3D third-person, kontrol WASD, reset R,
                         HUD judul dan petunjuk.
kualitas.gd              Preset grafis Rendah/Sedang/Tinggi (F3, atau argumen
                         --preset=...), penghitung FPS untuk HUD.
basah.gdshader           Aspal basah: genangan prosedural + riak hujan.
hujan.gdshader           Garis hujan; ada clip hardcode untuk posisi gerobak.
uap.gdshader             Kepulan uap panci.
material/
  Aspal.tres             ShaderMaterial (basah.gdshader) + tekstur aspal
  Bata.tres, Beton.tres, Logam.tres   StandardMaterial3D triplanar
  Neon.tres              Dasar material emissive
  pintu_lipat.gdshader   Cat rolling door
  fasad_jauh.gdshader    Fasad gedung latar (unshaded, jendela prosedural)
  kabut_simpang.gdshader Fog shader berlapis untuk FogVolume simpang
textures/                4 set tekstur Poly Haven 1K (CC0)
preview/                 Screenshot progres (tidak diimpor Godot)
MATERIAL.md              Sumber tekstur dan cara setel genangan
PENCAHAYAAN.md           Panduan setel lampu dan environment
```

Koordinat: gang membentang di sumbu Z dari +15 (gerbang BANDUNG, titik awal
kurir di z=11.2) ke -15 (mulut simpang). Simpang dan gedung latar ada di z < -15.

## Status saat audit (14 Desember 2026)

### Sudah jadi
- Gang Braga: neon, rolling door (4 toko), gerobak batagor, aspal basah, hujan,
  uap, kontrol third-person, preset grafis F3.
- Persimpangan Cikapundung: halte "HALTE BRAGA", zebra cross, lampu jalan,
  gedung latar MultiMesh, billboard, FogVolume.
- Karakter: robot sementara "07".
- Tahap 1 (gedung latar lebih gelap, kabut berlapis) selesai dan disetujui
  user. Hasil: `preview/latar-tahap-1.png`.
- Performa terakhir (setelah tahap 1, preset Sedang, 1280x720, RTX 3050
  Laptop): mulut gang 178 FPS, tengah gang 153 FPS. Angka lama dari screenshot
  user: sekitar 77–86 FPS, 11.7–13 ms/frame. Preset Tinggi belum tercatat.

### Pekerjaan yang belum di-commit
Commit terakhir hanya satu ("fist init"). Pekerjaan berikut ada di disk tapi
belum masuk git:
- `gang.gd` diubah: seluruh persimpangan (`junction`, `shelter`,
  `city_blocks`, `billboard`), papan MIE KOCOK, dudukan lampu rolling door,
  dan gerbang utara diganti simpang.
- File baru belum di-track: `material/fasad_jauh.gdshader`,
  `material/kabut_simpang.gdshader`, `preview/simpang-halte.png`,
  `preview/simpang-tahap-3.png`, `preview/latar-tahap-1.png`.
- `PENCAHAYAAN.md` dan `MATERIAL.md` diperbarui di tahap 1 (bagian "Gedung
  latar dan kabut simpang").

### Catatan teknis dan pekerjaan setengah jadi
- **Simpang belum bisa dimasuki.** Ada collision tak terlihat
  (`g.solid(0,3,-0.2,5,6,0.4)` di `junction()`) yang menutup ujung gang, dan
  aspal/trotoar simpang tidak punya collision lantai. Halte juga tanpa collision.
- **Hujan tidak turun di simpang.** Emitter hujan di `Cuaca.tscn` hanya
  menutup gang (extents X 1.23, Z 14.92).
- **Gedung latar** (beres di tahap 1): `fasad_jauh.gdshader` tetap
  `render_mode unshaded` (tidak menerima lampu dan bayangan), tetapi warnanya
  kini gelap dan ada kabut 3 lapis per baris gedung di dalam shader. FogVolume
  simpang (`kabut_simpang.gdshader`) dua lapis dengan emisi rendah. Lapisan
  jauh dibuat di shader fasad karena Volumetric Fog Length environment hanya
  36 m, jadi FogVolume tidak menjangkau baris gedung terjauh.
- **Sisa gerbang utara:** lampu `Lampu/GerbangBraga` di z=-13.6 masih ada
  walau gerbang BRAGA sudah dihapus. Di `gate()`, cabang teks "BRAGA" tidak
  pernah terpakai karena gerbang hanya dibuat untuk s > 0. `gate()` juga masih
  membuat 5 menara latar lama di belakang gerbang selatan (sistem latar
  terpisah dari `city_blocks`).
- **Posisi gerobak di-hardcode di tiga tempat:** `gang.gd` (cart),
  `hujan.gdshader` (clip area 1.15, 8.85, rotasi -0.16), dan `Cuaca.tscn`
  (UapPanci). Memindah gerobak harus mengubah ketiganya. Ini kandidat tahap 3.
- **Dokumentasi belum mengikuti simpang (sebagian beres):** FogVolume,
  `fasad_jauh`, dan `kabut_simpang` sudah didokumentasikan di tahap 1.
  `PENCAHAYAAN.md` dan `MATERIAL.md` belum menyebut lampu simpang dan
  `pintu_lipat`.
- **File .uid belum dibuat** untuk `cuaca.gd`, `kualitas.gd`,
  `hujan.gdshader`, `uap.gdshader`, dan tiga shader di `material/`. Godot akan
  membuatnya saat project dibuka di editor; ikutkan saat commit berikutnya.
- `Braga.tscn` menulis `load_steps=6` padahal resource-nya 5. Tidak berbahaya.
- `kurir.gd` memanggil `get_node("Kualitas")` dan memformat teks HUD setiap
  physics frame. Ringan, tapi bisa di-cache.

### Risiko performa
- Setiap `box()`/`pill()` dari `bentuk.gd` menjadi satu `MeshInstance3D`.
  Gang ini kira-kira berisi 2.000-an node mesh, artinya ribuan draw call,
  ditambah pass bayangan dari 3 OmniLight berbayang. Ini sumber beban terbesar.
  Saat menambah detail (tahap 2) atau merapikan komponen (tahap 3), utamakan
  `MultiMeshInstance3D` untuk objek berulang, atau gabungkan mesh statis.
- Lampu: 13 OmniLight di scene + 4 lampu simpang + 4 SpotLight rolling door.
  Batasi lampu berbayang; lampu baru default `shadow_enabled = false`.
- SSR (128 step), SSAO, volumetric fog, dan TAA aktif. Cek FPS tiap tahap.

## Rencana tahap (kerjakan berurutan, tunggu persetujuan tiap tahap)

1. ~~Gedung latar terlalu terang dan rata, kabut kurang berlapis.~~ Selesai.
2. Detail gang: kabel, poster, AC, meteran listrik, tempat sampah, peti, pot,
   motor terparkir.
3. Merapikan komponen jadi scene yang bisa dipakai ulang.
4. Karakter wanita (GLB) dan animasi.
5. NPC dan misi antar paket.

## Cara menjalankan dan mengecek

- Buka folder project di Godot 4.8, tekan F5.
- Pada salinan baru tanpa `.godot/`, impor dulu:
  `godot --headless --path "<folder>" --import`.
- Kontrol: WASD jalan, mouse kamera, R ulang posisi, Esc lepas kursor,
  H hujan, F3 ganti preset grafis.
- Cek tiap tahap: tidak ada error/warning baru di Output, FPS ≥ 60 di
  preset Sedang, screenshot disimpan di `preview/`.
