# Pencahayaan Gang Braga

Gang pertama dan semua chunk OSM memakai environment bersama `material/MalamBraga.tres`.
Preset ini memakai ambient biru 0,10, eksposur 0,98, glow 0,62, SSR 128 langkah
(48 pada Rendah/Sedang), SSIL aktif khusus preset Tinggi, serta kabut
volumetrik dengan densitas 0,011, anisotropi 0,58, dan jangkauan 36 m.

`peta/preset_osm.gd` memakai lampu jalan hangat dari palet LampuJalan, neon
cyan/magenta, dan aspal basah yang sama dengan gang. Target jarak tiang di
ruas panjang adalah 18 m. Pada simpang dan gang sempit, generator mencari
tepi yang bebas aspal dan bangunan. Maksimal 5 lampu jalan dan 4 lampu etalase
aktif di sekitar kamera. Cahaya isi lembut menjaga siluet pengendara
terbaca di antara tiang. Bohlam, jendela, dan neon jauh memakai emisi.
Seluruh lampu OSM tanpa bayangan.

Perbaikan 15 Desember 2026: tidak ada lampu baru. Gedung OSM kini memakai
`material/fasad_osm.gdshader` agar dinding dan jendela terbaca tanpa penerangan
tambahan. Aspal Braga/simpang memakai `lembut_genangan = 1.0`; gang pertama
tetap default. Detail parameter ada di `MATERIAL.md`.

`TiangRusak` pada LampuKlasik/LampuJalan mendeteksi seluruh tapak mobil/motor,
termasuk bumper, dengan toleransi tiang 0,25 m. Benturan mulai 2,4 m/s
merobohkan tiang, mematikan OmniLight dan kerucut sorot, serta melepas pecahan
kaca ke pool 10 detik. Pemulihan lama 18 detik tetap berlaku saat kamera jauh.

Buka Braga.tscn dengan Godot 4.8 Forward+. Ubah nilai di tab Local, simpan scene, lalu tekan F5. Perubahan di tab Remote hanya bertahan selama game berjalan.

## WorldEnvironment

Klik resource **Malam Braga** pada properti Environment. Angka berikut adalah setelan awal.

| Bagian Inspector | Nilai | Efek |
|---|---|---|
| Background | Color, #101D40 | Biru gelap di sela gedung. Warna latar tidak menentukan terang tembok karena sumber ambient diatur terpisah. |
| Ambient Light | Color #A2BAFF, Energy 0.10 | Memberi cahaya dingin pada area tanpa sorot langsung. Naikkan sedikit jika detail di bayangan hilang. |
| Tonemap | AgX, Exposure 0.98, White 5 | AgX menjaga warna neon (cyan/magenta/emas) tetap kaya tanpa pecah putih pucat. Adjustment kontras 1.10 & saturasi 1.12. |
| Glow | Intensity 0.62, Strength 0.96, Bloom 0.08, Screen, HDR Threshold 1.02 | Bloom bertingkat (level 1–5) memberi pendaran lembut pada neon, hologram, dan lampu jalan. |
| SSAO | Radius 0.65, Intensity 1.25 | Menggelapkan celah dan pertemuan permukaan. Radius mengatur jangkauan dan Intensity mengatur kuatnya efek. |
| SSIL | Radius 2.8, Intensity 0.65 (aktif pada preset Tinggi) | Indirect lighting antar permukaan; diaktifkan khusus preset Tinggi di `kualitas.gd` (`ENV_SSIL_QUALITY_MEDIUM`) agar preset Sedang tetap ≥60 FPS. |
| SSR | Aktif | Menampilkan pantulan dari bagian scene yang terlihat kamera pada permukaan mengilap. Pantulan bisa hilang di tepi layar. |
| Volumetric Fog | Density 0.011, Length 36 m | Density menambah kepekatan. Length mengatur jarak perhitungan kabut dari kamera. Fog biasa dimatikan. |
| Volumetric Fog | Albedo #BCD4FF, Ambient Inject 0.30 | Albedo mewarnai cahaya yang tersebar. Ambient Inject menentukan kontribusi cahaya ambient ke kabut. |
| Volumetric Fog | Anisotropy 0.58, Sky Affect 0.22 | Anisotropy positif menonjolkan hamburan saat melihat ke arah sumber. Sky Affect mengatur seberapa banyak kabut menutupi latar. |

## Lampu dan permukaan

Pilih satu atau beberapa anak node **Lampu** di `Braga.tscn`. Kopi dan Buku berwarna cyan, Cuci dan Mie magenta. Node **BulanMalam** (`DirectionalLight3D` orthogonal 1-split, jarak bayangan 28 m, warna `#8FB5FF`, energi 0,28) memberi cahaya bulan dingin dan bayangan napak untuk karakter, kendaraan, serta tiang; ukuran directional shadow atlas diatur per preset di `kualitas.gd` (1024 pada Rendah/Sedang, 4096 pada Tinggi). Ketiga lampu `IsiAwal`, `IsiTengah`, dan `IsiUjung` tetap menjaga detail gang tanpa bayangan (`shadow_enabled = false`) agar tidak menumpuk di atas `BulanMalam` dan `SSAO`.

Lampu yang menjadi bagian sebuah benda kini ada di scene komponennya (folder `komponen/`), jadi ikut terpasang di mana pun benda itu dipakai. Buka scene komponennya untuk mengubah lampu tersebut; perubahan berlaku untuk semua salinan.

| Scene | Node | Fungsi |
|---|---|---|
| `Gerobak.tscn` | LampuEtalase, LampuDepan | Menerangi makanan, serta papan dan jalan di depan gerobak (dulu `Lampu/GerobakEtalase` dan `Lampu/GerobakDepan`). |
| `RollingDoor.tscn` | Lampu (SpotLight) | Menyorot rolling door saja (cull mask lapis 3). |
| `LampuJalan.tscn` | Lampu | Lampu jalan simpang, hangat (#FFCF99, energi 6.8, jangkauan 7.5 m). |
| `Halte.tscn` | LampuAtap, LampuRute | Lampu atap halte dan papan rute. |

Chunk gang kedua memakai `LampuJalan.tscn` yang sama: 2 lampu di gang kedua/pelataran (tanpa bayangan, Volumetric Fog Energy 0). Tanpa lampu itu bentuk polos di luar gang nyaris hitam karena ambient hanya 0.13. Mengganti lampu di `LampuJalan.tscn` mengubah keempatnya sekaligus (2 di simpang, 2 di gang kedua).

Mode hidup gedung (`GedungArtDeco` grup Hidup) tidak menambah lampu: ruang di balik jendela dan etalase dihitung `material/interior.gdshader` sebagai emisi (lampu plafon palsu, cahaya meredup ke dalam ruang, bidang belakang/samping/lantai diberi terang berbeda). Warna cahaya kamar diatur `warna_jendela`, persentase jendela menyala `peluang_nyala`. Uniform `terang` (0.95) di shader mengatur terang semua ruang sekaligus. Kaca etalase (`kaca.gdshader`) memantulkan lampu nyata lewat specular dan memalsukan pantulan jalan karena SSR tidak bekerja pada benda transparan.

Jalan Braga memakai delapan `LampuKlasik.tscn` dengan dua lentera per tiang. OmniLight `Lampu` berwarna #FFD9A0, energi 2.6, jangkauan 7 m, specular 0.3, dan meredup pada 38–46 m.

Di `peta/ChunkJalanBraga.tscn`, De Zon, Rialto, Bank Dagang, Apotek Santosa, Rumah Dansa, dan Pasar Seni masing-masing punya satu OmniLight berwarna di depan fasad dengan radius 4,0–4,1 m dan fade pada 16–24 m. Keenam lampu memakai Volumetric Fog Energy 0 dan tanpa bayangan. Ubah warna sorot pada node lampu. `neon_toko` pada gedung mengubah strip tiap etalase serta warna kilau pada kacanya. `cahaya_toko` mengubah warna interior.

`PantulanBlokSelatan` (`pos (18, 2, 19)`, `size (12, 6, 22)`) dan `PantulanBlokUtara` (`pos (18, 2, -3.5)`, `size (12, 6, 23)`) menangkap seluruh koridor Jalan Braga masing-masing sekali, dengan box projection dan layer tangkapan 1 tanpa menyentuh gang pertama. Probe mengisi pantulan aspal dan logam saat sumber cahaya keluar layar. Kaca transparan tetap memakai kilau Fresnel di `kaca.gdshader`.

Tiga node `IsiJalan` di `peta/ChunkJalanBraga.tscn` menambah cahaya lembut pada lajur dan kurir di Jalan Braga. Jangkauannya 8 m, intensitas 0,48–0,54, dan bayangan serta kontribusi ke kabut volumetrik dimatikan. Uap Jalan Braga memakai `komponen/UapBraga.tscn` dan muncul dari mesin Kopi Djawa serta dua got. Partikelnya berisi 4–6 sprite per sumber dengan rentang tampil 18 m.

Strip etalase pertama di setiap fasad dengan `detail_toko` memakai `neon_kedip.gdshader` dengan fase per toko. Hologram dan drone memakai emisi visual dengan batas jarak tampil.

Uap panci gerobak (`UapPanci`) juga pindah dari `Cuaca.tscn` ke `Gerobak.tscn`.

- **Light → Color / Energy** mengatur warna dan kekuatan sorot.
- **Omni → Range / Attenuation** mengatur radius dalam meter dan laju pelemahan cahaya terhadap jarak.
- **Light → Specular** mengatur kilau langsung pada permukaan basah dan logam. Nilai awal 0.24.
- **Light → Volumetric Fog Energy** mengatur seberapa kuat lampu menerangi kabut. Nilai awal 0.2 untuk lampu Isi dan 0.64 untuk lainnya.
- **Shadow → Enabled** mengaktifkan bayangan. Mengaktifkannya pada banyak lampu menambah beban GPU.

Pilih **GangBraga → Permukaan bercahaya**. Cyan, Magenta dan Hangat mengubah warna material bercahaya dan huruf dengan warna aksen yang sesuai. Emisi (0.85) mengatur terang material bercahaya di gang. Huruf dan kurir tidak ikut diredupkan. Untuk mengganti warna neon beserta sorotnya, ubah juga Color pada lampu terkait.

## Gedung latar dan kabut simpang

Gedung latar di persimpangan dibuat `komponen/gedung_latar.gd` (scene `GedungLatar.tscn`, tiga baris MultiMesh, depan gedung kira-kira di world z -28, -42 dan -56). Volumetric Fog environment hanya dihitung sejauh 36 m, jadi kepudaran baris jauh dibuat di shader, bukan di environment. Environment Malam Braga tidak perlu diubah untuk ini karena ikut menerangi gang.

**`material/fasad_jauh.gdshader`** (unshaded, tidak menerima lampu):

- `haze`: tiga anak tangga `smoothstep` per baris (0.25, 0.35, 0.35). Makin besar, makin rata warnanya ke warna kabut di `ALBEDO = mix(...)`. Ubah bobotnya untuk mengatur seberapa samar baris jauh.
- `siding`: warna dinding. Nilai sekarang (0.0045, 0.0075, 0.014) sengaja sangat gelap. Pada shader unshaded, angka kecil di sini langsung terlihat di layar.
- `side_light` menggelapkan sisi samping gedung, `street_glow` membuat bagian bawah gedung sedikit lebih terang daripada atap.
- Jendela menyala: ambang `step(0.62+0.3*haze, room)` (naikkan untuk lebih sedikit jendela), `glass` untuk warnanya, dan `(1.0-0.6*haze)` untuk meredupkan jendela di baris jauh.

**`material/kabut_simpang.gdshader`** (FogVolume 84×38×55 m di belakang simpang, dipasang di `komponen/simpang.gd`):

- `near_bank` (kedalaman 22–34 m) tipis di depan baris pertama, `middle` (mulai 35 m) lebih pekat. `low` memusatkan kabut di dekat tanah.
- `DENSITY` 0.010 dan 0.030. Kepadatan ini ditambahkan ke Volumetric Fog environment, jadi naikkan pelan-pelan.
- `EMISSION` (0.016, 0.024, 0.042) membuat kabut bercahaya sendiri. Nilai besar membuat semua gedung tersapu biru yang sama, jadi jaga tetap kecil.
- Kabut dimulai di kedalaman 22 m, sedangkan gang berakhir di z -15, jadi interior gang tidak terkena.

## Lampu wajah karakter

`kurir.gd` menambah satu `OmniLight3D` sebagai anak model kurir, di depan wajah (posisi lokal `0, 1.52, -0.6`). Lampu ini ikut berputar bersama karakter.

- `light_cull_mask = 8`: hanya menyinari mesh karakter, yang diberi `layers = 2 | 8`. Gang, hujan, dan uap (layer 1 dan 2) tidak terkena.
- Tanpa bayangan, `omni_range` 1,4 m, energi 0,55, warna `ffe6d2`, specular 0,15.
- Tujuannya agar wajah tetap terbaca di bagian gang yang gelap. Kalau terlalu terang di dekat neon, turunkan `light_energy`. Kalau wajah tenggelam, naikkan sampai sekitar 0,8.
- Layer 2 tetap dipakai supaya karakter tidak masuk ke tangkapan ReflectionProbe (`cull_mask = 1`).

## Langit malam, tonemap, dan sorot kabut (v2 Visual)

- **Langit malam prosedural (`material/langit_malam.gdshader`)**: dipasang di `WorldEnvironment` (`background_mode = 2`, `Sky` dengan `process_mode = 2` incremental & `radiance_size = 1`). Menghasilkan gradien biru malam gelap ke pendar kota di horizon serta awan hujan bergerak pelan (hanya dihitung pada pass layar `!AT_CUBEMAP_PASS` agar cubemap refleksi tetap ringan).
- **Tonemap AgX + bloom multi-level**: `tonemap_mode = 4` (AgX) di `Braga.tscn` menjaga sorot neon tetap jenuh tanpa kliping putih kasar, dipadukan dengan `glow_levels` halus.
- **Sorot kabut lampu jalan (`material/sorot_kabut.gdshader`)**: kerucut cahaya aditif berbasis Fresnel di `LampuKlasik` dan `LampuJalan` untuk efek udara lembap hujan tanpa biaya volumetric tambahan.

## Cek keseimbangan

Mulai di gerobak, jalan ke tengah, lalu lihat kembali dari gerbang. Cek keterbacaan BATAGOR, detail nomor pintu, dan siluet kurir. Jika hanya pantulan yang silau, turunkan Specular lampu terdekat. Jika hanya halo terlalu besar, kurangi Glow Intensity. Jika bayangan terlalu gelap, coba Ambient Energy 0.16. Gunakan Exposure jika seluruh gambar perlu dikoreksi.

Penyesuaian P0: lampu etalase OSM memakai warna hangat bercampur neon etalase dan titik rendah di depan kaca untuk menerangi trotoar. Pool tetap memakai anggaran yang sama.

Plaza OSM memakai LampuKlasik lokal dan cahaya gerobak dari modul asli, dengan paving basah prosedural. Huruf BRAGA dan muka jam memakai emisi.

Untuk memberi ruang pada beban gang awal, preset Sedang memakai 48 langkah
SSR, filter bayangan posisional Low, dan lebar buffer kabut 48 dengan
kedalaman proyek. Preset Rendah juga memakai 48 langkah SSR dan Tinggi 128.
Ketiganya tetap memakai pantulan aspal. Di Sedang, keluaran 1920×1080
mempertahankan HUD 1080p dan merender dunia 3D pada 1728×972 (skala 90%).

## Ruas cyberpunk Jalan Braga

Di sekitar z −15 sampai 30,5 m, langit yang dilihat kamera bergradasi ke biru tua
dengan pendar ungu dan cyan di horizon. Posisi kamera mengatur transisinya
dan pewarnaan ini hanya berjalan pada pass layar. Environment dan cubemap
tetap dipakai bersama dengan gang pertama.

`peta/blok_cyber_braga.gd` memasang satu FogVolume sepanjang ruas yang
memudar dari ungu di sisi barat ke cyan di sisi timur. Dua SpotLight
tanpa bayangan di blok tengah menyorot aspal dan bagian depan toko,
lalu redup pada jarak 23–30 m. Papan neon dan hologram di utara dan
selatan mengandalkan material bercahaya dan lampu jalan yang sudah ada.
`pantulan_blok_cyber` pada mesh aspal memperlebar lapisan air dan menurunkan
roughness dengan transisi di kedua ujung Jalan Braga.

## Hujan menyeluruh, plang jalan & lalu lintas OSM

- `cuaca.gd`: `HujanLuar` kini aktif di seluruh koordinat di luar gang
  pertama (termasuk kawasan barat Alun-alun/Asia Afrika) dan bergerak
  mengikuti arah hadap serta kecepatan horizontal kamera agar hujan tetap
  merata saat berkendara.
- `peta/peta_osm.gd` (`PlangBandung`) dan `peta/kehidupan_osm.gd`: plang
  nama jalan Bandung memakai strip emissive cyan tipis, sedangkan kendaraan
  OSM memakai lampu depan dan lampu rem emissive (terang saat mengerem)
  tanpa menambah `OmniLight3D` atau bayangan.
- `peta/detail_osm.gd`, `peta/chunk_jalan_braga.gd`, dan `peta/peta_osm.gd`
  (`LandmarkBandung`): lampu PJU klasik heritage, meja kafe outdoor, JPO
  kutipan Asia Afrika, menara kembar Masjid Raya Bandung, plakat KAA, serta
  halte TMB hanya memakai permukaan emissive dan batch tanpa bayangan (`0`
  lampu dinamis tambahan).


## Material kendaraan versi 2

Mobil dan motor memakai geometri baru dari desain_kendaraan_v2.py. Aksen emisi
memakai slot Aksen/Depan/Rem yang sama, tetapi pelek sekarang logam tanpa emisi
sehingga roda tidak menjadi lingkaran neon. Ban dan jok memakai material matte,
suspensi dan pelek memakai logam dengan roughness sedang. Tidak menambah atau
mengubah lampu kendaraan/environment game. Foto studio di preview/kendaraan-v2
memakai lampu, SSAO dan bayangan khusus untuk memeriksa bentuk; foto game_*
menggunakan pencahayaan game sebenarnya. Angka FPS diambil dari game.

## Interior mobil — lanjutan AFK

Dashboard dan tombol pintu memakai emisi slot Layar/Aksen yang sudah ada;
tidak menambah lampu dinamis. Kabin menerima pencahayaan lingkungan game.
Kaca mobil pemain kini transparan dengan alpha depth pre-pass (lihat
MATERIAL.md), sehingga jok dan dashboard dapat terlihat dari luar.
Seluruh foto di preview/interior-mobil diambil memakai environment game,
termasuk foto dashboard dengan kamera uji di dekat pintu yang dibuka.

## Atmosfer & cahaya kota OSM (polish 17 Des)

- **Kabut kedalaman kota** (`material/MalamBraga.tres`, `peta/peta_osm.gd` `perbarui_atmosfer()`): `fog_enabled = true`
  dengan `fog_density = 0` (gang tetap seperti sebelumnya). Saat kamera keluar dari `INTI` (≥ 25 m), densitas naik
  perlahan ke 0,0135 (warna `fog_light_color` ungu gelap, `fog_sky_affect = 0`) dan `ambient_light_energy` turun
  0,10 → 0,075 supaya genangan cahaya lebih menonjol.
- **Volume cahaya palsu** (`material/genangan_cahaya.gdshader`, `peta/detail_osm.gd` `pendar()`): tiap lampu jalan
  (jangkauan 7,5 m), lampu klasik (7 m) dan toko (3,6 m, warna neon toko) mendapat kotak MultiMesh yang membaca depth
  buffer, merekonstruksi posisi + normal, lalu menambah cahaya = warna lampu × warna layar (meniru albedo) + sedikit
  aditif. Satu draw call per chunk, tanpa OmniLight tambahan. Pool OmniLight lama (5 jalan + 4 toko) tetap.
- **Kerucut kabut lampu kota** (`SorotKabut`, `sorot_kabut.gdshader`, kuat 0,075): sama dengan lampu gang.

## Grading & atmosfer kota (17 Des)

- **LUT** `material/grading_kota.png` (32³, impor `3d_texture` 32 irisan horizontal) di `adjustment_color_correction`
  `MalamBraga.tres`; `adjustment_saturation` 1,12 → 1,0. LUT: warna dasar dikusamkan 34 % kecuali neon terang-jenuh,
  bayangan bergeser teal, highlight sedikit hangat, kurva S 0,28. Dibuat dengan skrip Python (dicatat di PROGRESS).
- **Haze kota** (`peta_osm.gd` `perbarui_atmosfer()`): saat keluar inti, `volumetric_fog_density` 0,011 → 0,019, albedo
  kabut bergeser ke teal, `tonemap_exposure` 0,98 → 1,08 (dasar gedung lebih gelap).
- **Volume cahaya palsu** `kuat` 2,4 → 3,3 (mengimbangi dinding yang kini kusam); iklan raksasa ikut memberi pendar 4,5 m.
  Kotak volume kini hanya dari tanah sampai 0,5 m di atas bohlam (bohlam = puncak − 0,5 m) dan piksel di luar jangkauan
  di-`discard`; jangkauan toko 3,0 m, OmniLight toko nyata 4 → 2 (`JUMLAH_LAMPU_TOKO`).
- **Lampu depan kendaraan kota** (`kehidupan_osm.gd` `tambah_sorot_kendaraan()`): volume yang sama (bohlam virtual 1,4 m,
  jangkau 4,2 m angkot / 3,0 m motor, `kuat` 2,6, `dasar` 0,09) + kerucut kabut `sorot_kabut` (`kuat` 0,06). Tanpa
  OmniLight/SpotLight, terlihat ≤ 55–60 m.
- **SDFGI** hanya preset Tinggi (`kualitas.gd`: 4 cascade, occlusion, energi 1,2): neon & iklan memantul ke dinding/aspal.
  Sedang/Rendah tidak berubah.
