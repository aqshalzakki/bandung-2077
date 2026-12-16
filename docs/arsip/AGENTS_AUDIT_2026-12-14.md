# Arsip Audit & Catatan Historis AGENTS.md (14–15 Desember 2026)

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
