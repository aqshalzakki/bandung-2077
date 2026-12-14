# Jalan Braga 2077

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
