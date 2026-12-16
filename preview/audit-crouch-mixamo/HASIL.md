# Audit enam animasi crouch Mixamo — 16 Desember 2026

Rekomendasi: **Crouch Walking.fbx** untuk bergerak dan **Crouch Idle.fbx** untuk diam.
File sumber hanya dibaca dari Downloads; keenam SHA-256 tetap sama. Belum ada
penggantian GLB atau controller game, sehingga tidak ada perubahan FPS runtime.

| File | Penilaian |
|---|---|
| Crouch Walking.fbx | Pilihan utama jalan: torso condong 30–36°, langkah rendah, tangan siap membawa senjata. 1,17 detik; gerak maju sekitar 1,07 m/s. |
| Crouch Idle.fbx | Pilihan utama idle: kedua kaki berpijak, lutut tetap terangkat dari lantai; sikap asimetris dengan torso 16–17° condong. 1,67 detik. |
| Crouched Walking.fbx | Alternatif gerak tanpa senjata: lengan lebih bebas/berayun, langkah lebih cepat sekitar 1,24 m/s. |
| Crouched Walking (1).fbx | Gerakan berbeda: torso lebih tegak (4–10°), tangan menjangkau depan lebih jauh; kecepatan sekitar 0,82 m/s. |
| Idle Crouching.fbx | Satu lutut menyentuh lantai: gunakan untuk keadaan berlutut, bukan idle crouch utama. |
| Idle Crouching Aiming.fbx | Variasi membidik sambil berlutut. Lower-body hampir sama dengan Idle Crouching. |

Pemeriksaan sendi animasi sumber pada fase tengah: lutut kanan Idle Crouching
sekitar −0,009 m dan Aiming −0,006 m, sedangkan Crouch Idle sekitar 0,212 m
(di atas lantai). Pada Crouch Idle kedua ankle sekitar 0,071–0,073 m dan kedua
toe sekitar 0,003–0,007 m. Jadi Crouch Idle tidak menumpu pada satu lutut;
sikapnya crouch dengan kaki depan/belakang yang tidak sejajar.

Ketiga file berjalan masih memiliki root motion: perpindahan sekitar
1,25 / 1,40 / 1,28 m per siklus. Saat integrasi, hapus drift linear agar in-place
melalui pipeline yang sudah ada dan sesuaikan laju langkah dengan controller.
Tidak perlu mengunduh ulang hanya untuk root motion.

Semua file memiliki tulang target yang dibutuhkan (41 tulang); rasio panjang
kaki target/sumber ~1,0. Rest pose perlu tetap diretarget seperti pipeline
heroine yang sudah ada; perbedaan posisi tangan pada rest pose bukan bukti
bahwa proporsi karakter berbeda.

Preview pada heroine memakai rig/material dan bobot rok dari generator lama,
berhenti sebelum ekspor heroine_game.glb. Berjalan disampel pada empat fase,
idle dua fase, masing-masing tampak samping dan tiga perempat. Lihat audit.json,
sendi_sumber.json dan file PNG. Tidak ada pose senjata/IK runtime saat preview;
tangan preview adalah gerak FBX asli. Untuk menggabungkan pasangan pilihan,
perlu mengecek blending pinggul serta penyesuaian tangan untuk pistol.
