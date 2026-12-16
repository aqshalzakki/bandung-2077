# Arsip Detail Material Historis (Desember 2026)

## Karakter wanita (tahap 4)

> **Tidak dipakai lagi.** Diganti heroine (lihat bagian "Karakter heroine"). File `karakter/` masih ada di disk dan belum dihapus.

| Resource | Pemakaian | Sumber |
|---|---|---|
| karakter/wanita.glb | Karakter pemain: satu mesh berkulit (±13.500 segitiga, 8 material), rangka 23 tulang, animasi `idle` (2 s) dan `walk` (1 s). Dipasang di `kurir.gd`. | Dibuat di proyek dengan `karakter/build_karakter.py` (Blender 5.3, skrip prosedural). Tidak memakai aset luar. Rujukan bentuknya turnaround milik user. |
| karakter/wanita_renda.png | Motif renda di gaun, digambar prosedural oleh skrip yang sama. Gaun tetap opaque dan dua sisi. | Diekstrak Godot dari GLB. |

Untuk mengubah model, sunting `karakter/build_karakter.py` lalu jalankan:
`blender -b --factory-startup --python karakter/build_karakter.py -- karakter/wanita.glb <folder_render>`.
Skrip menulis ulang GLB dan merender 4 tampak (`rest_*`, `walk_*`) ke folder render. Konstanta `LANGKAH` (1,8 m/s) di `kurir.gd` adalah kecepatan saat `walk` diputar 1x. Ubah konstanta itu jika panjang langkah di skrip diubah.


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
