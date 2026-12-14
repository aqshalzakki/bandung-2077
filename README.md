# Bandung 2077

> **Status: masih dalam pengerjaan (work in progress), belum jadi.**
> Ini prototipe yang belum bisa disebut game utuh: belum ada misi, NPC, menu, suara,
> atau layar kredit. Isi dan struktur project masih sering berubah.

Game 3D third-person bernuansa cyberpunk yang berlatar Bandung tahun 2077. Kota
lama bergaya art deco kini ditumpuki neon, kabel, dan hujan. Kamu berperan sebagai
kurir yang menyusuri gang dan jalan di sekitar Braga.

## Yang sudah bisa dicoba

- **Gang Braga:** neon, rolling door, gerobak batagor, aspal basah, hujan dan uap,
  serta detail kecil seperti kabel, poster, AC, dan motor.
- **Peta putaran:** dari gang ke Simpang Cikapundung, lalu Jalan Braga, lalu gang
  kedua, dan kembali lewat gerbang BANDUNG. Area dibatasi barikade dan pagar proyek.
- **Jalan Braga:** deretan gedung art deco dengan etalase toko, trotoar, dan lampu
  jalan klasik. Satu gedung contoh (Gedung Merapi) sudah "hidup": ruang di balik
  jendela dan etalase, manekin, neon yang berkedip, kipas AC berputar, uap, dan balkon.
- **Karakter heroine:** animasi diam, jalan, lari, dan lompat.
- **Preset grafis:** Rendah, Sedang, Tinggi. Target minimal 60 FPS di preset Sedang.

## Rencana berikutnya

- Menghidupkan semua gedung Jalan Braga, gang kedua, dan ujung jalan.
- Menambah nuansa cyberpunk: hologram, kabel, papan neon.
- Suara ambient: hujan, radio, warung, langkah kaki.
- NPC dan misi antar paket.

Rincian status dan rencana ada di [AGENTS.md](AGENTS.md).

## Menjalankan

1. Pasang [Godot 4.8](https://godotengine.org/) (renderer Forward+).
2. Buka folder ini di Godot, lalu tekan **F5**. Scene utamanya `Braga.tscn`.
3. Pada salinan baru yang belum punya folder `.godot/`, impor dulu:
   `godot --headless --path . --import`

Game bisa berjalan tanpa internet.

## Kontrol

| Tombol | Fungsi |
|---|---|
| WASD | Jalan |
| Shift | Lari |
| Spasi | Lompat |
| Mouse | Kamera |
| R | Kembali ke titik awal |
| H | Hujan nyala/mati |
| F3 | Ganti preset grafis |
| Esc | Lepas kursor |

## Struktur singkat

- `Braga.tscn`, `gang.gd`: scene utama dan gang pertama.
- `komponen/`: scene yang bisa dipakai ulang (toko, gedung art deco, etalase, lampu, dan lainnya).
- `peta/`: chunk peta (simpang, Jalan Braga, gang kedua).
- `kurir.gd`: karakter pemain dan kamera.
- `material/`, `textures/`: shader dan tekstur.
- `preview/`: screenshot progres.

## Aset dan lisensi

- Tekstur: Poly Haven (CC0).
- Model heroine: dibuat dengan Meshy (CC BY 4.0). Atribusi wajib saat dirilis.
- Rig dan animasi: Mixamo (Adobe). File FBX mentah tidak disertakan.
- Geometri kota, shader, dan nama toko/gedung dibuat di proyek ini, dan semua namanya fiktif.

Sumber dan lisensi lengkap ada di [MATERIAL.md](MATERIAL.md).
