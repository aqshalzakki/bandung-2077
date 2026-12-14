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
