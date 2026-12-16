# Catatan Malam — Vertical Slice Cyberpunk Action-Shooter RPG Extraction

Tanggal: 16 Desember 2026 (sesi AFK selesai menyeluruh)
Engine: Godot 4.8 Forward+, preset Sedang, 1920×1080 (RTX 3050 Laptop 4 GB).
Status git: **belum di-commit / belum di-push** (menunggu review Anda).

## Ringkasan Pencapaian Tahap 4 (Penutup Vertical Slice)

Seluruh *core gameplay loop* **Bandung 2077 — Cyberpunk Action-Shooter RPG Extraction** kini sudah utuh dan bisa dimainkan dari awal sampai ekstraksi:

1. **Terminal Fixer Kang Raka di Gang Braga (`komponen/sistem_gig.gd` & `ui/fixer_cyber.gd`):**
   - Kiosk terminal hologram ditempatkan rapi di dinding kiri awal Gang Braga (`x=-1,38, z=11,5`, tidak menabrak gerobak Batagor). Tekan **`E`** di dekatnya untuk membuka Terminal Fixer.
   - **3 Kontrak Gig** dengan jarak, skuad, dan hadiah bertingkat:
     - **Sapu Braga Utara** (`+350 KREDIT`) — 5 musuh termasuk 1 Bos Elite.
     - **Penyergapan Braga Selatan** (`+500 KREDIT`) — 6 musuh termasuk 1 Bos Elite.
     - **Bersihkan Simpang Cikapundung** (`+750 KREDIT`) — 6 musuh (2 Drone) termasuk 1 Bos Elite.
   - **Toko Suplai Lapangan Fixer:**
     - **Medkit Nano (+1)** — `120 KREDIT`
     - **Amunisi Penuh** — `60 KREDIT`
     - **Peti Misteri Cyber** (jaminan 1 Senjata/Cyberware **Epik/Legendaris** langsung ke Stash) — `450 KREDIT`
2. **Bos Elite (`komponen/musuh_cyber.gd`):**
   - Skala `1,22×`, HP `185`, armor & visor emas/magenta, label `★ BOS ELITE` selalu terlihat, serta **jaminan drop tambahan Epik/Legendaris** saat tumbang.
3. **Panel Misi HUD & Penanda Minimap (`ui/hud_cyber.gd`, `komponen/minimap_hud.gd`):**
   - **PanelMisi** di kiri atas menampilkan judul Gig, sisa musuh, dan jarak real-time (`m`), lalu otomatis berganti menjadi **`EKSTRAKSI KE GANG BRAGA`** setelah area bersih.
   - **Penanda tujuan berkedip** di minimap (kuning untuk lokasi Gig, hijau untuk pulang ekstraksi ke Gang Braga), tertahan di tepi minimap bila jauh agar motor/mobil enak dipakai navigasi.
4. **Mekanik Ekstraksi & Ekonomi Lengkap (`komponen/sistem_gig.gd`, `kurir.gd`, `ui/inventori_cyber.gd`):**
   - **Pilar cahaya ekstraksi hijau** menyala di Pos Aman Gang Braga setiap kali membawa loot di **Tas Misi** atau setelah Gig selesai.
   - Masuk ke Pos Aman Gang Braga otomatis memindahkan seluruh isi **Tas Misi → Stash Aman**, mencairkan hadiah Kredit Gig, memutar chime ekstraksi, dan melakukan auto-save ke `user://save_rpg.json`.
   - **Risiko Extraction:** jika HP habis sebelum pulang ke Gang Braga, **seluruh isi Tas Misi hangus**, sedangkan senjata terpasang, 3 slot Cyberware, dan Stash Aman tetap 100% utuh.
   - **Jual Item (`JUAL +50/+120/+260/+550`)** ditambahkan pada setiap kartu item di Inventori (`Tab` / `I`) sehingga Stash yang penuh bisa diubah menjadi Kredit.

## Hasil Verifikasi Otomatis & Performa (1920×1080, Sedang)

| Uji | Hasil | FPS Rata-rata / ms | Bukti Screenshot |
|---|---|---|---|
| `uji_shooter_tahap1.gd` (headless regresi) | **`gagal=0`** | — | `preview/shooter-tahap-1/` |
| `uji_combat_tahap2.gd` (headless regresi) | **`gagal=0`** | — | `preview/combat-tahap-2/` |
| `uji_loot_rpg_tahap3.gd` (headless regresi) | **`gagal=0`** | — | `preview/loot-tahap-3/` |
| `uji_gig_ekstraksi_tahap4.gd` (render 1080p) | **`gagal=0`** | Gang Fixer **72,0 FPS** (13,88 ms) · Tempur Gig **81,1 FPS** (12,33 ms) | `preview/gig-tahap-4/terminal_fixer.png`, `ui_fixer.png`, `gig_bos.png` |

## Keputusan Opsional untuk Pagi Nanti (Tidak Menghambat Gameplay)

1. **Model 3D Musuh Geng:** saat ini memakai *cyber-mercenary* bersendi prosedural (dengan animasi ayun kaki/lengan). Jika Anda ingin musuh memakai model manusia GLB + rig Mixamo (seperti heroine), beri tahu apakah ingin mengunduh/menambahkan 1 model musuh CC0/Meshy.
2. **Skill Cyber Aktif (Fase Berikutnya):** di sesi `/grill-me` kita sepakati fokus gunplay + Dash dulu. Jika *vertical slice* Tahap 1–4 ini sudah terasa seru, langkah lanjutan yang paling menarik adalah menambah **1 Skill Cyber Aktif** (mis. *Overclock Slow-Mo* / *Quickhack EMP Area* dengan tombol `Q`) + lebih banyak lokasi Gig sampai Alun-alun.
3. **Commit Perubahan:** seluruh pekerjaan Tahap 1–4 masih ada di working tree lokal tanpa commit/push. Silakan coba mainkan dulu; jika sudah cocok, Anda bisa commit dengan pesan saran di chat.
