# Material Gang Braga

Empat set tekstur 1K disimpan di `res://textures/`. Setiap set menggunakan tiga JPG asli, yaitu Diffuse untuk warna, nor_gl untuk normal OpenGL, dan Rough untuk kekasaran. Mipmap diaktifkan untuk menjaga detail halus tetap stabil saat kamera bergerak. Game bisa berjalan tanpa mengambil aset dari internet.

| Resource | Pemakaian | Sumber CC0 |
|---|---|---|
| material/Aspal.tres | Jalur tengah gang. Masker genangan dibuat oleh shader. | [Asphalt 02](https://polyhaven.com/a/asphalt_02) |
| material/Bata.tres | Fasad dengan bata dan nat yang sudah lapuk. | [Brick Wall 001](https://polyhaven.com/a/brick_wall_001) |
| material/Beton.tres | Fasad berselang, kaki tembok, dan tepi jalan. | [Concrete Wall 001](https://polyhaven.com/a/concrete_wall_001) |
| material/Logam.tres | Pipa, penutup toko dan daun gerbang dengan bekas karat. | [Rusty Metal 06](https://polyhaven.com/a/rusty_metal_06) |
| material/Neon.tres | Material dasar emissive. Scene membuat variasi warna dan daya untuk papan serta lampu. | Dibuat di Godot tanpa gambar eksternal. |
| material/TrotoarBraga.tres | Tegel batu andesit/terazo 4×4 (50 cm/ubin, triplanar) pada trotoar barat & timur Jalan Braga (`textures/trotoar_braga_{albedo,normal,rough}.png`). | Orisinal proyek (CC0). Template Material Maker: `tools/material_maker/trotoar_braga.ptex`; generator offline 1K: `tools/buat_pbr_trotoar_braga.py`. |
| komponen/vfx_tempur.gd | Material partikel billboard & cincin kejut additive emissive (`BLEND_MODE_ADD`, unshaded, tanpa bayangan) untuk percikan impak (standar/EMP/API) dan ledakan cyber. | Dibuat di Godot tanpa tekstur eksternal. |

[Sumber lisensi Poly Haven](https://polyhaven.com/license) dan [ringkasan CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Lisensi sumber berlaku untuk tekstur. Warna pencahayaan, penyetelan material, dan masker genangan dibuat di proyek.

## Mengatur genangan

Buka `material/Aspal.tres` di Inspector. Pada Shader Parameters, **Genangan** mengatur luas area berair. **Skala Genangan** mengatur ukuran bentangan genangan dari `material/GenanganNoise.tres` (`NoiseTexture2D` 512×512 seamless berbasis `FastNoiseLite` OpenSimplex2 FBM 4 oktaf, `seed = 2077`). **Kekasaran Air** mengaburkan pantulan saat dinaikkan. **Riak** menambah variasi kecil pada arah pantulan (juga mengambil sampel dari `peta_genangan`). **Ukuran Meter** mengatur panjang satu pengulangan foto aspal.

**WorldEnvironment → Environment → SSR** memantulkan neon yang terlihat kamera. Tiga ReflectionProbe di bawah **Pantulan** memberi pantulan perkiraan ketika sumber berada di luar layar. Setiap probe memakai box projection dan memperbarui tangkapannya sekali. Kurir ada pada render layer terpisah agar tidak tertinggal di tangkapan statis.

Jalankan game lalu berjalan melewati gerobak. Lihat jalan sambil memutar kamera perlahan. Untuk membandingkan kontribusi SSR, matikan dan hidupkan SSR pada Environment saat posisi kamera tetap. Kilau dari lampu dan probe tetap terlihat saat SSR dimatikan.

Pada salinan proyek baru tanpa cache impor, jalankan Godot dengan `--headless --path "lokasi proyek" --import` sekali sebelum menjalankan game lewat command line.

## Gedung latar dan kabut simpang

`material/fasad_jauh.gdshader` (fasad gedung latar, jendela prosedural) dan `material/kabut_simpang.gdshader` (FogVolume simpang) tidak memakai tekstur. Cara menyetelnya ada di PENCAHAYAAN.md, bagian "Gedung latar dan kabut simpang".

## Detail gang (tahap 2)

`komponen/detail_gang.gd` (scene `DetailGang.tscn`) menaruh benda kecil di gang lewat kode: meteran listrik, AC, poster, stiker, tempat sampah, peti, pot, kabel menjuntai, dan satu motor. Tidak ada tekstur atau aset luar.

| Resource | Pemakaian | Sumber |
|---|---|---|
| material/benda.gdshader | Benda berulang (MultiMesh), fasad Art Deco, pilaster, lis, kerb, dan kabel. Warna diambil dari instance/vertex color (sRGB ke linear). Untuk non-emissive (`nyala <= 0.01`), memakai `peta_detail` (`material/GenanganNoise.tres` yang diikat di `komponen/detail_gang.gd`) secara world-space dominant-axis untuk tekstur mikro/makro weathering, variasi tone, ground grime di bagian bawah (`y = 0..1.45`), micro-normal bump halus, serta variasi roughness/specular untuk kilau basah hujan tanpa menambah draw call. Uniform `nyala` memberi emisi dan `kasar` mengatur roughness dasar. | Dibuat di proyek. |
| material/poster.gdshader | Poster dan stiker prosedural pada QuadMesh MultiMesh. `INSTANCE_CUSTOM.x` memilih layout (0 acara, 1 garis, 2 "dicari" dengan sobekan nomor, 3 stiker bulat), `.y` seed variasi, `.z` warna kertas. Instance color menjadi warna aksen. Judul poster memakai Label3D. | Dibuat di proyek. Semua judul fiktif, bukan merek nyata. |

Sejak dekorasi Jalan Braga, `benda.gdshader` juga dipakai gedung art deco: jenis `jendela` (material `redup`, `nyala` 0.9) untuk jendela menyala, `dinding` untuk pilaster, lis, kerb, saluran air, dan marka jalan, `benda` untuk bangku.

### Overhaul Grafik Tahap 1 — Material Fasad & Props (16 Desember 2026)

Selain upgrade pada `material/benda.gdshader` dan pengikatan `peta_detail` (`material/GenanganNoise.tres`) di `komponen/detail_gang.gd`, material dasar non-emissive (`glow == 0`) di `bentuk.gd` (`paint()`) juga diperbarui agar tidak lagi tampil plastik seragam: memakai peta normal dan kekasaran `textures/concrete_wall_001_nor_gl.jpg` serta `textures/concrete_wall_001_Rough.jpg` (Poly Haven CC0, world triplanar `uv1_scale = 0.55`, filter linear mipmap anisotropik) dengan `metallic = 0.14`, `roughness = 0.76`, dan `normal_scale = 0.28`.

### Overhaul Grafik Tahap 3 — Efek Basah Hujan Kendaraan, Kanopi & Trotoar (16 Desember 2026)

- **Kendaraan (`komponen/kendaraan_kendarai.gd`, `komponen/lalu_lintas_braga.gd`, `komponen/motor.gd`)**: material `Bodi` dan `Kaca` serta bodi skuter memakai `clearcoat_enabled = true` (`clearcoat = 0.85–0.92`, `clearcoat_roughness = 0.06–0.10`, `metallic_specular = 0.82–0.90`, `roughness = 0.10–0.22`) untuk kilau basah hujan yang reflektif tanpa menambah draw call.
- **Kanopi Toko & Etalase (`komponen/toko.gd`, `komponen/etalase.gd`)**: memakai material basah di-cache per warna dengan `clearcoat_enabled = true` (`clearcoat = 0.75–0.78`, `clearcoat_roughness = 0.12`, `metallic_specular = 0.78–0.80`).
- **Trotoar & Sinkronisasi Cuaca (`material/TrotoarBraga.tres`, `cuaca.gd`)**: `TrotoarBraga.tres` mendapat tint lembap (`Color(0.78, 0.82, 0.88, 1)`), `roughness = 0.62`, `metallic_specular = 0.80`, dan `clearcoat = 0.68` (`clearcoat_roughness = 0.14`). Tombol hujan `H` di `cuaca.gd` (`atur_hujan()`) kini ikut menyelaraskan status basah/kering pada `Beton.tres` dan `TrotoarBraga.tres`.

### Overhaul Grafik Tahap 4 — Material Musuh/NPC & VFX Tempur Sinematik (16 Desember 2026)

- **Material Musuh (`komponen/musuh_cyber.gd`)**: `_buat_mat()` kini menambahkan *rim light* (`rim = 0.44–0.58`, `rim_tint = 0.55`) pada seluruh bagian non-emissive, tekstur armor logam (`rusty_metal_06_nor_gl.jpg` + `rusty_metal_06_Rough.jpg` triplanar + `clearcoat = 0.52`), dan tekstur kain (`concrete_wall_001_nor_gl.jpg` triplanar).
- **Material NPC Warga & Payung Basah (`peta/pejalan_braga.gd`)**: MultiMesh warga memakai normal tekstur kain (`concrete_wall_001_nor_gl.jpg`, `uv1_scale = 4.2`) + *rim light* (`rim = 0.48`), sedangkan `payung` dan `g_payung` memakai material terpisah `cat_payung` dengan *clearcoat* hujan (`clearcoat = 0.85`, `roughness = 0.24`, `rim = 0.55`).
- **VFX Tempur Sinematik (`komponen/vfx_tempur.gd`, `komponen/sistem_tembak.gd`)**: menambahkan pool partikel `AsapLaras` (`JUMLAH_ASAP = 3`, `GPUParticles3D`), mengubah `flash_mesh` menjadi bintang 3 bidang bersilang *additive emissive* (`emission_energy_multiplier = 8.5`), dan memperkuat `flash_lampu` (`omni_range = 5.5`, `light_energy = 5.4`, durasi `0.065` dtk dengan decay halus dan warna mengikuti elemen senjata `EMP`/`API`/normal).

### Perapihan `karakter/` Lama & Shader Bodi Kendaraan (16 Desember 2026)

- **Bodi Kendaraan (`material/bodi_kendaraan.gdshader`, `komponen/lalu_lintas_braga.gd`, `komponen/kendaraan_kendarai.gd`)**: shader *local-space dominant-axis* memakai `peta_detail` (`material/GenanganNoise.tres`) untuk variasi cat metalik, *micro-normal* halus, garis panel pintu & trim bawah, cipratan *road grime* basah di bagian bawah bodi, *clearcoat* hujan, serta strip livery krem angkot Bandung (`livery_angkot = 1.0`) tanpa menambah draw call.

### Upgrade Geometri & Material NPC Warga (16 Desember 2026)

- **Geometri NPC (`assets/characters/buat_npc.py` → `assets/characters/npc_warga.glb`)**: diperhalus di Blender 5.3 (`loft_profile` 20 segmen, bevel pada detail kotak/sol/gagang/ransel, ransel urban + tali bahu, rambut berlapis, serta kubah payung 16 sisi; `3540 tris`, 5 bagian MultiMesh).
- **Material NPC (`material/npc_warga.gdshader`, `peta/pejalan_braga.gd`)**: shader *local-space dominant-axis* memakai `peta_detail` (`material/GenanganNoise.tres`) untuk tekstur tenunan kain, efek lembap hujan di bahu/atas, *micro-normal*, dan *rim light* (`RIM = 0.50`). Payung memakai `adalah_payung = 1.0` dengan *clearcoat* *waterproof* (`0.88`) dan 16 rusuk radial.

Variasi memakai RandomNumberGenerator dengan seed tetap per toko, jadi hasil di editor sama dengan di game. Untuk mengganti judul poster, ubah daftar `JUDUL` di `komponen/detail_gang.gd`. Motor (plat fiktif "D 2077 BRG") adalah scene `komponen/Motor.tscn` di depan toko 3.

## Jalan Braga (dekorasi chunk)

Tidak ada tekstur atau aset baru. Jalan memakai `material/Aspal.tres` (genangan basah ikut tombol hujan), trotoar memakai `material/Beton.tres`. Gedung, etalase, dan lampu klasik memakai warna Kit (`bentuk.gd`) dan `benda.gdshader`. Panel etalase adalah material Kit beremisi 0.32 (cahaya ruang dalam tanpa lampu). Nama gedung dan toko fiktif.

## Jalan Braga lebih hidup

| Resource | Pemakaian | Sumber |
|---|---|---|
| material/interior.gdshader | Interior mapping prosedural (warung, toko buku, apotek, roti, kamar, butik) untuk jendela (MultiMesh: INSTANCE_CUSTOM x jenis, y seed, z nyala, w orang lewat; instance color = warna cahaya) dan etalase (instance uniform `info_ruang`, `warna_cahaya`). Mesh wajib BoxMesh satuan yang diskalakan. | Dibuat di proyek, tanpa tekstur. |
| material/kaca.gdshader | Kaca etalase transparan, fresnel, pantulan jalan palsu. | Dibuat di proyek. |
| material/neon_kedip.gdshader | Neon berdenyut halus dan sesekali padam sekejap (`warna`, `energi`, `fase`). | Dibuat di proyek. |

## Fasad toko Jalan Braga

De Zon, Rialto, Bank Dagang dan Apotek Santosa memakai tekstur beton dan logam Poly Haven CC0 yang sudah ada. `Beton.tres` diberi tint sesuai `warna` gedung, dan `Logam.tres` dipakai untuk plin fasad. Poster, kabel, pipa, rak obat, loket, dan barang pajangan dibuat dari geometri dan shader proyek. Teks kurs adalah data fiktif di `papan_loket`. Warna lampu, neon, dan judul poster bisa diedit pada instans gedung di `peta/ChunkJalanBraga.tscn`.

Sejak Prioritas 6, seluruh 11 gedung dan 23 etalase Jalan Braga (Wisma Kencana, Gedung Sinar, Hotel Parahyangan 77, Toko De Zon, Bioskop Rialto, Bank Dagang, Apotek Santosa, Gedung Merapi, Rumah Dansa, Kantor Pos 77, dan Pasar Seni) memakai setelan fasad hidup dan `detail_toko` yang sama di `peta/ChunkJalanBraga.tscn`. Pajangan elektronik (`JAM & OPTIK`, `RADIO SINAR`, `PAKET KILAT`) membaca judul dari `papan_loket`, dan etalase `PATUNG` di Pasar Seni menampilkan tumpuan serta patung abstrak prosedural (tanpa aset eksternal tambahan).

Mesin dan teko Kopi Djawa, meja loket, dan terminal bank memakai geometri prosedural proyek. Uap tipis Jalan Braga memakai shader `uap.gdshader` melalui scene partikel tersendiri.

Aspal Jalan Braga memakai parameter instance `pengali_riak_lokal = 1.55` pada `basah.gdshader`. Tombol H tetap mengatur hujan melalui material aspal bersama. Nilai pengali default 1.0 dipakai oleh permukaan lain. Drone, kucing, dan hologram halte memakai mesh dan shader prosedural proyek.

## Audio game — penggantian CC0, 15 Desember 2026

Seluruh 17 file suara lama diganti dengan aset CC0; dua variasi langkah baru
menjadikan total 19 file OGG Vorbis 44,1 kHz. Hujan dan kota memakai stereo;
sumber 3D memakai mono. Game membaca semuanya dari disk, tanpa internet.
Sumber, nama berkas asli, pengolahan, dan SHA-256 setiap file ada di
[`assets/audio/SUMBER.json`](assets/audio/SUMBER.json). Skrip pengolahan:
[`tools/olah_audio_cc0.py`](tools/olah_audio_cc0.py).

| File di assets/audio/ | Pembuat dan halaman sumber (semuanya CC0 1.0) | Hasil |
|---|---|---|
| `braga/hujan.ogg` | [Joseph SARDIN](https://bigsoundbank.com/rain-on-concrete-s1289.html) | 58 dtk, stereo |
| `braga/kota_malam.ogg` | [TinyWorlds](https://opengameart.org/content/scifi-city-ambient-loop) | 28.104 dtk, stereo |
| `braga/radio.ogg` | [cinameng / James Gargette](https://opengameart.org/content/pynchon) | 32.776 dtk, mono |
| `braga/obrolan.ogg` | [Joseph SARDIN & Axeline T.](https://bigsoundbank.com/small-restaurant-conversations-s3542.html) | 46 dtk, mono |
| `braga/masak_batagor.ogg` | [DenisChardonnet](https://bigsoundbank.com/rissole-in-a-pan-s0314.html) | 16 dtk, mono |
| `braga/kendaraan.ogg` | [YCbCr](https://opengameart.org/content/generator-loop) | 5.196 dtk, mono |
| `braga/klakson.ogg` | [Joseph SARDIN](https://bigsoundbank.com/recent-car-horn-1-s0257.html) | 0.215 dtk, mono |
| `braga/pintu.ogg` | [Joseph SARDIN](https://bigsoundbank.com/car-hood-closing-s0119.html) | 0.328 dtk, mono |
| `braga/rem_basah.ogg` | [Joseph SARDIN](https://bigsoundbank.com/tire-squeal-s0500.html) | 0.736 dtk, mono |
| `braga/langkah_1.ogg` | [Kenney](https://kenney.nl/assets/impact-sounds) | 0.1 dtk, mono |
| `braga/langkah_2.ogg` | [Kenney](https://kenney.nl/assets/impact-sounds) | 0.105 dtk, mono |
| `braga/langkah_3.ogg` | [Kenney](https://kenney.nl/assets/impact-sounds) | 0.101 dtk, mono |
| `braga/langkah_4.ogg` | [Kenney](https://kenney.nl/assets/impact-sounds) | 0.098 dtk, mono |
| `braga/mendarat.ogg` | [Kenney](https://kenney.nl/assets/impact-sounds) | 0.379 dtk, mono |
| `braga/tabrak_npc.ogg` | [Kenney](https://kenney.nl/assets/impact-sounds) | 0.337 dtk, mono |
| `braga/tabrak.ogg` | [Kenney](https://kenney.nl/assets/impact-sounds) | 0.165 dtk, mono |
| `destructible/pecah_kayu.ogg` | [rubberduck](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) | 0.147 dtk, mono |
| `destructible/pecah_keramik.ogg` | [rubberduck](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) | 0.852 dtk, mono |
| `destructible/pecah_kaca.ogg` | [rubberduck](https://opengameart.org/content/75-cc0-breaking-falling-hit-sfx) | 0.635 dtk, mono |

Hujan beton mengganti loop hujan pendek; masak memakai rekaman penggorengan.
Radio lokal memakai PYNCHON (lo-fi elektronik). Mesin memakai Generator (loop),
disaring untuk dengung penggerak listrik. Penutup kap mobil dipakai sebagai
foley pintu kendaraan. Pot pecah memakai rekaman batu pecah yang menyerupai
bahan keras/terakota; ini adaptasi foley, bukan rekaman pot keramik tersendiri.
Obrolan berasal dari restoran berbahasa Prancis: dipakai pelan sebagai gumaman
latar, bukan dialog Indonesia. Musik tetap hanya berasal dari radio toko.

Loop ambient diberi crossfade; transien dipangkas jeda awalnya dan diberi
fade pendek. Level RMS/peak dikendalikan, tanpa pemotongan digital; detail
parameter disimpan pada manifest. `audio_braga.gd` memulai loop pada posisi
acak agar salinan obrolan tidak berfase sama. Empat kontak sepatu beton dipakai
bergantian, dengan variasi volume/pitch kecil dan waktu kontak kaki yang sama.
Hujan lebih terbaca, musik radio lebih rendah, dan langkah lebih jelas.

Lisensi CC0 membolehkan penggunaan, perubahan, dan distribusi komersial.
Salinan lisensi Kenney ada di `assets/audio/lisensi/Kenney-Impact.txt`.
Kredit sumber lainnya ada di `assets/audio/lisensi/README.md` dan CREDITS.md.
Unduhan mentah lokal ada di `preview/audio-baru/sumber/`; tidak dibutuhkan
untuk memainkan game. Aset terdahulu dan keterangan sintesis audio lama pada
laporan historis tidak lagi menggambarkan file audio aktif.

## Model kendaraan cyberpunk (`assets/vehicles/kendaraan_cyber.glb`)

Dibuat prosedural di proyek dengan [buat_kendaraan.py](assets/vehicles/buat_kendaraan.py)
dan [desain_kendaraan_v2.py](assets/vehicles/desain_kendaraan_v2.py), Blender 5.3
headless, lisensi milik proyek. Versi aktif berisi 9 mesh: `MobilBodi`,
`MobilPintuKiri`, `MotorBodi`, `MotorStang`, `AngkotBodi`, `RodaMobil`, `RodaMotor`;
serta `MobilInterior` dan `MobilSetir`; 16.600 segitiga dan 13 material.
Nama/pivot lama mengikuti rig Godot yang sudah ada.
Bodi mobil menjadi coupe bersudut, kaca mengikuti kabin, fender memiliki
lengkung roda terbuka, pintu kiri tetap mesh terpisah. Motor memiliki fairing
berlapis, baterai, rangka, swingarm, suspensi, grip dan spion. Ban gelap, pelek
logam berjari/turbin dan jok matte memakai material tersendiri; pendar dibatasi
pada lampu dan penanda kecil. Geometri asli proyek, tanpa aset/model/tekstur
Cyberpunk 2077 yang disalin. [Daftar kendaraan GamesAtlas](https://www.gamesatlas.com/cyberpunk-2077/vehicles/)
dari pengguna hanya menjadi acuan arah visual. Tidak menambah lampu runtime.
Bodi angkot tetap, sedangkan roda mobil yang dipakainya ikut memakai pelek baru.

## Shader sorot kabut lampu (`material/sorot_kabut.gdshader`)

Shader aditif ringan (`unshaded, blend_add, depth_draw_never`) yang menghasilkan kerucut cahaya lembut di bawah `LampuKlasik` dan `LampuJalan` dengan fade Fresnel tanpa menambah node lampu. Trotoar `Beton.tres` ikut menurunkan `roughness` saat hujan aktif di `cuaca.gd`.

## Model NPC organik (`assets/characters/npc_warga.glb`)

Dibuat prosedural di proyek dengan [buat_npc.py](assets/characters/buat_npc.py) (Blender 5.3 headless, tanpa aset eksternal, lisensi milik proyek). Berisi 5 mesh organik halus (`Badan`, `Kepala`, `Lengan`, `Kaki`, `Payung`, total 1.784 segitiga) yang dipakai ulang lewat `MultiMeshInstance3D` oleh `peta/pejalan_braga.gd` untuk 10 warga Jalan Braga dan 7 warga Gang Pertama.

## Tipografi (Google Fonts, SIL OFL 1.1)

Empat file `.ttf` statis disimpan lokal di `assets/fonts/` dan di-preload di `bentuk.gd` (menggantikan `SystemFont` Bahnschrift agar konsisten di semua OS dan berjalan luring). Seluruhnya berlisensi **SIL Open Font License 1.1**.

| File | Konstanta | Pemakaian | Sumber (Google Fonts) |
|---|---|---|---|
| `assets/fonts/JosefinSans-Bold.ttf` | `FONT_DECO` | Nama & tahun gedung art deco Jalan Braga, papan nama etalase toko. | [Josefin Sans](https://fonts.google.com/specimen/Josefin+Sans) (SIL OFL 1.1) |
| `assets/fonts/ChakraPetch-Bold.ttf` | `FONT_CYBER` | Papan neon vertikal, reklame `BRAGA 2077`, gerbang `BANDUNG`, halte, pagar proyek, hologram angkot, label elektronik, judul HUD & tombol hujan. | [Chakra Petch](https://fonts.google.com/specimen/Chakra+Petch) (SIL OFL 1.1) |
| `assets/fonts/ShareTechMono-Regular.ttf` | `FONT_MONO` | Papan kurs & loket, jadwal bioskop/pos, nomor pintu gang, plat motor, LED trayek angkot, rute halte, dan baris petunjuk/FPS di HUD. | [Share Tech Mono](https://fonts.google.com/specimen/Share+Tech+Mono) (SIL OFL 1.1) |
| `assets/fonts/Oswald-Bold.ttf` | `FONT_POSTER` | Papan toko gang pertama, gerobak batagor, stensil rolling door, poster jalanan, dan papan menu Kopi Djawa. | [Oswald](https://fonts.google.com/specimen/Oswald) (SIL OFL 1.1) |

## Karakter wanita (tahap 4)

> **Tidak dipakai lagi.** Diganti heroine (lihat bagian "Karakter heroine"). File `karakter/` masih ada di disk dan belum dihapus.

| Resource | Pemakaian | Sumber |
|---|---|---|
| karakter/wanita.glb | Karakter pemain: satu mesh berkulit (±13.500 segitiga, 8 material), rangka 23 tulang, animasi `idle` (2 s) dan `walk` (1 s). Dipasang di `kurir.gd`. | Dibuat di proyek dengan `karakter/build_karakter.py` (Blender 5.3, skrip prosedural). Tidak memakai aset luar. Rujukan bentuknya turnaround milik user. |
| karakter/wanita_renda.png | Motif renda di gaun, digambar prosedural oleh skrip yang sama. Gaun tetap opaque dan dua sisi. | Diekstrak Godot dari GLB. |

Untuk mengubah model, sunting `karakter/build_karakter.py` lalu jalankan:
`blender -b --factory-startup --python karakter/build_karakter.py -- karakter/wanita.glb <folder_render>`.
Skrip menulis ulang GLB dan merender 4 tampak (`rest_*`, `walk_*`) ke folder render. Konstanta `LANGKAH` (1,8 m/s) di `kurir.gd` adalah kecepatan saat `walk` diputar 1x. Ubah konstanta itu jika panjang langkah di skrip diubah.

## Karakter heroine (Meshy, CC BY 4.0)

| Resource | Pemakaian | Sumber |
|---|---|---|
| assets/characters/heroine.glb | Model asli hasil image-to-3D, tidak diubah: 72.614 segitiga, 3 tekstur 2048² (warna dasar, roughness/metallic, normal), tanpa rig. | Dibuat dengan **Meshy 6 Lite** (paket gratis) dari gambar turnaround milik user (dibuat dengan Gemini). Lisensi **CC BY 4.0**. |
| assets/characters/heroine_mixamo.fbx | Salinan olahan untuk di-upload ke Mixamo: tinggi 1,6 m, pivot di antara kaki, 28.002 segitiga, tekstur 1K (warna dasar dan normal tertanam), satu sisi (tidak double-sided). | Turunan dari heroine.glb, lisensi tetap CC BY 4.0. |
| assets/characters/heroine_orm_1k.png | Tekstur roughness (G) dan metallic (B) 1K. Tidak ikut tertanam di FBX, jadi dipasang terpisah nanti di Godot. | Turunan dari heroine.glb, CC BY 4.0. |

**Atribusi (wajib, CC BY 4.0).** Tampilkan di kredit game dan di halaman rilis:

> Model karakter "Heroine" dibuat dengan Meshy (https://www.meshy.ai), dilisensikan di bawah CC BY 4.0 (https://creativecommons.org/licenses/by/4.0/). Telah diubah: skala, pivot, jumlah poligon, dan resolusi tekstur.

**Perubahan dari aslinya.** Disebut di sini karena CC BY mewajibkan perubahan diberi tanda. Semuanya dibuat oleh `assets/characters/tahap2_heroine.py` (Blender 5.3, headless):
- verteks di sambungan UV digabung (mesh jadi satu dan tertutup);
- decimate collapse ke sekitar 28 ribu segitiga, dengan wajah, poni, dan kedua tangan dilindungi lewat vertex group;
- skala 0,8429 (1,90 m → 1,60 m), pivot dipindah ke tengah di antara kaki pada lantai;
- tekstur diturunkan dari 2048² ke 1024²;
- backface culling dinyalakan.

Renda, kelim, jari, dan rambut tidak diubah. Cara menjalankan ulang:
`blender -b --factory-startup --python assets/characters/tahap2_heroine.py -- assets/characters/heroine.glb assets/characters/heroine_mixamo.fbx <folder_tekstur> <folder_render>`.

### Rig dan animasi heroine (Mixamo)

| Resource | Pemakaian | Sumber |
|---|---|---|
| assets/characters/idle.fbx | Rig + skin hasil auto-rig, dan animasi idle (251 frame). | Adobe Mixamo (auto-rigger + animasi). Mesh-nya tetap turunan Meshy, CC BY 4.0. |
| assets/characters/walk.fbx, run.fbx, jump.fbx | Animasi tanpa skin. Walk tidak in place (root motion dibuang di skrip). Jump memuat kenaikan hips (dibuang, fisika game yang mengangkat badan). | Adobe Mixamo. |
| assets/characters/heroine_game.glb | Aset yang dipakai game (`kurir.gd`). Satu mesh 28.002 segitiga, rig Mixamo 41 tulang, material warna dasar + `heroine_orm_1k.png` (G roughness, B metallic), culling satu sisi. Animasi: `idle`, `walk`, `run`, `lompat_awal` (frame 9–16), `lompat_udara` (16–34), `lompat_mendarat` (34–50). | Dibuat oleh `assets/characters/bangun_heroine_game.py` dari file di atas. |

**Lisensi Mixamo.** Menurut FAQ Adobe, karakter dan animasi Mixamo boleh dipakai bebas royalti untuk proyek pribadi, komersial, dan nirlaba, dan kredit ke Adobe tidak wajib. Yang dilarang adalah mendistribusikan file mentah karakter/animasi Mixamo sebagai aset tersendiri, serta memakainya untuk melatih model AI. Jika repo ini dibuat publik, file FBX mentah dari Mixamo (`idle.fbx`, `walk.fbx`, `run.fbx`, `jump.fbx`) sebaiknya tidak ikut dipublikasikan. Cek ulang ketentuan terbaru Adobe sebelum rilis. Atribusi Meshy (CC BY 4.0) tetap wajib.

**Perubahan di `bangun_heroine_game.py`:**
- retarget walk/run/jump: file "Without Skin" memakai rest pose T, sedangkan rig idle pose ikat A. Kunci rotasi lokalnya tidak bisa dipakai langsung, karena lengan jadi menyilang. Orientasi tiap tulang di ruang armature disalin per frame. Dicek: posisi sendi sama dengan sumber (selisih 0,0 cm).
- walk: drift maju hips dihapus (in place), ayunan tetap. Kecepatan alami 1,104 m/s.
- run: sudah in place. Kecepatan alami dari kaki tumpu 4,95 m/s.
- jump: hips tidak boleh naik di atas posisi berdiri, lalu dipecah jadi 3 klip.
- bobot rok: vertex gaun (dideteksi dari warna ungu di tekstur) antara pinggang dan kelim dialihkan ke Hips, dengan pengaruh paha 30–60% (lebih besar di depan) supaya rok tidak terbelah mengikuti tiap paha. Vertex lengan dan tangan tidak disentuh.
- material diganti: warna dasar + ORM 1K.

Jalankan ulang: `blender -b --factory-startup --python assets/characters/bangun_heroine_game.py -- assets/characters [folder_render]`. Skrip mencetak kecepatan alami walk dan run. Jika berubah, salin ke konstanta `WALK_ALAMI` dan `RUN_ALAMI` di `kurir.gd`.

## Aset prosedural tambahan (NPC, kendaraan, shader, dan SFX)

Generator OSM memakai `DetailGang.tscn` untuk batch fasad, kanopi, tiang,
bangku, pohon, dan kabel. Etalase memakai lagi `material/interior.gdshader`,
dengan jenis isi dan warna dari seed bangunan. Aspal dan beton memakai
material proyek yang sama dengan Braga. Parameter `cahaya_dasar` menambah
emisi lembut hanya pada aspal OSM di antara jangkauan lampu. Papan nama
memakai nama dari data jika tersedia, atau label toko prosedural. Semua
geometri, warna, dan prop tambahan dibuat di proyek.

Perbaikan visual 15 Desember 2026: `material/fasad_osm.gdshader` adalah shader
asli proyek untuk dinding OSM dengan jendela acak hangat/dingin, kaca gelap,
dan emisi rendah pada dinding. Tetap satu mesh/material per chunk, tanpa
tekstur unduhan atau lampu baru. Ini detail permukaan prosedural, bukan interior
3D. Streaming, jejak bangunan, dan collision OSM tetap memakai data yang sama.
Kredit data OSM ada pada tabel sumber di bawah; footer minimap sudah dihapus
oleh perubahan sebelumnya (`7e6f834`).

`basah.gdshader` menyediakan instance uniform `lembut_genangan` (0–1): nilai 1
memperlebar transisi genangan, menaikkan albedo basah dari ×0,09 ke ×0,24,
dan membatasi roughness air minimal 0,09. Jalan Braga dan simpang memakai 1;
gang pertama tetap default 0. Riak, hujan, dan pantulan tetap aktif.

Seluruh aset berikut dibuat langsung di dalam proyek (tanpa aset luar berhak cipta, bebas pakai/CC0):

| Resource | Pemakaian | Sumber |
|---|---|---|
| `assets/characters/npc_warga.glb` | Model NPC organik (1.784 segitiga) untuk pejalan kaki Braga, Gang Pertama, pengunjung kafe, dan pengendara motor lalu lintas. | Dibuat prosedural oleh `assets/characters/buat_npc.py` (Blender 5.3). |
| `assets/vehicles/kendaraan_cyber.glb` | 9 mesh kendaraan beveled cyberpunk (`MobilBodi`, `MobilPintuKiri`, `MobilInterior`, `MobilSetir`, `AngkotBodi`, `MotorBodi`, `MotorStang`, `RodaMobil`, `RodaMotor`, total 16.600 segitiga) untuk kendaraan yang bisa dikendarai maupun 5 kendaraan lalu lintas aktif. | Dibuat prosedural oleh `assets/vehicles/buat_kendaraan.py` + `desain_kendaraan_v2.py` (Blender 5.3). |
| `material/langit_malam.gdshader` | Shader langit malam Bandung 2077 dengan awan hujan bergerak & pendar kota (`!AT_CUBEMAP_PASS` agar ringan). | Shader asli proyek. |
| `material/sorot_kabut.gdshader` | Kerucut cahaya aditif Fresnel untuk lampu jalan dan lampu klasik. | Shader asli proyek. |
| `material/darah.gdshader` + `komponen/efek_gore.gd` | Shader genangan darah mengilap prosedural dan pengelola pool partikel semburan darah + decal genangan. | Shader dan modul asli proyek. |
| `basah.gdshader` | Diperkaya `CLEARCOAT` dan penggelapan basah agar pantulan neon di aspal lebih dalam. | Shader asli proyek. |
| `assets/peta/osm_braga_asiaafrika.json` | Data peta jalan, trotoar, jejak bangunan, dan taman area Braga–Asia Afrika–Alun-alun dalam skala meter (chunk 120×120 m). | **© OpenStreetMap contributors** (ODbL, diambil dari OpenStreetMap API v0.6 oleh `tools/ambil_osm_bandung.py`). |
| `assets/props/pecahan_props.glb` | 3 prop destructible (`Peti`, `Pot`, `Kaca`) utuh + 6 pecahan pre-fractured per prop (total 21 mesh, 1.076 segitiga). | Dibuat prosedural oleh `assets/props/buat_pecahan.py` (Blender 5.3). |

P1a memakai geometri prosedural asli untuk genteng, pilaster, lis, dan kaca patri. Foto lokal hanya menjadi rujukan visual dan tidak didistribusikan sebagai aset.

P1b menambah adegan bar terakota dan dua siluet dalam shader interior asli, tanpa foto atau logo. Varian fasad dan nama usaha fiktif ditetapkan dari koordinat, termasuk di batas chunk.

P2 memakai paving basah prosedural, jam, huruf BRAGA dan sepeda buatan proyek. Gerobak, Motor, LampuKlasik, model warga, dan obrolan CC0 menggunakan aset yang sudah tercatat.

P3. Data peta lokal © OpenStreetMap contributors, [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). Kredit yang dapat diklik ada di panel minimap, menuju [OpenStreetMap Copyright](https://www.openstreetmap.org/copyright). Lokasi kredit mengikuti [panduan OpenStreetMap Foundation untuk game](https://osmfoundation.org/wiki/Licence/Attribution_Guidelines#Computer_games_and_simulations).

Blok contoh cyberpunk memakai geometri dan shader prosedural asli proyek
untuk papan neon, jembatan servis, kabel, pipa, layar iklan, hologram, dan
kabut. Nama papan dan iklan fiktif. Partikel uap, drone, dan tekstur aspal
memakai kembali modul dan aset Jalan Braga yang sudah ada.

Fasad Art Deco blok contoh menggunakan geometri asli proyek dari Kit dan
`DetailGang` untuk lis, sudut membulat, ceruk jendela, balkon, dan genteng.
Pintu kaca memakai material kaca etalase yang sudah digunakan di Jalan Braga.
Ruas utara dan selatan memakai ulang modul relief, neon, kabel, hologram,
dan varian aspal yang sama, dengan teks papan fiktif.

### Koreksi hujan, mesin, dan klakson

Setelah review audio: hujan diturunkan 8 dB (gang −25,5; luar −23 dB), mesin
kendaraan pemain dinaikkan 6 dB (idle −12, melaju sampai −6 dB), mesin lalu
lintas/OSM dinaikkan 5 dB. Laju tetap mengubah pitch dan level mesin.

`klakson.ogg` kini bagian nada stabil dari rekaman CC0 yang sama: mulai
0,06 dtk, panjang sumber 0,24 dtk, crossfade 25 ms; hasil 0,215 dtk berulang
mulus tanpa jeda bunyi pendek. Pemutar `SuaraKlakson` terpisah dari rem/pintu/
benturan. F (keyboard) atau B (gamepad) ditahan untuk klakson panjang;
lepas tombol meredam lalu menghentikan dalam sekitar 65 ms. Turun kendaraan
menghentikan klakson; tidak ada pemicu ulang tiap 0,4 detik. Manifest dan skrip
pengolahan diperbarui. Contoh montase audio sebelumnya menggambarkan mix lama.

### Mesin berbeda per kendaraan — tahap berikutnya

Motor, mobil, dan angkot memakai sumber penggerak elektronik CC0 yang berbeda,
bukan sekadar mengubah pitch satu berkas. Enam OGG mono 44,1 kHz baru:

| Aset | Sumber CC0 | Durasi |
|---|---|---|
| `assets/audio/braga/mesin_mobil_diam.ogg` | [alphatone](https://freesound.org/people/alphatone/sounds/561789/) | 3.4 dtk |
| `assets/audio/braga/mesin_mobil_beban.ogg` | [alphatone](https://freesound.org/people/alphatone/sounds/561789/) | 3.4 dtk |
| `assets/audio/braga/mesin_motor_diam.ogg` | [IENBA](https://freesound.org/people/IENBA/sounds/697379/) | 3.0 dtk |
| `assets/audio/braga/mesin_motor_beban.ogg` | [IENBA](https://freesound.org/people/IENBA/sounds/697379/) | 3.0 dtk |
| `assets/audio/braga/mesin_angkot_diam.ogg` | [YCbCr](https://opengameart.org/content/generator-loop) | 4.8 dtk |
| `assets/audio/braga/mesin_angkot_beban.ogg` | [YCbCr](https://opengameart.org/content/generator-loop) | 4.8 dtk |

Mobil memakai bagian nada stabil Electronic Engine Idle 1 oleh alphatone
(dari MP3 kualitas tinggi yang disediakan Freesound). Motor kini memakai Electric Scooter oleh IENBA, dipilih pengguna setelah preview;
bagian rekaman asli pada detik 3,0–6,2, bukan versi sci-fi di paruh kedua. Angkot memakai
Generator (loop) oleh YCbCr dengan frekuensi lebih rendah. Ini desain suara
kendaraan listrik fiktif, bukan rekaman model kendaraan nyata. Loop disambung
dengan crossfade 0,2 detik; lapisan idle lebih teredam dan lapisan beban lebih
terbuka. Target RMS −19 dBFS, dengan pembatas peak −3 dBFS.

`komponen/suara_mesin.gd` mencampur dua lapisan dari input gas dan laju.
Lepas gas meredam lapisan beban, sementara nada tetap mengikuti laju gulir
sebelum turun kembali ke idle. Pitch dan campuran berubah bertahap. Bobot
amplitudo kedua lapisan berjumlah satu agar level tidak berganda. Kedua
pemutar berhenti setelah kendaraan parkir atau keluar jangkauan.

Modul yang sama dipakai kendaraan pemain, kendaraan bajakan, lalu lintas
Braga dan sumber kendaraan terdekat di OSM. Suara lalu lintas asal dipadamkan
saat kendaraannya dibajak. Mix hujan (−25,5/−23 dB), klakson tahan, dan batas
level mesin yang sudah disetujui tetap dipakai. `kendaraan.ogg` disimpan
sebagai aset lama dan tidak lagi dirujuk scene/kode runtime. Manifest memuat
25 aset (24 aktif + satu mesin lama).

### Suara motor pilihan pengguna: Electric Scooter — IENBA

Dua loop motor aktif diganti dengan bagian rekaman putaran roda skuter listrik
asli dari [Electric Scooter](https://freesound.org/people/IENBA/sounds/697379/),
**IENBA, CC0 1.0**, dipublikasikan 25 Juli 2023. Diunduh dari versi MP3 kualitas
tinggi yang disediakan Freesound. Potongan 3,0–6,2 detik, crossfade 0,2 detik,
mono 44,1 kHz; hasil masing-masing 3,0 detik. Idle lowpass 1.300 Hz, beban
lowpass 6.500 Hz, highpass 100 Hz. Target RMS −19 dBFS dan peak maksimum −3 dBFS.
Sumber/hash baru ada di SUMBER.json; bangun ulang lewat olah_audio_cc0.py.
Suara Charge lama sudah tidak dipakai. Volume hujan/mesin dan klakson tahan
mengikuti mix yang sebelumnya disetujui. Sampel demo tahap sebelumnya masih
menggunakan suara motor lama.

### Interior mobil — lanjutan AFK 15 Desember 2026

`assets/vehicles/desain_kendaraan_v2.py` membuat geometri asli proyek untuk
dua jok, sandaran kepala, lantai kabin, konsol, pedal, dashboard, ventilasi,
panel pintu, serta setir terpisah. Tidak memakai aset kendaraan pihak ketiga.
Bangun ulang bersama `buat_kendaraan.py`: GLB sekarang 9 mesh / 16.600
segitiga, 13 slot material; tujuh nama mesh dan pivot lama dipertahankan.
Mesh baru `MobilInterior` dan `MobilSetir` menggunakan material matte Jok /
Gelap, logam MesinLogam dan layar Layar yang sudah ada. Tidak menambah tekstur.

Slot Kaca khusus mobil pemain memakai alpha 0,38, metallic 0,12, roughness
0,12, dengan alpha depth pre-pass agar kabin terlihat dari luar. Nama slot
Kaca tetap dipakai sistem pecah kaca. Interior/setir menghilang di atas 24 m
(margin 3 m); detail panel pintu mengikuti pintunya. Foto game sebenarnya
ada di `preview/interior-mobil/{tertutup,pintu_terbuka,dashboard}.png`.
Audio motor IENBA dan mix hujan/klakson yang disetujui tetap dipakai.

### Audio Senjata & Dash Tahap 1 (`assets/audio/senjata/`, CC0-1.0 / Bebas Komersial)

Semua berkas di bawah berlisensi **CC0-1.0 (Public Domain)**, bebas dipakai untuk
keperluan komersial tanpa atribusi wajib, diolah menjadi mono 44,1 kHz OGG Vorbis
ter-normalisasi (-3 dB peak). Hash SHA-256 dan parameter filter tercatat di
`assets/audio/SUMBER.json`.

- `pistol_tembak.ogg` — *22 Magnum.wav* dari [Gunshots](https://opengameart.org/content/gunshots) oleh **kurt** (CC0-1.0).
- `pistol_kosong.ogg` — *gun_reload_lock_or_click_sound.mp3* dari [Gun Reload Lock or Click Sound](https://opengameart.org/content/gun-reload-lock-or-click-sound) oleh **pauliuw** (CC0-1.0).
- `pistol_mag_keluar.ogg`, `pistol_mag_masuk.ogg`, `impak_peluru.ogg` — *clipload1.wav*, *clipload2.wav*, *singlebullet1.wav* dari [Gun Reload Sound Effects](https://opengameart.org/content/gun-reload-sound-effects) oleh **BMacZero** (CC0-1.0).
- `pistol_kokang.ogg` — *gunreload1.wav* dari [Gun Reload Sounds](https://opengameart.org/content/gun-reload-sounds) oleh **SpringySpringo** (CC0-1.0).
- `dash.ogg` — *whoosh2_0.wav* dari [Air Whoosh](https://opengameart.org/content/air-whoosh) oleh **pyranostudios** (CC0-1.0).

### Perangkat Data Neon — 16 Desember 2026

Placeholder orisinal proyek, dibuat offline di `komponen/sistem_gig.gd`
(`_bangun_perangkat_data`): BoxMesh 0,32 × 1,2 × 0,42 m dengan
StandardMaterial3D warna `166c73`, tanpa tekstur, emisi, atau lampu baru.
Label3D memakai font bawaan dan billboard. Node `PerangkatDataNeon` hanya
tampak selama objektif pengambilan. Isi visual node ini dapat diganti model
milik pengguna/CC0; pertahankan konstanta `POS_DATA` sebagai titik interaksi.
Audio penyerahan memakai kembali `loot_epik.ogg` yang telah tercatat.

### Jalur senyap Data di Balik Neon — 16 Desember 2026

`komponen/jalur_senyap_neon.gd` membuat cover utilitas orisinal offline:
10 panel BoxMesh tebal 0,18 m, tinggi 1,25 m, panjang 2,95 m per panel,
di x21,95 sepanjang z−13,5..16,5. Setiap panel mempunyai satu collision box,
tutup tipis dan label Indonesia pada sebagian panel. Material bersama:
badan `354a51` (metallic 0,45, roughness 0,75), tutup unshaded `6f9792`
tanpa emisi/lampu; mesh tidak membentuk bayangan. Hanya aktif selama misi
data; fasad, toko dan aset dunia lama tetap. Parameter dimensi/lokasi tersedia
sebagai `@export`; ukuran collision mengikuti badan visual.

Indikator AI memakai Label3D bawaan, tanpa tekstur atau aset luar.
Pose crouch memakai `SkeletonModifier3D` + IK kaki pada rig heroine yang ada;
file GLB asli maupun hasil generator tidak diubah. Ini pose prosedural, belum
klip animasi crouch khusus. Jika mengganti klip, pertahankan tinggi collision
1,10 m, tinggi kamera dan titik persepsi supaya cover tetap berfungsi.

### Animasi crouch Mixamo dan corrective rok — 16 Desember 2026

- Sumber dari unduhan pengguna di Mixamo: `Crouch Walking.fbx` dan
  `Crouch Idle.fbx`. Salinan untuk generator: `sumber_crouch/crouch_walk.fbx`
  dan `sumber_crouch/crouch_idle.fbx`; hash sumber lengkap ada di
  `preview/audit-crouch-mixamo/audit.json`. Keduanya memakai ketentuan Mixamo yang
  sama dengan idle/walk/run/jump sebelumnya; bukan aset CC0. FBX mentah lokal
  tidak ikut Git/impor Godot. Tidak perlu koneksi internet saat memainkan GLB.
- Track hasil `crouch_idle` / `crouch_walk` dibuat oleh
  `bangun_heroine_game.py`: retarget rest pose, in-place horizontal, vertikal
  dipertahankan. Sumber asli tidak diubah; ulangi generator untuk membangun GLB.
- Perbaikan lengan tanpa senjata: unduhan pengguna `Crouched Walking.fbx`
  disalin sebagai `sumber_crouch/crouch_arms.fbx`, mengikuti ketentuan Mixamo
  dan perlindungan FBX mentah yang sama. Generator mengambil rotasi bahu,
  lengan, siku dan tangan klip ini, menyelaraskan fase ke `crouch_walk`, lalu
  membake ke track yang sudah ada. Badan/kaki tetap dari `Crouch Walking`;
  klip bantuan tidak diekspor. Pose siap senjata/bidik memakai IK yang ada.
  SHA256 sumber: `3b20ebefd75157f6eb806bde8ca6963c3f89142cc4def13355ec94861e8444a9`.
- Material `heroine_rok` memakai tekstur/ORM heroine yang sama dan dua sisi
  (`cull_disabled` di hasil impor), supaya lipatan kain tidak menghilang saat
  sisi dalam terlihat. Kulit/tubuh tetap memakai material asli. Tidak ada lampu
  atau tekstur baru. Slot kain menambah satu surface draw pada karakter.
- `koreksi_rok.py` membuat morph `RokLututL` / `RokLututR` pada hasil generator,
  berdasarkan penetrasi kain terhadap pendekatan kapsul paha di enam pose.
  Koreksi dipudarkan di batas dan dihaluskan; offset tiap morph dibatasi 0,10 m.
  `sistem_tembak.gd` mengatur bobot berdasarkan tekukan paha setelah animasi,
  hanya saat crouch/transisinya, kembali nol saat berdiri/berkendara. Ini
  corrective mesh ringan, tanpa simulasi kain atau perubahan heroine.glb asli.

### Sumber Rujukan Audio Senjata Tambahan (CC0)

- **Free Firearms SFX Library (GitHub mirror):**
  `https://github.com/buddingmonkey/FreeFirearmsSFXLibrary` — rujukan resmi
  untuk kebutuhan SFX senjata api tambahan (pistol, SMG, shotgun, reload,
  selongsong, mekanik) berlisensi CC0 pada tahap-tahap berikutnya.
- **Kenney Audio Assets (CC0):**
  `https://kenney.nl/assets/category:Audio` — rujukan resmi untuk SFX UI,
  *hitmarker*, *loot chime*, sci-fi, impact, dan audio RPG berlisensi CC0.
- **Lots of Sounds (Soundboard):**
  `https://www.lotsofsounds.com/soundboard` — rujukan tambahan SFX cepat
  (cek ketentuan lisensi per berkas sebelum dipakai untuk rilis komersial).
- **3D Valley Sound Effects:**
  `https://3dvalley.com/sound-effects` — rujukan tambahan koleksi efek suara
  (cek ketentuan lisensi per berkas sebelum dipakai untuk rilis komersial).
