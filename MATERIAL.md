# Material Gang Braga

Empat set tekstur 1K disimpan di `res://textures/`. Setiap set menggunakan tiga JPG asli, yaitu Diffuse untuk warna, nor_gl untuk normal OpenGL, dan Rough untuk kekasaran. Mipmap diaktifkan untuk menjaga detail halus tetap stabil saat kamera bergerak. Game bisa berjalan tanpa mengambil aset dari internet.

| Resource | Pemakaian | Sumber CC0 |
|---|---|---|
| material/Aspal.tres | Jalur tengah gang. Masker genangan dibuat oleh shader. | [Asphalt 02](https://polyhaven.com/a/asphalt_02) |
| material/Bata.tres | Fasad dengan bata dan nat yang sudah lapuk. | [Brick Wall 001](https://polyhaven.com/a/brick_wall_001) |
| material/Beton.tres | Fasad berselang, kaki tembok, dan tepi jalan. | [Concrete Wall 001](https://polyhaven.com/a/concrete_wall_001) |
| material/Logam.tres | Pipa, penutup toko dan daun gerbang dengan bekas karat. | [Rusty Metal 06](https://polyhaven.com/a/rusty_metal_06) |
| material/Neon.tres | Material dasar emissive. Scene membuat variasi warna dan daya untuk papan serta lampu. | Dibuat di Godot tanpa gambar eksternal. |

[Sumber lisensi Poly Haven](https://polyhaven.com/license) dan [ringkasan CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). Lisensi sumber berlaku untuk tekstur. Warna pencahayaan, penyetelan material, dan masker genangan dibuat di proyek.

## Mengatur genangan

Buka `material/Aspal.tres` di Inspector. Pada Shader Parameters, **Genangan** mengatur luas area berair. **Kekasaran Air** mengaburkan pantulan saat dinaikkan. **Riak** menambah variasi kecil pada arah pantulan. **Ukuran Meter** mengatur panjang satu pengulangan foto aspal.

**WorldEnvironment → Environment → SSR** memantulkan neon yang terlihat kamera. Tiga ReflectionProbe di bawah **Pantulan** memberi pantulan perkiraan ketika sumber berada di luar layar. Setiap probe memakai box projection dan memperbarui tangkapannya sekali. Kurir ada pada render layer terpisah agar tidak tertinggal di tangkapan statis.

Jalankan game lalu berjalan melewati gerobak. Lihat jalan sambil memutar kamera perlahan. Untuk membandingkan kontribusi SSR, matikan dan hidupkan SSR pada Environment saat posisi kamera tetap. Kilau dari lampu dan probe tetap terlihat saat SSR dimatikan.

Pada salinan proyek baru tanpa cache impor, jalankan Godot dengan `--headless --path "lokasi proyek" --import` sekali sebelum menjalankan game lewat command line.

## Gedung latar dan kabut simpang

`material/fasad_jauh.gdshader` (fasad gedung latar, jendela prosedural) dan `material/kabut_simpang.gdshader` (FogVolume simpang) tidak memakai tekstur. Cara menyetelnya ada di PENCAHAYAAN.md, bagian "Gedung latar dan kabut simpang".

## Detail gang (tahap 2)

`detail_gang.gd` menaruh benda kecil di gang lewat kode: meteran listrik, AC, poster, stiker, tempat sampah, peti, pot, kabel menjuntai, dan satu motor. Tidak ada tekstur atau aset luar.

| Resource | Pemakaian | Sumber |
|---|---|---|
| material/benda.gdshader | Benda berulang (MultiMesh) dan kabel. Warna diambil dari instance color atau vertex color, lalu dikonversi sRGB ke linear. Uniform `nyala` memberi emisi (dipakai LED kecil, tanpa node lampu). `kasar` mengatur roughness. | Dibuat di proyek. |
| material/poster.gdshader | Poster dan stiker prosedural pada QuadMesh MultiMesh. `INSTANCE_CUSTOM.x` memilih layout (0 acara, 1 garis, 2 "dicari" dengan sobekan nomor, 3 stiker bulat), `.y` seed variasi, `.z` warna kertas. Instance color menjadi warna aksen. Judul poster memakai Label3D. | Dibuat di proyek. Semua judul fiktif, bukan merek nyata. |

Variasi memakai RandomNumberGenerator dengan seed tetap per toko, jadi hasil di editor sama dengan di game. Untuk mengganti judul poster, ubah daftar `JUDUL` di `detail_gang.gd`. Motor (plat fiktif "D 2077 BRG") dibangun dengan Kit di depan toko 3.
