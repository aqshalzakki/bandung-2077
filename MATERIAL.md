# Material Gang Braga

Empat set tekstur 1K disimpan di `res://textures/`. Setiap set menggunakan tiga JPG asli, yaitu Diffuse untuk warna, nor_gl untuk normal OpenGL, dan Rough untuk kekasaran. Mipmap diaktifkan untuk menjaga detail halus tetap stabil saat kamera bergerak. Game bisa berjalan tanpa mengambil aset dari internet.

| Resource | Pemakaian | Sumber CC0 |
|---|---|---|
| material/Aspal.tres | Jalur tengah gang. Masker genangan dibuat oleh shader. | [Asphalt 02](https://polyhaven.com/a/asphalt_02) |
| material/Bata.tres | Fasad dengan bata dan nat yang sudah lapuk. | [Brick Wall 001](https://polyhaven.com/a/brick_wall_001) |
| material/Beton.tres | Fasad berselang, kaki tembok, dan tepi jalan. | [Concrete Wall 001](https://polyhaven.com/a/concrete_wall_001) |
| material/Logam.tres | Pipa, penutup toko dan daun gerbang dengan bekas karat. | [Rusty Metal 06](https://polyhaven.com/a/rusty_metal_06) |
| material/fasad_osm.gdshader (plester) | Variasi dinding ketiga gedung kota (gaya 0 & 4): `textures/red_plaster_weathered_{Diffuse,Rough,nor_gl}.jpg` 1K, warna dinetralkan. | [Red Plaster Weathered](https://polyhaven.com/a/red_plaster_weathered) |
| komponen/detail_gang.gd `seng` | Kanopi seng toko, tambalan seng kaki dinding, gubuk seng di atap (StandardMaterial3D world triplanar). `textures/rusty_corrugated_iron_*` 1K. | [Rusty Corrugated Iron](https://polyhaven.com/a/rusty_corrugated_iron) |
| komponen/detail_gang.gd `jeruji` | Platform & anak tangga tangga darurat besi. `textures/metal_grate_rusty_*` 1K. | [Metal Grate Rusty](https://polyhaven.com/a/metal_grate_rusty) |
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

`komponen/detail_gang.gd` (scene `DetailGang.tscn`) menaruh benda kecil di gang lewat kode: meteran listrik, AC, poster, stiker, tempat sampah, peti, pot, kabel menjuntai, dan satu motor. Tidak ada tekstur atau aset luar. Batang `tabung` tipis (r ≤ 5 cm, lewat `link()`) otomatis memakai mesh `batang` 6 sisi tanpa tutup, dan `daun` memakai `bola_kasar` (6×3), untuk menghemat segitiga di kota.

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

- **Bodi Kendaraan (`material/bodi_kendaraan.gdshader`, `komponen/lalu_lintas_braga.gd`, `komponen/kendaraan_kendarai.gd`)**: shader *local-space dominant-axis* memakai `peta_detail` (`material/GenanganNoise.tres`) untuk variasi cat metalik, *micro-normal* halus, garis panel pintu & trim bawah, cipratan *road grime* basah di bagian bawah bodi, *clearcoat* hujan, serta strip livery krem angkot Bandung (`livery_angkot = 1.0`) tanpa menambah draw call. Sejak 17 Des juga dipakai angkot & motor lalu lintas kota OSM (`peta/kehidupan_osm.gd` `pasang_bodi`), ditambah lampu depan yang menerangi aspal (volume `genangan_cahaya.gdshader` + kerucut `sorot_kabut.gdshader`, material bersama) dan plat nomor kode D fiktif (`Label3D`, ≤ 22 m).

### Upgrade Geometri & Material NPC Warga (16 Desember 2026)

- **Geometri NPC (`assets/characters/buat_npc.py` → `assets/characters/npc_warga.glb`)**: diperhalus di Blender 5.3 (`loft_profile` 20 segmen, bevel pada detail kotak/sol/gagang/ransel, ransel urban + tali bahu, rambut berlapis, serta kubah payung 16 sisi; `3540 tris`, 5 bagian MultiMesh).
- **Material NPC (`material/npc_warga.gdshader`, `peta/pejalan_braga.gd`)**: shader *local-space dominant-axis* memakai `peta_detail` (`material/GenanganNoise.tres`) untuk tekstur tenunan kain, efek lembap hujan di bahu/atas, *micro-normal*, dan *rim light* (`RIM = 0.50`). Payung memakai `adalah_payung = 1.0` dengan *clearcoat* *waterproof* (`0.88`) dan 16 rusuk radial. Uniform `bagian` (0 badan, 1 kepala, 2 lengan, 3 kaki; material diduplikasi per MultiMesh lewat `cat_bagian()` di `pejalan_braga.gd` & `kehidupan_osm.gd`) menggambar detail prosedural per orang (`INSTANCE_ID`, lengan/kaki dibagi 2): rambut dengan garis rambut lembut atau jilbab berwarna (20%), bayangan rongga mata, kerah & keliman, ritsleting atau pita hoodie, telapak tangan 5 warna kulit, sepatu gelap/cokelat dengan sol sneakers putih.

Variasi memakai RandomNumberGenerator dengan seed tetap per toko, jadi hasil di editor sama dengan di game. Untuk mengganti judul poster, ubah daftar `JUDUL` di `komponen/detail_gang.gd`. Motor (plat fiktif "D 2077 BRG") adalah scene `komponen/Motor.tscn` di depan toko 3.

### Tekstur gedung kota (17 Desember 2026)

Tekstur gang (Poly Haven CC0, sudah tercatat di atas) kini dipakai juga di luar gang:
`material/fasad_osm.gdshader` (gedung OSM) mengalikan warna gaya dengan albedo bata
(`brick_wall_001`, gaya genap) atau beton (`concrete_wall_001`, gaya ganjil) serta roughness-nya;
dinding dipetakan (sepanjang dinding, y), atap (x, z). Tekstur diset dari `peta/peta_osm.gd`.
`peta/chunk.gd` `blok()` memakai duplikat `Bata.tres` dengan tint `hue` (massa di belakang
gedung art deco). Gang pertama tidak diubah. Tanpa normal map di fasad OSM (hemat sampel).

Detail gang lain di gedung OSM (`peta/detail_osm.gd`: `dinding_atas()` dan `benda_depan()`,
batch MultiMesh `DetailGang` yang sama): AC lama bertinggi 6 m dan 9 m (memakai `air_con()` gang),
pipa buangan, stiker poster di dinding atas, dan tong/peti/pot di depan sebagian toko
(seperti `bin/crates/pots` gang, tanpa collision). Seed tetap per fasad. Belum: rolling door
bercahaya, meter listrik, poster bertulisan, motor parkir, kabel melintang.

### Variasi gedung kota (17 Desember 2026)

`peta_osm.gd` mengacak hue/saturasi/nilai warna dinding per gedung. `fasad_osm.gdshader` menambah
dasar kotor, alur air dari ambang jendela, dan bercak lumut (dari posisi dunia, tanpa tekstur baru).
`peta/detail_osm.gd` (semua MultiMesh `DetailGang`, seed tetap): `balkon()` sejajar sel jendela shader
(pelat, pagar, pot, sebagian dengan jemuran), `papan_vertikal()` (neon + Label3D, jarak 28 m),
`bendera()`, `sisi_polos()` (mural poster + tanaman rambat pada sisi tanpa toko), `perabot_atap()`
(tangki air, antena, parabola, AC atap; atap genteng gaya 0 dan 2 dilewati). Toko: tenda belang
(`seed % 5 == 1`), papan lebih tinggi (`% 4 == 2`), rolling door tutup (`% 7 == 3`, tanpa lampu).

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


## Arsip Detail Prosedural Lama

Detail aset prosedural historis & karakter lama (karakter/ yang sudah dihapus) diarsipkan utuh di [docs/arsip/MATERIAL_ARSIP_2026-12.md](docs/arsip/MATERIAL_ARSIP_2026-12.md).

### Palet gedung kota diganti (17 Desember 2026)

Palet pucat (krem/abu terang) diganti 12 warna pekat di `peta/fasad_osm.gd` (`WARNA`, `WARNA_B`: dua warna
per gaya; terakota/mustard, teal/biru, marun/salmon, zaitun/slate, ungu/mawar, khaki/sage). Hiasan lis dan
atap ikut warna gedung. Neon toko 6 warna, kanopi 8, pintu 6, rangka etalase 5, pipa 4; jendela menyala
kadang magenta atau hijau. Kontras tekstur beton diturunkan (x1,4).

### Isi jalan kota dan jalur warga (17 Desember 2026)

`peta/kehidupan_osm.gd`: warga OSM hanya berjalan pada bentang trotoar yang bebas aspal jalan lain
(`bentang_trotoar()` memindai garis jalan tiap 1 m, minimal 6 m); sebelumnya jalur menyeberangi persimpangan
dan zona inti. Jumlah warga 18 -> 32, payung 10 -> 14, angkot 3 -> 4, motor 3 -> 7.
`peta/detail_osm.gd` `parkir()`: mobil dan motor parkir statis di tepi aspal (MultiMesh DetailGang, collision
`BodiParkir`), ditaruh hanya bila lajur tengah dan lalu lintas OSM tetap lega, serta tidak di atas footway
sejajar atau jalan melintang. Belum: lapak/pedagang kaki lima, kerumunan di halte, rambu dan marka tambahan.

### Warga OSM berjalan terus dan bisa ditabrak (17 Desember 2026)

`peta/kehidupan_osm.gd`: warga tidak lagi mondar-mandir di satu ruas. Tiap warga mengikuti jalur trotoar
sepanjang hingga 170 m yang menyambung lewat persimpangan (belokan paling lurus dipilih), disampel tiap 1 m,
tanpa jeda berhenti. Jalur dipotong di zona inti atau di aspal jalan lain yang lebih dari 12 m (jalan kecil
boleh diseberangi). Warga baru muncul di luar jangkauan pandang (52-78 m atau di luar frustum) dan hanya
dilepas bila > 80 m dari pemain atau di ujung jalur dan > 58 m. Isi awal boleh dekat pemain.
Tabrakan kendaraan kendarai disamakan dengan Jalan Braga (ambang 1,35 / 5,5 / 9,5 m/s, jatuh, payung terlempar,
darah, bangkit lalu kembali ke jalur). Jalur dibangun maksimal 4 per frame.

### Zebra cross, tabrakan dan bajak kendaraan (17 Desember 2026)

- **Zebra cross** (`peta/peta_osm.gd` `zebra_cross()`): di mulut tiap persimpangan (>= 3 ruas jalan kendaraan bertemu)
  dan di tengah ruas >= 70 m, digambar di mesh `MarkaOSM` (garis putih 0,48 m tiap 0,95 m, dalam 3 m).
- **Kendaraan lalu lintas OSM bisa ditabrak** (`peta/kehidupan_osm.gd`): tumpang tindih OBB dengan kendaraan kendarai
  memicu `tabrak_osm()`. Kendaraan diberi proksi fisika `komponen/bangkai_kendaraan.gd` (RigidBody3D tanpa mesh,
  massa 210 / 920 kg, kotak tumbuk, titik tumbuk dari impuls dua arah menurut massa dan restitusi 0,25), visual
  menyalin transformnya. Pengendara motor terlempar (jatuh, bangkit, darah menurut laju) dan kembali di jok saat
  kendaraan dipakai ulang. Sopir angkot kini terlihat.
- **Bajak** (`bajak_osm()`, tombol E / Y): dekat kendaraan lalu lintas OSM, pengendara terlempar, kendaraan jadi
  `KendaraanKendarai` milik pemain (`adalah_bajak`), kendaraan lalu lintas ditarik 8 detik sebelum dipakai ulang.
- **Lalu lintas Jalan Braga** (`komponen/lalu_lintas_braga.gd`): lemparan skrip diganti proksi fisika yang sama.
- **Kendaraan kendarai** (`komponen/kendaraan_kendarai.gd`): kendaraan yang diam kini ikut rusak bila ditabrak
  kendaraan lain; kerusakan dihitung menurut perbandingan massa (motor ditabrak mobil lebih parah); percikan di titik
  kontak sebenarnya; motor yang dikendarai melempar pengemudi pada benturan > 7 m/s (`lempar_pengemudi()`, pemain
  terluka).
- **Lalu lintas menerus** (`peta/kehidupan_osm.gd`): putaran tertutup `LaluLintasBraga` dimatikan (`aktif = false`,
  skrip tetap ada untuk uji). Lalu lintas OSM kini meliputi Jalan Braga lewat ruas sintetis `BRAGA_UTARA`→`BRAGA_SELATAN`
  (+ penghubung `BRAGA_SAMBUNG`, menggantikan kait OSM di `KAIT_OSM`) dan ruas pendek < 18 m, jadi rantai jalan tidak
  putus. Lanjutan ruas disimpan (`cari_lanjutan()`, celah antar-ruas dijembatani), ujung buntu dalam pandangan diputar
  balik setengah lingkaran, langkah posisi dibatasi `(laju + 4) * dt` agar tikungan tidak melompat, kendaraan baru
  muncul di luar pandangan (42–95 m). Angkot 6, motor 10. Suara mesin Braga kini dari kendaraan OSM terdekat.

### Polish gedung & kota OSM (17 Des)

- **Siluet gedung** (`peta/peta_osm.gd`): `tambah_lantai_mundur()` memberi ~60 % gedung ≥ 8,5 m satu lantai mundur
  (offset 1,2–1,9 m, tinggi 2,9–4,0 m, warna 12 % lebih gelap, lis atap), perabot atap pindah ke atasnya. Cornice
  tebal (0,2 × 0,32 m) di y 3,55 m tiap fasad ≥ 1,6 m.
- **Ceruk jendela palsu** (`material/fasad_osm.gdshader`): bingkai reveal gelap di sekitar kaca (lebih gelap di atas),
  ambang terang di bawah jendela, isi jendela menyala bergradasi plafon→bawah dan sebagian bertirai.
- **Contact shadow** (`material/bayang_kaki.gdshader`, `detail_osm.gd` `kaki_dinding()`): strip tanah 1,6 m di depan tiap
  fasad (alpha hitam, `render_priority = 10` agar tidak tertimpa volume cahaya aditif) + gradasi gelap 0–0,9 m di kaki
  dinding pada shader fasad.
- **Blob shadow** (`material/bayang_bulat.gdshader`): MultiMesh `Bayang` di bawah tiap warga OSM, anak `Bayang` di tiap
  angkot/motor lalu lintas.
- **Warga OSM** kini memakai `npc_warga.gdshader` (standar pejalan gang: tenun kain, lembap hujan, rim light), payung
  dengan material payung; sebelumnya StandardMaterial3D polos.
- Catatan teknis: `visibility_range_end` pada MultiMesh selebar chunk dihitung dari pusat AABB chunk, jadi tidak dipakai
  pada volume cahaya/strip (sempat menyembunyikan separuh jalan).


### Gaya visual kota: grading, PBR, clutter (17 Des)

Arah: suasana malam cyberpunk yang kusam-lembap dengan neon menonjol (kualitas umum genre; tanpa menyalin
merek/desain game lain). Tiga set tekstur Poly Haven CC0 1K baru diunduh 17 Des 2026 (9 file JPG, ±6,1 MB,
dl.polyhaven.org), tercatat di tabel atas.

- **Palet gedung kusam** (`peta/fasad_osm.gd` `WARNA/WARNA_B`, jitter saturasi `peta_osm.gd`): cat lama, karat, beton
  kotor; tetap tidak putih dan tetap beda tiap gaya.
- **Fasad PBR** (`material/fasad_osm.gdshader`): normal map planar (dinding T = sepanjang, B = atas) dari set bata/beton/
  plester, noda lembap skala besar (`peta_noda` = GenanganNoise) yang menggelapkan & sedikit mengilapkan dinding. Satu
  set tekstur per piksel lewat percabangan per gaya (koheren per gedung) supaya biaya tetap rendah.
- **Clutter baru** (`peta/detail_osm.gd`): `tangga_darurat()` (platform jeruji tiap 3 m, pagar, siku, tangga zig-zag) di
  22 % fasad utama ≥ 9 m dan 40 % dinding samping ≥ 8 m; `iklan_raksasa()` di 40 % dinding samping ≥ 9 m
  (`material/iklan.gdshader`: 3 tata letak prosedural tanpa merek, garis pindai LED, kedip halus, pendar ke jalan);
  kanopi seng (toko `seed % 5 == 3`), tambalan seng kaki dinding, gubuk seng di atap.
