# Pencahayaan Gang Braga

Buka Braga.tscn dengan Godot 4.8 Forward+. Ubah nilai di tab Local, simpan scene, lalu tekan F5. Perubahan di tab Remote hanya bertahan selama game berjalan.

## WorldEnvironment

Klik resource **Malam Braga** pada properti Environment. Angka berikut adalah setelan awal.

| Bagian Inspector | Nilai | Efek |
|---|---|---|
| Background | Color, #101D40 | Biru gelap di sela gedung. Warna latar tidak menentukan terang tembok karena sumber ambient diatur terpisah. |
| Ambient Light | Color #A2BAFF, Energy 0.13 | Memberi cahaya dingin pada area tanpa sorot langsung. Naikkan sedikit jika detail di bayangan hilang. |
| Tonemap | Filmic, Exposure 0.86, White 4 | Filmic memperhalus peralihan menuju putih. Exposure mengubah terang seluruh gambar. White menentukan tingkat terang yang dipetakan ke putih. |
| Glow | Intensity 0.48, HDR Threshold 1.15 | Intensity mengatur kuatnya halo. Threshold lebih tinggi membatasi halo ke sumber yang lebih terang. |
| SSAO | Radius 0.65, Intensity 1.25 | Menggelapkan celah dan pertemuan permukaan. Radius mengatur jangkauan dan Intensity mengatur kuatnya efek. |
| SSR | Aktif | Menampilkan pantulan dari bagian scene yang terlihat kamera pada permukaan mengilap. Pantulan bisa hilang di tepi layar. |
| Volumetric Fog | Density 0.009, Length 36 m | Density menambah kepekatan. Length mengatur jarak perhitungan kabut dari kamera. Fog biasa dimatikan. |
| Volumetric Fog | Albedo #BCD4FF, Ambient Inject 0.38 | Albedo mewarnai cahaya yang tersebar. Ambient Inject menentukan kontribusi cahaya ambient ke kabut. |
| Volumetric Fog | Anisotropy 0.2, Sky Affect 0.22 | Anisotropy positif menonjolkan hamburan saat melihat ke arah sumber. Sky Affect mengatur seberapa banyak kabut menutupi latar. |

## Lampu dan permukaan

Pilih satu atau beberapa anak node **Lampu**. Kopi dan Buku berwarna cyan, Cuci dan Mie magenta. GerobakEtalase menerangi makanan, GerobakDepan menerangi papan dan jalan. Ketiga lampu Isi membantu mempertahankan detail dan menghasilkan bayangan.

- **Light → Color / Energy** mengatur warna dan kekuatan sorot.
- **Omni → Range / Attenuation** mengatur radius dalam meter dan laju pelemahan cahaya terhadap jarak.
- **Light → Specular** mengatur kilau langsung pada permukaan basah dan logam. Nilai awal 0.24.
- **Light → Volumetric Fog Energy** mengatur seberapa kuat lampu menerangi kabut. Nilai awal 0.2 untuk lampu Isi dan 0.64 untuk lainnya.
- **Shadow → Enabled** mengaktifkan bayangan. Mengaktifkannya pada banyak lampu menambah beban GPU.

Pilih **GangBraga → Permukaan bercahaya**. Cyan, Magenta dan Hangat mengubah warna material bercahaya dan huruf dengan warna aksen yang sesuai. Emisi (0.85) mengatur terang material bercahaya di gang. Huruf dan kurir tidak ikut diredupkan. Untuk mengganti warna neon beserta sorotnya, ubah juga Color pada lampu terkait.

## Cek keseimbangan

Mulai di gerobak, jalan ke tengah, lalu lihat kembali dari gerbang. Cek keterbacaan BATAGOR, detail nomor pintu, dan siluet kurir. Jika hanya pantulan yang silau, turunkan Specular lampu terdekat. Jika hanya halo terlalu besar, kurangi Glow Intensity. Jika bayangan terlalu gelap, coba Ambient Energy 0.16. Gunakan Exposure jika seluruh gambar perlu dikoreksi.
