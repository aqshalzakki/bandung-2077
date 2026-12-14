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

## Gedung latar dan kabut simpang

Gedung latar di persimpangan dibuat `city_blocks()` di `gang.gd` (tiga baris MultiMesh, depan gedung kira-kira di world z -28, -42 dan -56). Volumetric Fog environment hanya dihitung sejauh 36 m, jadi kepudaran baris jauh dibuat di shader, bukan di environment. Environment Malam Braga tidak perlu diubah untuk ini karena ikut menerangi gang.

**`material/fasad_jauh.gdshader`** (unshaded, tidak menerima lampu):

- `haze`: tiga anak tangga `smoothstep` per baris (0.25, 0.35, 0.35). Makin besar, makin rata warnanya ke warna kabut di `ALBEDO = mix(...)`. Ubah bobotnya untuk mengatur seberapa samar baris jauh.
- `siding`: warna dinding. Nilai sekarang (0.0045, 0.0075, 0.014) sengaja sangat gelap. Pada shader unshaded, angka kecil di sini langsung terlihat di layar.
- `side_light` menggelapkan sisi samping gedung, `street_glow` membuat bagian bawah gedung sedikit lebih terang daripada atap.
- Jendela menyala: ambang `step(0.62+0.3*haze, room)` (naikkan untuk lebih sedikit jendela), `glass` untuk warnanya, dan `(1.0-0.6*haze)` untuk meredupkan jendela di baris jauh.

**`material/kabut_simpang.gdshader`** (FogVolume 84×38×55 m di belakang simpang, dipasang di `junction()`):

- `near_bank` (kedalaman 22–34 m) tipis di depan baris pertama, `middle` (mulai 35 m) lebih pekat. `low` memusatkan kabut di dekat tanah.
- `DENSITY` 0.010 dan 0.030. Kepadatan ini ditambahkan ke Volumetric Fog environment, jadi naikkan pelan-pelan.
- `EMISSION` (0.016, 0.024, 0.042) membuat kabut bercahaya sendiri. Nilai besar membuat semua gedung tersapu biru yang sama, jadi jaga tetap kecil.
- Kabut dimulai di kedalaman 22 m, sedangkan gang berakhir di z -15, jadi interior gang tidak terkena.

## Cek keseimbangan

Mulai di gerobak, jalan ke tengah, lalu lihat kembali dari gerbang. Cek keterbacaan BATAGOR, detail nomor pintu, dan siluet kurir. Jika hanya pantulan yang silau, turunkan Specular lampu terdekat. Jika hanya halo terlalu besar, kurangi Glow Intensity. Jika bayangan terlalu gelap, coba Ambient Energy 0.16. Gunakan Exposure jika seluruh gambar perlu dikoreksi.
