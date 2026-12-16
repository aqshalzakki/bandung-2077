# Jalan Braga 2077

## P0–P4 — 15 Desember 2026

Titik aman `6533c97` pada branch `malam/braga-hidup`. Rincian tiap tugas
dan perintah uji ada di [PROGRESS.md](PROGRESS.md) dan [AGENTS.md](AGENTS.md).
Tangkapan P0–P4 dibuat di Godot 4.8 Forward+, 1920×1080, preset Sedang,
RTX 3050 Laptop 4 GB. Foto pengguna dipakai sebagai rujukan bentuk, warna
dan penataan. Aset dalam game tetap berasal dari proyek dan sumber yang
dicatat di [MATERIAL.md](MATERIAL.md).

| Prioritas | Hasil dan bukti | FPS rata-rata |
|---|---|---:|
| P0 | Environment Malam Braga bersama, warna kuning hangat dan neon lokal dari etalase jatuh ke trotoar. Aspal basah dan fog memakai pengaturan gang. [Gang pertama](preview/malam-p0/chunk-gang.jpg), [blok OSM](preview/malam-p0/chunk-0_0.jpg), [motor](preview/malam-p0/motor-0_0.jpg). | 63,5 / 75,7 / 73,6 |
| P1 | Blok contoh dikembangkan menjadi enam profil fasad pada 1.298 tapak dari 87 chunk. Ada 2.335 muka toko atau pintu servis. Nama usaha fiktif, sudut membulat, parapet, genteng, kaca patri, interior dan siluet barista/pengunjung pada Kopi Sela. [Tampak jalan](preview/malam-p1/chunk-0_0.jpg), [tampak atap](preview/malam-p1/atap-0_0.jpg). | 78,9 / 99,4 |
| P2 | Taman Braga dan Alun-alun memakai modul plaza dengan paving, kerb hitam putih, lampu, jam, bangku, sepeda, motor parkir, pedagang, pejalan dan obrolan. Huruf BRAGA dari geometri prosedural. [Braga](preview/malam-p2/chunk-0_2.jpg), [Alun-alun](preview/malam-p2/chunk--2_4.jpg). | 98,0 / 107,1 |
| P3 | Minimap memakai ruas, taman dan penanda dari data chunk, mode setempat atau kota, dan kredit ODbL yang dapat dibuka di panel. [Peta kota](preview/malam-p3/chunk--2_4.jpg), [ruas timur](preview/malam-p3/chunk-7_4.jpg). | 103,6 / 126,1 |
| P4a | Gas bertahap, kecepatan mundur dibatasi, kamera memberi waktu melihat sekitar, dan E meminta rem sebelum turun di lokasi berpijakan. [Motor bergerak](preview/malam-p4a/MotorBraga.jpg), [mobil bergerak](preview/malam-p4a/MobilBraga.jpg). | 85,2 / 86,5 |
| P4b | Kendaraan game utama memakai tingkat penyok, lampu/kaca rusak, dan asap. Pot/peti plaza, bangku Braga dan lampu lama memakai serpihan pool. F6 mematikan partikel dan genangan darah. [Kerusakan plaza](preview/malam-p4b/plaza-destruksi.jpg). | 89,1 |

Cakupan `uji_fasad_osm.gd` merakit semua chunk. Uji koridor menggunakan ray
pusat pada jalur sekitar 275 m ke Braga, 468 m di sambungan Asia Afrika, dan
894 m ke Alun-alun, tanpa celah atau hambatan pada garis uji. Jalur Alun-alun
memutar untuk menghindari tapak yang bertabrakan dengan pintasan sumber.
15 chunk masih aktif saat uji berakhir. Uji berkendara menggerakkan kendaraan
asli di ruas OSM dan memeriksa kamera, kontak roda, rem dan turun.

Uji gameplay membuktikan tiga tingkat kerusakan pada mobil/motor, pot/peti
pecah, serpihan kembali ke pool sesudah 10 detik, dan efek darah hilang saat
dinonaktifkan dengan audio benturan tetap dipicu. Uji ini tidak menulis atau
membaca ulang preferensi pengguna, sehingga persistensi F6 lintas peluncuran
belum diverifikasi. Preferensi normal disimpan ke `user://preferensi.cfg`.

Audit akhir menghasilkan 87 tangkapan. [Lembar 1](preview/malam-final/kontak-1.jpg),
[lembar 2](preview/malam-final/kontak-2.jpg), dan
[lembar 3](preview/malam-final/kontak-3.jpg) mencatat kondisi sebelum koreksi
performa. Uji fasad mendeteksi nol pasang profil kembar pada tapak bertetangga
dalam jarak 0,85 m. Sebanyak 86 dari 87 titik mencatat 62,1–119,8 FPS.
Satu perpindahan kamera mendadak di (0,1) mencatat 15,7 FPS dan naik ke
74,5 FPS saat diulang. Pengukuran gang pada putaran ulang mencatat 58,0 FPS.

Koreksi akhir membatasi SSR pada preset Sedang ke 80 langkah dan mengantre
chunk tujuan saat kendaraan mendekati batas. Pada uji ulang, gang 62,4 FPS,
(0,1) 81,1 FPS, dan (1,2) 74,5 FPS. Motor melintasi z 120 pada 80,9 FPS,
p95 13,55 ms dan maksimum 38,38 ms. Sebelum koreksi motornya 65,3 FPS
dengan satu frame 402,42 ms. Mobil melintasi batas pada 80,3 FPS, p95
13,15 ms dan maksimum 13,57 ms. Hasil mentah tersimpan di
[audit 87 chunk](preview/malam-final/audit.log), [uji ulang](preview/malam-performa/uji.log),
dan [log kendaraan lintas chunk](preview/malam-performa/lintas.log).

Sisa kerja: 23 chunk sumber berisi jalan tanpa bangunan. Trotoar toko OSM
memakai interior mapping dan generator berulang, dengan tingkat detail
lebih ringan dari toko buatan tangan di gang. Pejalan plaza dan kendaraan
parkir tersedia dekat plaza, sedangkan lalu lintas otonom tetap beroperasi
di koridor Braga lama. Koridor diuji dari pusat ruas, sehingga semua sisi
jalan, trotoar, cabang, dan potensi tembus geometri belum diperiksa satu per
satu. Pengukuran FPS adalah rata-rata untuk sampel terukur. Sandbox masih
melaporkan gagal menulis cache shader atau log `user://`. Beberapa uji
headless melaporkan resource tersisa saat proses ditutup.

## Generator kota OSM dan preset Malam Braga — 15 Desember 2026

87 chunk menggunakan generator yang sama. Cakupan tercatat 1.298 bangunan,
2.606 unit toko dan 1.544 tiang. Setiap bangunan punya sekurangnya satu
etalase di sisi yang dipilih dari panjang fasad dan arah ke jalan. Etalase
punya interior mapping, pintu, papan nama, kanopi, dan neon. Fasad memakai
ritme jendela, lis, warna, tinggi, dan parapet yang berbeda. Massa dan jejak
tetap mengikuti data OSM. 23 chunk berisi jalan tanpa jejak bangunan.

Jalan memakai aspal basah dan marka, dengan trotoar, pohon, bangku, tiang
dan rentang kabel berdasarkan kondisi ruas. Taman OSM juga ditanami.
Environment `MalamBraga.tres` memakai setelan gang pertama. Pool lokal
membatasi lampu yang menerangi sekitar kamera menjadi maksimal 5 lampu
jalan, 4 lampu etalase dan satu lampu isi lembut. Lampu jauh berupa emisi.
Kenampakan kota tetap lebih sederhana dari gang pertama karena fasad
berulang dibangun dari jejak OSM dan satu set modul.

Tangkapan di `preview/osm-semua/` mencakup satu sudut di setiap chunk.
Semua diperiksa melalui [lembar 1](preview/osm-semua/kontak-1.jpg),
[lembar 2](preview/osm-semua/kontak-2.jpg), dan
[lembar 3](preview/osm-semua/kontak-3.jpg). Bandingkan
[gang pertama](preview/osm-semua/sampel-gang.jpg),
[ruas OSM sebelum](preview/osm-semua/awal-0_0.jpg),
[ruas setelah](preview/osm-semua/sampel-0_0.jpg), dan
[foto motor](preview/osm-semua/motor-0_0.jpg).

| Titik | Sebelum FPS | Sesudah FPS |
|---|---:|---:|
| Gang pertama | 67,3 | 60,8 |
| OSM 0,0 | 113,3 | 72,7 |
| OSM 1,0 | 139,5 | 80,5 |
| OSM 0,2 | 140,2 | 89,3 |
| OSM dengan motor di 0,0 | — | 71,7 |

Godot 4.8 Forward+, preset Sedang, 1920×1080, RTX 3050 Laptop.
Audit 87 titik mencatat 66,2–116,7 FPS rata-rata setelah pemanasan,
tanpa kegagalan cakupan. Sampel ulang dua detik mencatat 66,1 FPS
sebagai hasil terendah di area OSM. Gang pertama menyisakan margin
0,8 FPS pada sampel ini. Pengukuran memakai kamera tetap setelah
streaming dan tidak menyatakan batas minimum setiap frame selama berkendara.
Motor ditempatkan untuk memeriksa keterbacaan visual.

Jalankan `godot --path . --script preview/.uji-malam/audit_osm.gd -- --preset=sedang`
untuk audit seluruh chunk. Gunakan `--sampel` untuk perbandingan
kamera tetap dan `--motor` untuk foto motor. Uji headless
`preview/.uji-malam/uji_pijakan_osm.gd` lolos pada tiga ruas yang memasuki
petak tanpa lantai chunk. Renderer masih melaporkan cache shader
`user://` tidak dapat ditulis di sandbox. Hasil gambar dan audit FPS tersimpan.

## Perbaikan lanjutan — 15 Desember 2026

Permintaan aktif: bidang hitam pada jalan/gedung, footer minimap, dan lampu
dekat bangku yang belum bereaksi terhadap tabrakan. Instruksi lama empat tahap
dipakai sebagai konteks. Branch tetap `malam/braga-hidup`; tidak commit/push.

- Bidang jalan OSM yang dahulu menembus area inti dan footer atribusi sudah
  diperbaiki pada `7e6f834`. Render kondisi awal sekarang membuktikan keduanya
  sudah tidak muncul. Bercak tersisa merupakan kontras aspal kering/genangan.
  `lembut_genangan = 1` memperhalusnya hanya pada Braga dan simpang.
- Gedung OSM yang masih hitam polos kini mendapat shader fasad dengan jendela
  acak dua warna dan dinding terbaca. Tidak menambah mesh, collision, atau lampu.
- TiangRusak sebelumnya hanya menghitung radius dari pusat kendaraan; bumper
  panjang mobil dapat melewatinya tanpa memicu roboh. Kini memakai jarak ke
  tapak kendaraan dalam koordinat lokal, sehingga arah kendaraan ikut dihitung.
- Screenshot sebelum/sesudah: `preview/perbaikan-sebelum_awal.png`,
  `preview/perbaikan-sebelum_utara.png`, `preview/perbaikan-sebelum_simpang.png`,
  dan padanannya `preview/perbaikan-sesudah_*.png`.

| Titik | Sebelum FPS / ms | Sesudah FPS / ms |
|---|---:|---:|
| Awal gang | 63,7 / 15,70 | 62,8 / 15,92 |
| Braga dari utara | 75,2 / 13,31 | 73,1 / 13,68 |
| Simpang | 103,1 / 9,70 | 99,9 / 10,01 |

Sedang, 1920×1080, Forward+, RTX 3050 Laptop, rata-rata 3 detik setelah
pemanasan; semua rerata di atas 60 FPS. Frame maksimum di spawn sesudah
17,75 ms, jadi ini bukan jaminan seluruh frame selalu di atas 60 FPS.

Uji `godot --headless --path . --script preview/.uji-malam/uji_perbaikan_visual.gd`
lolos: 12 lampu roboh/padam saat bumper mobil menyentuh, bergerak jatuh,
pulih/menyala kembali, motor pelan tidak merobohkan, depan motor cepat
merobohkan, melintas jauh tidak memicu, footer hilang, material OSM terpasang,
dan serpihan kembali ke pool setelah simulasi 10 detik. Uji memakai kendaraan
asli yang dibekukan dan memanggil pemeriksaan tabrakan; tes mengemudi manual
tetap dapat dilakukan dengan E, lalu menabrak lampu di atas 2,4 m/s (~9 km/jam).

Uji rute lama `uji_jalur.gd`: putaran 25,30 s, y minimum -0,003 m; 9 dari 10
pembatas lolos. Pemeriksaan pagar selatan gagal karena kode memang tidak
memasang pagar tersebut saat PetaOSM ada; asumsi uji lama belum mengikuti
akses selatan OSM. Collision tidak diubah oleh perbaikan ini.

Tidak ada error parse/shader baru. Lingkungan sandbox masih mengeluarkan
pesan gagal menulis log/cache shader `user://`; uji headless juga melaporkan
ObjectDB/resource tersisa saat keluar (terjadi pada uji rute lama juga).
Cara cek visual: F5, Sedang/F3, susuri simpang dan Jalan Braga, amati HUD FPS,
gedung seberang barikade, transisi genangan, serta minimap tanpa footer.

Branch lokal `malam/braga-hidup`, mulai dari `3329542`. Uji render memakai Godot 4.8 Forward+, preset Sedang, 1920×1080, RTX 3050 Laptop 4 GB. Tabel berisi FPS rata-rata dari kamera tetap setelah pemanasan. Patokan awal di spawn 63,3 FPS, Jalan Braga dari utara 83,2, dari selatan 81,5, dan simpang 112,5.

## 1. Warung, loket, pencahayaan, dan uap

- Kopi Djawa berisi mesin, gelas, wadah kopi, dan menu. Bank punya terminal dan meja setor/tarik. Penukaran punya papan kurs yang lebih besar, terminal, dan loket. Bioskop Rialto punya terminal tiket dan papan jadwal.
- Uap tipis muncul di Kopi Djawa dan dua got Jalan Braga. Tiga lampu isi lokal menerangi permukaan jalan dan kurir.
- Screenshot [Kopi Djawa, Bank Dagang, dan Bioskop Rialto](preview/malam-01-warung.png).
- Uji manual dengan F5. Berjalan ke Kopi Djawa di sisi barat, Bank Dagang dan Penukaran di sisi timur dekat simpang, lalu Loket di Bioskop Rialto. Periksa uap saat melihat got dan etalase kopi, serta HUD ketika melintasi lajur.
- Uji headless memeriksa tiga sumber uap, isi empat etalase, dan tiga lampu. Putaran selesai dalam 25,30 s dan 10 pembatas lolos uji dorong.
- Godot melaporkan kegagalan menulis dua entri cache shader pada peluncuran render di sandbox. Shader tetap dirender, termasuk pada tangkapan visual.

| Titik | FPS | ms/frame |
|---|---:|---:|
| Spawn | 62,6 | 15,99 |
| Braga dari utara | 80,1 | 12,48 |
| Braga dari selatan | 80,1 | 12,49 |
| Simpang | 110,2 | 9,08 |
| Kopi | 88,2 | 11,33 |
| Bank | 88,0 | 11,36 |
| Rialto | 84,8 | 11,80 |

## 2. Pejalan kaki

- Sepuluh warga bergerak pada lima ruas trotoar. Setiap pasangan berhenti, saling menghadap, dan mengobrol dengan gestur sebelum kembali berjalan. Ada sepuluh variasi warna dan tinggi, serta lima pemakai payung. Warga bisa dilalui kurir di trotoar yang sempit.
- Screenshot [pejalan kaki Jalan Braga](preview/malam-02-pejalan.png).
- Uji manual dengan F5. Diam di depan Kopi Djawa atau di trotoar timur dekat Penukaran sekitar 30 detik. Amati pasangan datang, berhenti menghadap, lalu berpisah.
- Uji simulasi 48 detik mencatat 20,1–35,4 m per warga, jeda untuk semua warga, dan sampai empat pasangan mengobrol serentak. Pada 2.400 sampel posisi jumlah yang keluar trotoar atau beririsan dengan rintangan statis adalah nol. Putaran 25,30 detik dan 10 pembatas lolos.
- Run render menghasilkan pesan cache shader pada startup sandbox. Uji scene headless dan gambar hasil berjalan.

| Titik | FPS | ms/frame |
|---|---:|---:|
| Spawn | 63,2 | 15,82 |
| Braga dari utara | 78,6 | 12,72 |
| Braga dari selatan | 80,4 | 12,43 |
| Simpang | 110,7 | 9,04 |
| Trotoar barat | 89,8 | 11,14 |

## 3. Angkot listrik dan motor

- Satu angkot trayek 03 dan satu motor dengan pengendara berputar di dua lajur kiri. Kendaraan mengerem untuk kurir dan menjaga jarak antrean. Keduanya melanjutkan setelah jalur bebas. Bodi, pengendara dan lampu emisi dibuat dari geometri proyek.
- Screenshot [angkot listrik dan motor](preview/malam-03-kendaraan.png).
- Uji manual dengan F5. Berdiri di lajur di depan angkot atau motor yang mendekat dan tunggu sampai berhenti. Kembali ke trotoar untuk melihat kendaraan meneruskan perjalanan.
- Uji headless pada 60 Hz mencatat laju nol saat kurir berada di depan angkot dan motor, masing-masing pada jarak pusat 2,73 m dan 1,92 m. Saat jalur bebas keduanya kembali mencapai 2,75 m/s. Antrean mempertahankan jarak pusat 3,97 m. Dari 830 sampel sapuan angkot, sisi terluar berada di x 14,74–21,26 m dan bebas dari motor parkir.
- Pada scene terintegrasi, keduanya diam selama satu detik saat diuji dan mulai jalan lagi dalam 0,6 detik setelah kurir pindah. Uji 110 detik tidak menemukan kendaraan keluar lajur atau menembus rintangan. Putaran dan 10 pembatas lolos. Pesan cache shader sandbox masih terjadi saat startup.

| Titik | FPS | ms/frame |
|---|---:|---:|
| Spawn | 64,4 | 15,54 |
| Braga dari utara | 81,1 | 12,34 |
| Braga dari selatan | 81,1 | 12,33 |
| Simpang | 113,7 | 8,79 |
| Dekat angkot | 83,2 | 12,03 |
| Dekat motor | 84,0 | 11,91 |

## 4. Suasana Jalan Braga

- Drone berpatroli di atas lajur. Hologram di atas Kopi Djawa memberi arah angkot. Kucing berjalan dan berhenti di trotoar dekat Rialto. Neon etalase berkedip dengan fase masing-masing dan tetes hujan membuat riak Jalan Braga lebih jelas.
- Screenshot [drone, hologram, dan kucing](preview/malam-04-suasana.png).
- Uji manual dengan F5. Lihat ke atas Kopi Djawa untuk papan angkot, lalu lihat trotoar depan Rialto. Tekan H dua kali untuk membandingkan genangan saat hujan mati dan menyala.
- Uji headless mengamati drone bergerak 37,47 m pada ketinggian 5,85–6,35 m, dan kucing 5,43 m di ruas depan Rialto. Lima etalase awal punya material kedip. Pengali riak terbaca 1,55 di Braga dan tetap 1,0 di luar Braga. Putaran dan 10 pembatas lolos.
- Pesan cache shader sandbox muncul saat startup. Kurir menutupi sebagian kecil siluet kucing pada screenshot.

| Titik | FPS | ms/frame |
|---|---:|---:|
| Spawn | 66,9 | 14,95 |
| Braga dari utara | 84,1 | 11,89 |
| Braga dari selatan | 83,6 | 11,96 |
| Simpang | 116,8 | 8,56 |

## 5. Audio Jalan Braga

- `peta/audio_braga.gd` (`AudioBraga` di `peta/ChunkJalanBraga.tscn`) memutar lima lapis suara lokal Jalan Braga: hujan (terikat tombol H), radio kecil di meja etalase Kopi Djawa (jangkauan 9 m), gumaman obrolan mengikuti pasangan pejalan kaki yang sedang berhenti (jangkauan 7 m), dengung motor listrik pada angkot dan skuter yang pitch-nya mengikuti laju kendaraan, serta langkah kaki kurir saat berjalan/berlari di Jalan Braga.
- Semua enam file OGG (32 kHz mono) di `assets/audio/braga/` memakai aset CC0 1.0 terverifikasi (SpritePilot, OpenGameArt/Hernanda Cahyo Kurniawan, OpenGameArt/StarNinjas, OpenGameArt/Ogrebane, Kenney) serta sintesis dengung motor listrik buatan proyek. Sumber dan penyesuaian tercatat di `MATERIAL.md`. File `fan_interval.wav` dari sesi sebelumnya tidak dipakai karena URL asalnya tidak terverifikasi.
- Etalase Kopi Djawa mendapat model radio kecil berantena dan indikator LED di sudut kanan meja. Gang pertama dan karakter kurir tidak diubah dan bebas dari pemutar audio baru.
- Screenshot [radio Kopi Djawa, warga, dan kendaraan Jalan Braga](preview/malam-05-suara.png).
- Uji manual dengan F5. Masuk ke Jalan Braga, dengarkan hujan (tekan H dua kali untuk memastikan audio hujan ikut mati/nyala), dekati Kopi Djawa untuk mendengar radio, berdiri di dekat pasangan pejalan kaki yang sedang mengobrol, dengarkan dengung angkot/motor saat melintas dan melambat, lalu berjalan/berlari untuk mendengar langkah kaki. Kembali ke gang pertama untuk memastikan audio lokal Jalan Braga berhenti.
- Uji headless `uji_p5.gd` lolos seluruh pengecekan: 2 mesin kendaraan, 2 sampel langkah, hujan/radio/obrolan terpasang dan aktif lokal di Braga, tombol H meredam dan menyalakan hujan tanpa mematikan radio, 6 langkah terpicu saat kurir bergerak, semua pemutar berhenti saat kembali ke gang, dan semua 6 bus audio mengeluarkan PCM non-senyap (max RMS 0,00046–0,01355). Putaran 25,30 dtk (y min -0,003 m) dan 10 pembatas lolos.
- Pada run render sandbox, Godot mencetak pesan gagal membuat folder cache shader `user://` saat startup (perilaku sandbox yang sama dengan prioritas sebelumnya); seluruh shader dan audio tetap berjalan normal.

| Titik | FPS | ms/frame |
|---|---:|---:|
| Spawn | 67,4 | 14,84 |
| Braga dari utara | 84,9 | 11,77 |
| Braga dari selatan | 84,5 | 11,84 |
| Simpang | 118,8 | 8,42 |
| Kopi Djawa | 95,4 | 10,48 |
| Trotoar warga | 94,7 | 10,56 |
| Kendaraan Braga | 83,6 | 11,96 |

## 6. Seluruh blok Jalan Braga

- Ketujuh gedung yang sebelumnya masih polos atau dibuat lewat skrip (`WismaKencana`, `GedungSinar`, `HotelParahyangan77`, `GedungMerapi`, `RumahDansa`, `KantorPos77`, `PasarSeni`) dipindahkan ke `peta/ChunkJalanBraga.tscn` dengan kualitas penuh (`hidup = true`, `detail_toko = true`), sehingga seluruh **11 gedung** dan **23 etalase** Jalan Braga hidup serta dapat diedit langsung dari Inspector.
- Warna, gaya mahkota (`0-1-2-0-1` di barat, `2-1-0-1-0-2` di timur), palet neon, props trotoar, poster, dan interior dibuat bervariasi tanpa kembar berdekatan maupun seberang jalan (`GedungSinar` diubah ke abu biru retro agar tidak menyerupai `ApotekSantosa`). Pajangan elektronik membaca judul dari `papan_loket` (`ARLOJI • OPTIK`, `RADIO • AMPLIFIER`, `KURIR DRONE 24J`), dan etalase `PATUNG` di `PasarSeni` menampilkan tumpuan serta patung abstrak perunggu/marmer.
- Jalur kedua trotoar dirapikan: semua 3 bangku barat digeser 0,28 m ke tepi kerb, tiang `LampuKlasik` digeser 0,10 m mendekati kerb (`x = 13,65` dan `22,35`), kotak collision `props_toko` dirampingkan mengikuti bentuk fisiknya (`z = 0,46 m`), dan sisi pipa/props diatur menjauhi tiang lampu. Hasilnya koridor trotoar barat dan timur keduanya tersambung penuh `44,20 / 44,60 m` hingga pagar proyek (`z = 29,5..29,8`).
- Optimasi performa: `AcKipas` mematikan `cast_shadow` dan memakai `visibility_range_end = 35 m`; jumlah `ReflectionProbe` tetap 2 (diperluas mencakup seluruh Jalan Braga tanpa menyentuh gang pertama); hanya ditambah 2 lampu aksen lokal timur-selatan (`LampuDansa`, `LampuPasarSeni`) tanpa bayangan dengan fade 16–22 m.
- Screenshot [seluruh blok Jalan Braga dari utara, selatan, dan ujung Pasar Seni/Rialto](preview/malam-06-semua-blok.png).
- Uji manual dengan F5. Susuri trotoar barat dari utara ke selatan (Wisma Kencana → Gedung Sinar → Hotel Parahyangan 77 → Toko De Zon → Bioskop Rialto) lalu kembali lewat trotoar timur (Pasar Seni → Kantor Pos 77 → Rumah Dansa → Gedung Merapi → Apotek Santosa → Bank Dagang). Pastikan seluruh 23 etalase menyala dengan interior beragam, tidak ada trotoar yang menyangkut, dan angka HUD tetap ≥ 60 FPS.
- Uji otomatis lengkap lolos 100% tanpa gagal: `uji_p6.gd --p6` (11/11 gedung hidup, 23/23 etalase hidup, trotoar barat & timur 44,20/44,60 m), `uji_p1.gd`, `uji_p2.gd` (`keluar_jalur=0`, `overlap=0`), `uji_p3.gd` (`gagal=0`, `overlap=0`), `uji_p4.gd`, `uji_p5.gd`, serta `uji_jalur.gd` (putaran 25,30 dtk, y min -0,003 m, 10 pembatas OK).
- Catatan: pesan sandbox gagal membuat folder cache shader `user://` tetap muncul saat peluncuran render di sandbox; seluruh visual, audio, dan performa berjalan normal.

| Titik | FPS | ms/frame |
|---|---:|---:|
| Spawn | 67,2 | 14,88 |
| Braga dari utara | 80,2 | 12,46 |
| Braga dari selatan | 78,8 | 12,69 |
| Simpang | 116,5 | 8,58 |
| Suasana tengah | 80,2 | 12,46 |
| Ujung selatan | 105,8 | 9,45 |
