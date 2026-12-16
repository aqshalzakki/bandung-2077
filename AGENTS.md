# AGENTS.md — Bandung 2077 (nama kerja)

Panduan untuk siapa pun (manusia atau AI) yang melanjutkan project ini.
Baca seluruh file ini sebelum mengubah apa pun.

Status aktif 16 Desember 2026 dan langkah lanjutan ada di `PROGRESS.md`.
`LAPORAN_MALAM.md` menyimpan hasil P0–P4, jalur foto, angka uji, dan batas
verifikasi. Bagian audit 14 Desember di bawah adalah catatan historis.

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
9. **Saran pesan commit one-liner.** Setiap kali selesai membuat perubahan file,
   selalu sertakan satu baris saran pesan commit (one-liner) di akhir balasan
   chat agar user bisa langsung menyalin atau menggunakannya.

## Struktur file

```
project.godot            Konfigurasi (Forward+, TAA, atlas bayangan 2048)
Braga.tscn               Scene utama: GangBraga (gang.gd), Cuaca, Kualitas,
                         Kurir, WorldEnvironment "Malam Braga", node Lampu
                         (10 OmniLight3D), node Pantulan (3 ReflectionProbe)
Cuaca.tscn + cuaca.gd    Hujan (GPUParticles3D), tombol HUD hujan (tombol H).
                         Mengubah parameter hujan_aktif di material Aspal.
gang.gd       (@tool)    Merakit gang dari scene di komponen/ saat _ready:
                         12 Toko (isi dari tabel di shop()), Gerbang, Simpang,
                         Gerobak, 5 PapanNeon, 4 KabelLampu, lalu DetailGang
                         build() + cables(). Jalan gang dan tembok samping
                         (collision) masih dibuat langsung lewat Kit.
                         Ekspor "Permukaan bercahaya" untuk warna neon & emisi
                         (update_palette() berlaku untuk semua komponen).
bentuk.gd     (@tool)    "Kit" pembuat bentuk: box (rounded mesh), pill, tube,
                         words (Label3D), solid (collision), shadow, group.
                         Cache mesh, material, dan font berupa static var,
                         dibagi semua Kit dan komponen. Palet warna
                         INK, STEEL, IVORY, GOLD, MINT, PINK.
komponen/                Scene yang bisa dipakai ulang (tahap 3). Tiap scene
                         = node dengan skrip @tool yang mewarisi bentuk.gd dan
                         membangun isinya saat _ready dari @export-nya. Lampu
                         dan partikel milik komponen adalah node di .tscn-nya.
  Toko.tscn              Satu toko 5 m: Tembok + Pintu + RollingDoor atau
                         etalase, papan nama, kanopi, props (DetailGang).
                         Ekspor: nomor, judul, neon, warna_tembok, tinggi,
                         beton, kanopi, pintu_lipat, papan_etalase. Bila
                         `detail` tidak diisi, toko membuat DetailGang sendiri.
  Tembok.tscn            Badan bata/beton, plin, pipa, jendela atas, AC lama.
  Pintu.tscn             Pintu dengan nomor dan strip neon.
  RollingDoor.tscn       Rolling door bercat + SpotLight "Lampu" (lapis 3).
  PapanNeon.tscn         Papan neon vertikal dua muka (teks, neon, sisi).
  PapanReklame.tscn      Papan reklame mendatar (judul, lebar, neon).
  Gerobak.tscn           Gerobak batagor + LampuEtalase, LampuDepan, UapPanci.
  LampuJalan.tscn        Tiang lampu simpang + OmniLight "Lampu".
  KabelLampu.tscn        Tiga kabel menyeberang gang + tiga bohlam.
  Halte.tscn             Halte (nama, rute) + LampuAtap, LampuRute.
  Gerbang.tscn           Gerbang BANDUNG + 5 menara latar lama di belakangnya
                         (menara ber-collision). Ekspor terbuka: tiang + balok
                         tanpa pintu; gang.gd memakai terbuka = true.
  GedungLatar.tscn       Tiga baris gedung latar (4 MultiMesh) + 3 reklame.
                         Sengaja satu scene supaya tetap 4 draw call.
  Simpang.tscn           Jalan raya, zebra cross, patok, 2 LampuJalan, Halte,
                         GedungLatar, ReflectionProbe, FogVolume.
  Motor.tscn             Skuter kurir dengan boks paket (warna, plat).
  Barikade.tscn          Deretan barikade plastik oranye-putih (panjang),
                         collision 2.5 m supaya tidak bisa dilompati.
  PagarProyek.tscn       Pagar seng proyek 2.4 m + papan nama (panjang, tulisan).
  GedungArtDeco.tscn     Gedung art deco Jalan Braga (lebar, tinggi, dalam,
                         gaya 0 menara tengah / 1 streamline / 2 dua menara,
                         nama, tahun, warna, aksen, neon, toko, nomor_acak).
                         Lantai dasar berisi Etalase; jendela, pilaster, lis,
                         dan props trotoar lewat DetailGang milik gedung
                         (MultiMesh). LOD: lihat "LOD dan occlusion" di bawah.
                         Grup "Hidup": hidup, ruang_toko, warna_jendela,
                         peluang_nyala, jumlah_balkon, jumlah_ac. Mode hidup =
                         jendela interior mapping (MultiMesh, acak nyala/gelap/
                         warna/orang lewat), balkon dengan pot dan jemuran,
                         AcKipas, Uap atap dan saluran trotoar, neon berkedip
                         (neon_kedip.gdshader). Tanpa lampu tambahan.
  Etalase.tscn           Etalase toko: panel cahaya emisi (tanpa lampu),
                         kusen, isi pajangan (jenis 0–3), papan nama, kanopi.
                         Grup "Hidup": hidup, ruang (warung/buku/apotek/roti/
                         kamar/butik), orang_lewat, acak. Mode hidup = ruang
                         interior mapping, kaca memantul (kaca.gdshader),
                         barang 3D sesuai ruang, manekin manusia sederhana.
  AcKipas.tscn           AC luar dengan kipas berputar (warna, putaran).
  Uap.tscn               Partikel uap naik (uap.gdshader), untuk atap/saluran.
  LampuKlasik.tscn       Lampu jalan klasik dua lentera + OmniLight "Lampu"
                         (tanpa bayangan, distance fade 38–46 m).
  DetailGang.tscn        detail_gang.gd: pengumpul props tahap 2 (meteran, AC,
                         poster & stiker, tempat sampah, peti, pot, motor,
                         kabel menjuntai). Toko memanggil shop(); benda
                         berulang dari semua toko jadi satu MultiMesh per
                         jenis di build(). Seed tetap per toko.
kurir.gd      (@tool)    Karakter pemain heroine (assets/characters/heroine_game.glb),
                         AnimationTree dibangun di kode: state machine "gerak"
                         (BlendSpace1D idle/walk/run menurut kecepatan) +
                         lompat_awal/udara/mendarat. Jalan 1.3 m/s, Shift lari
                         4.2 m/s, Spasi lompat (v 3.6, gravitasi 12). Lampu isi
                         wajah (cull mask 8). Kamera SpringArm3D third-person,
                         reset F8, HUD judul dan petunjuk.
                         Crouch Mixamo: state jongkok (crouch_idle/crouch_walk),
                         Ctrl/LB tahan, crossfade 0,20 s, 0,95 m/s. Pose badan
                         prosedural sudah diganti. IK senjata dan corrective
                         rok bekerja sesudah klip; lihat PROGRESS.md terbaru.
assets/characters/
  heroine.glb            Model asli Meshy 6 Lite (CC BY 4.0). JANGAN diubah.
  tahap2_heroine.py      Skrip tahap 2: skala 1.6 m, pivot, decimate 28k, tekstur 1K.
  heroine_mixamo*.fbx/zip  Salinan untuk upload Mixamo (cm_obj.zip yang dipakai).
  bersih_fbx.py          Pembersih FBX untuk Mixamo.
  idle/walk/run/jump.fbx Unduhan Mixamo (idle With Skin). Jangan dipublikasikan.
  heroine_orm_1k.png     Roughness (G) / metallic (B) 1K.
  bangun_heroine_game.py Menggabungkan semua di atas jadi heroine_game.glb
                         (root motion dibuang, jump dipecah, bobot rok diperbaiki).
                         Crouch memakai badan/kaki Crouch Walking dan lengan
                         netral Crouched Walking; sumber lokal di sumber_crouch/.
  heroine_game.glb       Aset yang dipakai game. Jalankan ulang skrip, jangan edit tangan.
karakter/                TIDAK DIPAKAI LAGI: karakter prosedural lama (wanita.glb,
                         build_karakter.py). Belum dihapus, tunggu keputusan user.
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
  benda.gdshader         Benda MultiMesh & kabel (warna instance/vertex, emisi)
  poster.gdshader        Poster & stiker prosedural (INSTANCE_CUSTOM)
textures/                4 set tekstur Poly Haven 1K (CC0)
preview/                 Screenshot progres (tidak diimpor Godot)
peta/                    Chunk peta putaran (blockout, bentuk polos). Tiap
                         chunk = scene di Braga.tscn/Peta, node di asal dunia,
                         angka di skripnya koordinat dunia.
  chunk.gd               Dasar chunk (mewarisi bentuk.gd): blok() massa
                         bangunan + collision, lantai(), dinding() (collision
                         saja), pasang() untuk scene komponen.
  ChunkSimpang.tscn      Lantai berpijak simpang, batas utara, blok barat,
                         PagarProyek barat, Barikade timur.
  ChunkJalanBraga.tscn   Jalan 8 m beraspal (Aspal.tres) + marka, trotoar
                         beton 2 m dengan kerb dan saluran air, 11
                         GedungArtDeco (muka di x 12 dan x 24, dalam 3 m) di
                         depan massa polos blockout, 8 LampuKlasik, 4 PapanNeon,
                         1 PapanReklame, 2 Motor parkir, 3 bangku, PagarProyek
                         selatan, 3 penghalang occlusion.
  ChunkGangKedua.tscn    Gang kedua + pelataran luar gerbang, Barikade barat,
                         2 LampuJalan.
README.md                Ringkasan game untuk pengunjung repo (status: belum jadi)
MATERIAL.md              Sumber tekstur dan cara setel genangan
PENCAHAYAAN.md           Panduan setel lampu dan environment
```

Koordinat: gang membentang di sumbu Z dari +15 (gerbang BANDUNG, titik awal
kurir di z=11.2) ke -15 (mulut simpang). Simpang dan gedung latar ada di z < -15.

Peta putaran (blockout, lihat `preview/blockout-peta-atas.png`): gang (utara)
→ simpang (belok timur) → Jalan Braga (selatan) → gang kedua (barat) →
pelataran → gerbang BANDUNG yang kini terbuka → titik awal. Sekitar 120 m,
26 detik berlari.

| Chunk | Area dunia (x, z) | Tersambung ke | Batas |
|---|---|---|---|
| A Gang Braga (`GangBraga`, gang.gd) | -2.5..2.5, -15..15 | B di z -15, D lewat gerbang z 15 | tembok toko |
| B Simpang (`Peta/ChunkSimpang`) | -7..26, -27..-15 | A di x -2..2, C di x 12..24 | PagarProyek x -7, Barikade x 26, dinding tak terlihat z -26.9 (gedung latar), halte |
| C Jalan Braga (`Peta/ChunkJalanBraga`) | 12..24, -15..30 | B di z -15, D di z 15..19.5 | blok x 2.55..12 dan 24..32, PagarProyek z 30 |
| D Gang Kedua (`Peta/ChunkGangKedua`) | -6..12, 15..20 | C di x 12, A lewat gerbang | Barikade x -6, menara z 20, blok selatan z 19.5 |

Blok barat (x -9.5..-2.55, z -15..15) ada di chunk B; blok antara gang dan
Jalan Braga ada di chunk C. `Peta/LantaiPengaman` (y -1.5) menahan kurir bila ada
celah lantai. Semua lantai berpijak setinggi 0 atau 0.08 m (trotoar): kapsul
kurir (r 0.42) hanya naik undakan sampai sekitar 0.12 m.

## Status saat audit (14 Desember 2026)

### Sudah jadi
- Gang Braga: neon, rolling door (4 toko), gerobak batagor, aspal basah, hujan,
  uap, kontrol third-person, preset grafis F3.
- Persimpangan Cikapundung: halte "HALTE BRAGA", zebra cross, lampu jalan,
  gedung latar MultiMesh, billboard, FogVolume.
- Karakter (tahap proyek 4, MENUNGGU PERSETUJUAN USER): heroine dari Meshy
  (CC BY 4.0) + rig dan animasi Mixamo. User menyebut langkah-langkahnya
  "tahap 1/2/3 heroine"; itu sub-langkah di dalam tahap proyek 4, bukan tahap
  proyek 1–3.
  - heroine tahap 1: pemeriksaan heroine.glb (selesai).
  - heroine tahap 2: skala/pivot/decimate/tekstur 1K, FBX untuk Mixamo
    (selesai, commit 842d511 di branch `heroine-tahap-2`).
  - heroine tahap 3: rig Mixamo dipasang di game (menunggu dicek). Hasil:
    `preview/heroine-tahap-3.png` (awal, lari, udara, jalan),
    `preview/heroine-tahap-3-cek.png` (kamera ke tembok, wajah dengan/tanpa
    lampu wajah), `preview/heroine-tahap-3-pose.png` (rok saat jalan/lari/lompat).
  - Karakter prosedural sebelumnya (`karakter/`) sudah diganti heroine.
- Performa heroine tahap 3 (preset Sedang, 1920x1080 jendela, kamera dikunci,
  GPU 83–84 °C): awal 67.0–67.9 FPS, jalan 68.7–69.6, lari 69.3–72.1, lompat
  67.2 (frame terburuk 15.8 ms, tidak ada lonjakan saat lompat). Robot diukur
  selang-seling sebelumnya: heroine lebih mahal sekitar 0.6–1 ms/frame. Pernah
  turun ke sekitar 63 FPS di titik awal saat laptop panas; margin ke 60 tipis.
- Lengan animasi walk/run/jump sempat menyilang karena rest pose file "Without
  Skin" (T) berbeda dengan rig idle (A). Sudah diperbaiki dengan retarget di
  `bangun_heroine_game.py` (posisi sendi sama dengan sumber, selisih 0.0 cm). Gerakan tangan sudah dicek dan dinyatakan benar oleh user (14 Desember 2026).
- Tahap 1 (gedung latar lebih gelap, kabut berlapis) selesai dan disetujui
  user. Hasil: `preview/latar-tahap-1.png`.
- Tahap 3 (komponen jadi scene di `komponen/`, tanpa mengubah tampilan) selesai,
  MENUNGGU PERSETUJUAN USER. Hasil: `preview/komponen-tahap-3.png` (awal,
  tengah, gerobak; simpang, balik, dan gerobak versi lama sebagai pembanding).
  Bukti tampilan sama: sidik jari scene (posisi dunia, mesh, material, label,
  lampu, collision, MultiMesh; 2246 baris) identik dengan versi lama, kecuali
  rotasi dua OmniLight gerobak yang kini ikut rotasi gerobak (tidak berpengaruh
  pada omni). Objek material tetap 76; objek mesh turun 176 → 161 karena cache
  Kit kini dibagi semua komponen. Selisih piksel kamera tetap hanya pada riak
  hujan di aspal (bergantung waktu). Ke-15 scene di `komponen/` terbangun tanpa
  error bila dimuat sendirian. Komponen yang dibuka sendirian memakai warna dan
  emisi asli Kit (MINT 42fff0, emisi ×1), karena palet "Permukaan bercahaya"
  hanya diterapkan oleh gang.gd.
- Performa tahap 3 (preset Sedang, 1920x1080, versi lama dan baru diukur
  bergantian dari salinan project): pada GPU 83–84 °C lama awal 61.9–64.1,
  jalan 63.5–65.3, lari 65.0–68.9, lompat 63.4–65.3 FPS; baru awal 61.9–63.2,
  jalan 63.6–64.9, lari 66.6–66.9, lompat 64.4–65.2 FPS. Tidak ada selisih
  konsisten (±1 FPS). Saat GPU 79 °C baru awal 64.7. Laptop panas membuat titik
  awal hanya sekitar 2 FPS di atas 60.
- Blockout peta putaran (tahap rencana 5) selesai, MENUNGGU USER MENCOBA. Hasil:
  `preview/blockout-peta-atas.png` (peta dari atas, label chunk) dan
  `preview/blockout-putaran.png` (simpang, Jalan Braga, gang kedua, pelataran).
  Uji otomatis: kurir berlari mengelilingi putaran dan kembali ke awal dalam
  25.8 s tanpa jatuh (y terendah -0.003); 10 uji dorong ke barikade, pagar, dan
  blok semuanya tidak tembus. Perubahan di gang lama: gerbang BANDUNG dibuka
  (pintu logam dan teks "07 / BDG" hilang) dan dinding tak terlihat di mulut gang
  dihapus; sidik jari menunjukkan tidak ada perubahan lain di gang.
- "Lebih hidup" Jalan Braga, rencana 6 tahap dari user (14 Desember 2026):
  1 satu gedung contoh, 2 semua gedung Braga bervariasi (tidak ada kembar
  berdekatan), 3 gang kedua (pintu, jendela, pipa, AC, poster, lampu), 4 ujung
  jalan: barikade proyek + lampu peringatan + siluet gedung dan kabut, 5 nuansa
  cyberpunk (neon, hologram, kabel) dengan art deco tetap terlihat + lampu lembut
  mengikuti karakter, 6 suara ambient CC0 (hujan, radio, warung, langkah).
  Aturan user: pakai modul yang ada, teks dan warna bisa diubah dari Inspector,
  jangan ubah karakter, kontrol, dan gang pertama, minimal 60 FPS 1920x1080
  (RTX 3050 4 GB), lapor FPS tiap tahap, berhenti tiap tahap.
  - Tahap 1 selesai dan disetujui user (lanjut tahap 2 berikutnya): GEDUNG MERAPI (sisi timur, z 0..8,
    `GEDUNG_HIDUP` = 13 di `chunk_jalan_braga.gd`) memakai mode hidup. Etalase:
    ROTI SARI (roti) dan BUTIK NONA (butik, dua manekin). Shader baru
    `material/interior.gdshader`, `kaca.gdshader`, `neon_kedip.gdshader`.
    Hasil: `preview/braga-hidup-tahap-1.png`. Chunk lain identik (sidik jari
    tanpa ChunkJalanBraga), uji putaran lolos. FPS (Sedang, 1920x1080, GPU
    67 °C): awal gang 65.6–66.7 (630 draw, tidak berubah), depan Merapi
    97.7–104.4, etalase Merapi 96.0–102.9, Merapi miring 96.6–101.0, Braga
    utara ke selatan 98.3.
  - Tahap 2, dua blok pertama (MENUNGGU DICEK USER). Blok dekat akses gerbang
    berisi Toko De Zon dan Bioskop Rialto. Blok utara berisi Bank Dagang dan
    Apotek Santosa. Sembilan etalase memakai interior sesuai toko, termasuk
    rak obat dan loket penukaran dengan papan kurs. Keempat gedung dapat
    disetel dari Inspector di `peta/ChunkJalanBraga.tscn`. Hasil:
    `preview/braga-hidup-tahap-2-dua-blok.png`. Uji putaran 25.68 s
    (y terendah -0.003), ketiga ruas trotoar yang diperiksa tersambung.
    FPS sebelum/sesudah pada Sedang 1920×1080 (RTX 3050 Laptop), rerata
    sekitar 4 s per titik: awal gang 65.9/60.7, blok dekat gerbang
    100.5/78.2, blok utara 102.1/77.6. Sudut dekat etalase sesudah perubahan
    78.8–85.1 FPS.
- Dekorasi chunk Jalan Braga selesai, MENUNGGU DICEK USER. Hasil:
  `preview/jalan-braga-dekor.png` (utara ke selatan, tengah, selatan ke utara,
  gang kedua ke timur). Chunk lain tidak berubah: sidik jari scene tanpa
  `Peta/ChunkJalanBraga` identik sebelum dan sesudah. Uji putaran tetap lolos
  (25.6 s, 10 uji dorong tidak tembus).
- Performa dekorasi Jalan Braga (preset Sedang, 1920x1080, kamera dikunci,
  `ukur_titik`): sebelum dekorasi (GPU 67 °C) / sesudah (GPU 76 °C):
  awal gang 66.5 / 65.0 FPS, draw 632 / 630, objek 2445 / 2398; Braga utara ke
  selatan 126.7 / 94.4; tengah 131.9 / 94.4; selatan ke utara 115.3 / 89.7
  (objek 2142 / 740); trotoar barat 128.3 / 111.9; simpang 120.5 / 109.7; gang
  kedua 105.5 / 96.6. Occlusion culling dimatikan untuk pembanding: awal gang
  727 draw / 2614 objek, Braga selatan ke utara 549 / 2666 (84.8 FPS). Titik
  awal gang tetap yang terberat dan hanya sekitar 5 FPS di atas 60.
- Performa blockout (preset Sedang, 1920x1080, GPU 76–80 °C): titik awal 63.5–66.2,
  jalan 66.2–67.7, lari 67.6–72.0, lompat 67.4–69.2 FPS; salinan sebelum tahap 3 di
  suhu sama 63.3/65.3/68.5/66.2. Saat berlari keliling putaran rata-rata
  101–108 FPS (chunk baru ringan).
- Tahap 2 (detail gang) selesai dan disetujui user. Hasil:
  `preview/detail-tahap-2.png`. Tanpa lampu baru, hanya LED emissive kecil.
- Performa setelah tahap 2 (preset Sedang, 1920x1080 layar penuh, RTX 3050
  Laptop): awal 69, tengah 75, motor 71–73, balik 71–73 FPS. Sebelum tahap 2:
  69/76/74/74. View "awal" (z=11.2) paling berat, sekitar 14.5 ms/frame,
  jadi sisa anggaran ke 60 FPS hanya sekitar 2 ms.
- Performa terakhir (setelah tahap 1, preset Sedang, 1280x720, RTX 3050
  Laptop): mulut gang 178 FPS, tengah gang 153 FPS. Angka lama dari screenshot
  user: sekitar 77–86 FPS, 11.7–13 ms/frame. Preset Tinggi belum tercatat.

### Pekerjaan yang belum di-commit
Branch aktif: `heroine-tahap-2` (commit 842d511 di atas 18c17a8 di `main`).
Belum di-commit: `kurir.gd`, `AGENTS.md`, `MATERIAL.md`, `PENCAHAYAAN.md`,
semua file baru di `assets/characters/` selain yang ada di 842d511, `karakter/`,
dan preview `heroine-tahap-3*`, `heroine-mixamo-v2`, `karakter-*-tahap-4`.
Tahap 3 (komponen) juga belum di-commit dan menumpuk di atas pekerjaan heroine
di working tree yang sama: `gang.gd`, `bentuk.gd`, `Braga.tscn`, `Cuaca.tscn`,
folder `komponen/` (termasuk `detail_gang.gd` yang dipindah dari root),
`PENCAHAYAAN.md`, `MATERIAL.md`, `preview/komponen-tahap-3.png`.
- Jangan commit `.mcp.json` (path pribadi Blender MCP).
- File ekstrak tekstur Godot di `assets/characters/` (`heroine_0.jpg`,
  `heroine_mixamo*_N.png`, dan `.import`) dibuat ulang otomatis oleh Godot.
- FBX mentah Mixamo jangan dipublikasikan (lihat MATERIAL.md).
- Aturan 6 hanya menyebut CC0 atau milik user; heroine memakai CC BY 4.0
  (Meshy) dan ketentuan Mixamo. Perlu keputusan user untuk memperbarui aturan.
- Game belum punya layar kredit; atribusi Meshy wajib saat dirilis.

### Catatan teknis dan pekerjaan setengah jadi
- **Chunk B dan D belum didekorasi** (chunk C sudah). Masih bentuk polos abu-abu
  (blok bangunan, lantai, barikade, pagar proyek, LampuJalan). Celah antar gedung
  latar di utara simpang ditutup dinding tak terlihat, belum pagar. Tiang lampu
  simpang dan patok di mulut gang masih tanpa collision kecuali LampuJalan.
- **Hujan hanya turun di gang.** Emitter hujan di `Cuaca.tscn` hanya menutup
  gang (extents X 1.23, Z 14.92); simpang, Jalan Braga, dan gang kedua kering.
  ReflectionProbe ada di gang, simpang, serta dua blok yang sudah didetailkan
  pada tahap 2 Jalan Braga.
- Belum ada streaming chunk: semua chunk selalu dimuat.
- **LOD dan occlusion (sejak dekorasi Jalan Braga).** `project.godot` menyalakan
  `rendering/occlusion_culling/use_occlusion_culling`. Penghalangnya baru
  `BoxOccluder3D` di dalam tiga massa chunk C (`penghalang()` di `chunk.gd`),
  jadi gang dan Jalan Braga tidak saling menggambar di balik blok. Mesh
  prosedural tidak punya LOD mesh otomatis (hanya mesh impor), jadi "LOD" di
  proyek ini = visibility range: rincian fasad gedung art deco hilang di atas
  40 m, props trotoar dan bangku di atas 30–35 m, kusen dan isi etalase di atas
  32 m, ornamen LampuKlasik di atas 40 m. Badan gedung, mahkota, jendela, neon,
  panel cahaya etalase, dan lentera selalu tampil. Lampu baru tanpa bayangan;
  OmniLight LampuKlasik memakai distance fade.
- Sisi gedung art deco yang menghadap simpang (z -15) dan gang kedua masih
  polos (krem), belum diberi jendela.
- **Gedung latar** (beres di tahap 1): `fasad_jauh.gdshader` tetap
  `render_mode unshaded` (tidak menerima lampu dan bayangan), tetapi warnanya
  kini gelap dan ada kabut 3 lapis per baris gedung di dalam shader. FogVolume
  simpang (`kabut_simpang.gdshader`) dua lapis dengan emisi rendah. Lapisan
  jauh dibuat di shader fasad karena Volumetric Fog Length environment hanya
  36 m, jadi FogVolume tidak menjangkau baris gedung terjauh.
- **Sisa gerbang utara:** lampu `Lampu/GerbangBraga` di z=-13.6 masih ada
  walau gerbang BRAGA sudah dihapus (dibiarkan di tahap 3 supaya tampilan tidak
  berubah). `Gerbang.tscn` masih membuat 5 menara latar lama di belakang
  gerbang selatan (sistem latar terpisah dari `GedungLatar`).
- **Posisi gerobak di-hardcode di tiga tempat:** `gang.gd` (penempatan
  Gerobak), `hujan.gdshader` (clip area 1.15, 8.85, rotasi -0.16), dan
  `komponen/detail_gang.gd` (toko 7 dilewati karena berhadapan dengan gerobak).
  Lampu dan uap panci sudah ikut di `Gerobak.tscn` sejak tahap 3.
- **Detail gang (tahap 2):** motor ada di depan toko 3, jadi toko itu tidak
  diberi benda lantai. Benda lantai berada di x lokal 0.05 dan 1.3, paling jauh
  0.6 m dari dinding, masing-masing dengan `solid()`. Kabel menyeberang di
  z 11, 3, -2.7, -7.6, -13 dengan titik terendah ≥ 3.7 m. Ujung kabel lepas
  berada di |x| ≤ 1.38 supaya tidak menembus AC lama. Label3D judul poster
  memakai `shaded = true` dan tetap ikut `update_palette()` lewat meta "hue".
  Material `benda`/`poster` sengaja tidak disimpan di `k.materials`.
- **Dokumentasi belum mengikuti simpang (sebagian beres):** FogVolume,
  `fasad_jauh`, dan `kabut_simpang` sudah didokumentasikan di tahap 1.
  `PENCAHAYAAN.md` dan `MATERIAL.md` belum menyebut lampu simpang dan
  `pintu_lipat`.
- **File .uid** untuk `cuaca.gd`, `kualitas.gd`, `hujan.gdshader`,
  `uap.gdshader`, dan shader di `material/` sudah dibuat oleh impor di tahap 2.
  Belum di-commit (lihat di atas).
- `Braga.tscn` menulis `load_steps=6` padahal resource-nya 5. Tidak berbahaya.
- `kurir.gd` memanggil `get_node("Kualitas")` dan memformat teks HUD setiap
  physics frame. Ringan, tapi bisa di-cache.

### Risiko performa
- Setiap `box()`/`pill()` dari `bentuk.gd` (juga di komponen) menjadi satu `MeshInstance3D`.
  Gang ini kira-kira berisi 2.000-an node mesh, artinya ribuan draw call,
  ditambah pass bayangan dari 3 OmniLight berbayang. Ini sumber beban terbesar.
  Saat menambah detail atau merapikan komponen (tahap 3), utamakan
  `MultiMeshInstance3D` untuk objek berulang, atau gabungkan mesh statis.
  Biaya terbesar ada di jumlah segitiga (`box()` sekitar 300 segitiga), bukan
  draw call. Pada MultiMesh, set `radial_segments`/`rings` secara eksplisit
  (default SphereMesh sekitar 4.000 segitiga), dan matikan `cast_shadow` untuk
  benda yang menempel di dinding.
- Lampu: 13 OmniLight di scene + 4 lampu simpang + 4 SpotLight rolling door.
  Batasi lampu berbayang; lampu baru default `shadow_enabled = false`.
- SSR (128 step), SSAO, volumetric fog, dan TAA aktif. Cek FPS tiap tahap.

## Rencana tahap (kerjakan berurutan, tunggu persetujuan tiap tahap)

1. ~~Gedung latar terlalu terang dan rata, kabut kurang berlapis.~~ Selesai.
2. ~~Detail gang: kabel, poster, AC, meteran listrik, tempat sampah, peti, pot,
   motor terparkir.~~ Selesai.
3. Merapikan komponen jadi scene yang bisa dipakai ulang. Selesai, menunggu
   persetujuan user (lihat Status).
4. Karakter wanita (GLB) dan animasi. Dikerjakan sebelum tahap 3 (heroine
   Meshy + Mixamo), menunggu persetujuan user.
5. Perluasan peta: blockout putaran (gang, simpang, Jalan Braga, gang kedua)
   per chunk dengan barikade dan pagar proyek. Selesai, menunggu user mencoba
   jalan keliling.
6. Dekorasi chunk Jalan Braga: gedung art deco, trotoar, lampu klasik, etalase.
   Selesai, menunggu dicek user. Chunk B dan D belum didekorasi.
7. NPC dan misi antar paket.

## Jalan Braga hidup, branch `malam/braga-hidup`

Enam prioritas pada branch ini dikerjakan berurutan sesuai instruksi malam
14 Desember 2026, dengan satu commit setelah setiap prioritas lolos uji.
Hasil dan cara uji per prioritas ada di `LAPORAN_MALAM.md`.

1. Kopi Djawa, Bank, Penukaran dan Loket mendapat isi etalase tambahan.
   Uap Jalan Braga dibatasi pada mesin kopi dan dua got. Tiga lampu isi
   lokal membantu membaca lajur dan kurir. Gang pertama tetap memakai
   pencahayaan dan uap miliknya sendiri.
2. `peta/pejalan_braga.gd` menggerakkan sepuluh warga pada lima ruas
   trotoar. Pasangan berhenti mengobrol dengan gestur sebelum berpisah.
   Visual memakai lima MultiMesh tanpa bayangan. `posisi_obrolan()`
   menyediakan titik obrolan aktif bagi audio.
3. `komponen/LaluLintasBraga.tscn` menempatkan satu angkot listrik dan satu
   motor pada dua lajur kiri jalan. Keduanya mengurangi laju saat kurir
   menutup lintasan, lalu melanjutkan setelah jalur bebas. Grup
   `kendaraan_braga` menyediakan posisi dan `laju` tiap kendaraan.
4. `peta/suasana_braga.gd` memuat drone patroli, hologram info angkot,
   dan kucing trotoar Rialto. Etalase tertentu memakai neon berkedip dan
   riak hujan Jalan Braga diperkuat lewat parameter instance aspal.
5. `peta/audio_braga.gd` mengatur audio Jalan Braga dari status hujan,
   kedekatan radio Kopi Djawa, obrolan NPC, laju kendaraan, serta langkah
   kurir. File OGG bersumber CC0 di `assets/audio/braga/`, dengan sumber
   dan penyesuaian tercatat di `MATERIAL.md`.
6. Seluruh 11 gedung dan 23 etalase Jalan Braga (termasuk Wisma Kencana,
   Gedung Sinar, Hotel Parahyangan 77, Gedung Merapi, Rumah Dansa, Kantor
   Pos 77, dan Pasar Seni) kini diatur langsung di `peta/ChunkJalanBraga.tscn`
   dengan `hidup = true`, `detail_toko = true`, variasi gaya/warna/neon/props
   tanpa kembar berdekatan, serta pajangan patung dan label elektronik yang
   dapat diedit lewat Inspector (`papan_loket`). Kedua trotoar tersambung
   penuh 44,20/44,60 m hingga pagar proyek; kedua `ReflectionProbe` diperluas
   menutup seluruh Jalan Braga, ditambah 2 lampu aksen lokal timur-selatan
   (`LampuDansa`, `LampuPasarSeni`) tanpa bayangan, serta `AcKipas` memakai
   `cast_shadow = OFF` dan `visibility_range_end = 35 m`.

## Cara menjalankan dan mengecek

- Generator OSM sekarang merakit jalan basah, trotoar, marka, lampu, perabot
  jalan, dan toko dari data di seluruh 87 chunk. `peta/detail_osm.gd` memakai
  batch `DetailGang` untuk etalase interior, kanopi, pintu, neon, bangku, pohon,
  dan kabel. Dunia berbagi `material/MalamBraga.tres`, dengan pool lampu lokal
  yang diatur `peta/preset_osm.gd`. Jalankan audit tangkapan dan FPS memakai
  `preview/.uji-malam/audit_osm.gd` di preset Sedang. Hasil ada di
  `preview/osm-semua/` dan `LAPORAN_MALAM.md`.

- Perbaikan lanjutan 15 Desember 2026 (branch tetap `malam/braga-hidup`, tanpa
  commit/push): fasad OSM memakai `material/fasad_osm.gdshader` dengan jendela
  prosedural tanpa node/lampu tambahan; kontras genangan Braga/simpang
  diperhalus melalui `lembut_genangan`, gang pertama tetap default.
  Footer atribusi minimap telah dihapus pada `7e6f834`; deteksi TiangRusak
  diperbaiki agar bumper mobil dan depan motor dapat merobohkan lampu.
  Uji `preview/.uji-malam/uji_perbaikan_visual.gd` lolos 12 lampu, ambang
  benturan, pemulihan, dan pool kaca 10 detik. FPS Sedang 1920×1080:
  awal 62,8 (15,92 ms), Braga utara 73,1 (13,68 ms), simpang 99,9 (10,01 ms).
  Screenshot `preview/perbaikan-sesudah_{awal,utara,simpang}.png`.
  Detail dan batas pengujian ada di `LAPORAN_MALAM.md`.

- Buka folder project di Godot 4.8, tekan F5.
- Pada salinan baru tanpa `.godot/`, impor dulu:
  `godot --headless --path "<folder>" --import`.
- Kontrol Keyboard/Mouse: WASD jalan, Shift lari, tahan Ctrl crouch, Spasi
  lompat, C Dash, mouse kamera, RMB bidik/LMB tembak, R reload, F8 ulang posisi.
  E interaksi/naik/turun kendaraan (W/S gas-rem, A/D setir, Spasi rem tangan),
  F11/Alt+Enter layar penuh, Esc lepas kursor, H hujan, F3 debug FPS, F4 preset
  grafis (kontrol aktual di kualitas.gd).
- Kontrol Gamepad: LS jalan/setir, RB/L3 lari, tahan LB crouch, A lompat/rem
  tangan, B Dash, X reload, RS kamera, Y/△ interaksi/naik/turun kendaraan,
  LT bidik/RT tembak saat berjalan; RT/LT gas-rem saat berkendara. Select ulang
  posisi, D-Pad↑ hujan, D-Pad↓ preset grafis.
- M menggilir minimap setempat, peta kota, dan tersembunyi. Kredit/keterangan
  lisensi OSM ada di dalam panel. F6 mengganti efek darah dan menyimpan pilihan
  dalam `user://preferensi.cfg`. Saat berkendara, E meminta kendaraan mengerem
  dahulu sebelum memilih tempat turun yang mempunyai lantai dan ruang cukup.
- Uji malam terbaru di `preview/.uji-malam/`: cakupan fasad `uji_fasad_osm.gd`,
  koridor `uji_koridor_osm.gd`, pengendaraan `uji_kendarai_osm.gd`, kerusakan
  dan pengaturan `uji_gameplay_osm.gd`, serta render `audit_osm.gd`.
- Pembaruan paket menyeluruh (gang + Braga): NPC organik low-poly Blender 5.3 (`assets/characters/npc_warga.glb`) untuk 10 warga Braga + 7 warga Gang Pertama (pedagang batagor, pelanggan, warga mengobrol, pejalan berpayung); audio hujan, langkah kaki, masak batagor (`masak_batagor.ogg`), obrolan, dan hujan visual aktif menyeluruh; denah landmark Braga asli (*Sumber Hidangan 1929*, *Gedung Gas Negara 1930*, *Braga Permai 1918*, *Toko De Zon 1925*, *Bioskop Majestic 1925*, *Bank DENIS/BJB 1936*, *Kimia Farma Braga 1920*, *Jl. Asia-Afrika • Gedung Merdeka 2077*); serta kendaraan `VehicleBody3D` yang dapat dikendarai (`komponen/KendaraanKendarai.tscn`: `MobilBraga` & `MotorBraga`). Screenshot: `preview/braga-gang-lengkap.png`.
- Cek tiap tahap: tidak ada error/warning baru di Output, FPS ≥ 60 di
  preset Sedang, screenshot disimpan di `preview/`.
- Jalur jalan harus bebas: tidak ada collision setinggi badan (y 0.05–1.6) di
  |x| < 0.9 untuk z -14.5..14.5, kecuali gerobak. Tahan W dari titik awal,
  kurir harus sampai z < -13.
- Putaran harus bisa dikelilingi: titik (0,-13) → (0,-19.5) → (18,-18) →
  (18,17.3) → (0,17.5) → (0,13) → awal, tanpa jatuh, dan kurir yang didorong
  ke tiap barikade/pagar/blok tidak boleh tembus.


### Kendaraan versi 2 (review 15 Desember 2026)

Model aktif assets/vehicles/kendaraan_cyber.glb dibangun melalui
buat_kendaraan.py + desain_kendaraan_v2.py: 9 mesh, 16.600 segitiga,
7 nama/pivot rig lama dipertahankan. Mobil coupe dan motor streetfighter
orisinal memakai pelek non-emissive dan ban/jok tersendiri. Bodi angkot tetap,
pelek shared ikut berubah. Suara motor memakai Electric Scooter oleh IENBA
(CC0), pilihan pengguna; lihat MATERIAL.md dan SUMBER.json. Foto, audio, dan
hasil uji tahap ada di preview/kendaraan-v2 serta PROGRESS.md.

Lanjutan AFK: pengguna mengizinkan kedua tahap berikutnya tanpa jeda review.
Pose motor memakai IK tangan/pijakan dan ayunan kaki saat naik/turun; mobil
memiliki MobilInterior dan MobilSetir dengan visibility range 24 m, kaca
transparan serta panel pintu bagian dalam. Foto/uji ada di
preview/pose-pengendara dan preview/interior-mobil. Tujuh nama mesh/pivot lama
tetap kompatibel; setir interior mengikuti input setir kendaraan. Pengemudi
mobil masih disembunyikan saat berkendara seperti sebelumnya. Tidak ada
commit/push atas pekerjaan AFK; rincian dan batas verifikasi di PROGRESS.md.
