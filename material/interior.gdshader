shader_type spatial;
// Interior mapping: ruang palsu di balik jendela/etalase, dihitung per piksel
// (tanpa tekstur, tanpa lampu). Cahaya ruang = EMISSION. Muka depan kotak
// (normal lokal +z) menjadi kaca; sisi lain jadi kusen gelap.
// Data ruang: x jenis (0 warung, 1 buku, 2 apotek, 3 roti, 4 kamar, 5 butik,
// 6 penukaran, 7 loket, 8 implan, 9 chip, 10 galeri, 11 kopi, 12 bank),
// y seed 0..1, z nyala 0..1 (0 = gelap), w orang lewat (> 0.5).
// MultiMesh: INSTANCE_CUSTOM dan instance color. MeshInstance: instance uniform.
// Mesh harus BoxMesh satuan (1 m) yang diskalakan; ukuran kaca dibaca dari skala.
render_mode cull_back;

uniform bool dari_multimesh = true;
instance uniform vec4 info_ruang = vec4(4.0, 0.5, 1.0, 0.0);
instance uniform vec4 warna_cahaya : source_color = vec4(1.0, 0.82, 0.6, 1.0);
uniform float kedalaman = 3.2;
uniform float terang = 0.95;
uniform float tinggi_ambang = 0.85; // jarak lantai ruang di bawah tepi bawah kaca

varying vec3 p_lokal;
varying vec3 kam_lokal;
varying vec3 ukuran;
varying vec4 info;
varying vec3 tint;
varying float muka;

float acak(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	vec3 s = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	ukuran = s;
	p_lokal = VERTEX * s;
	kam_lokal = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz * s;
	info = dari_multimesh ? INSTANCE_CUSTOM : info_ruang;
	tint = dari_multimesh ? COLOR.rgb : warna_cahaya.rgb;
	muka = step(0.5, NORMAL.z);
}

// Rak berisi barang: baris setinggi `baris`, barang selebar `lebar`.
vec3 rak(vec2 uv, float baris, float lebar, vec3 kayu, float seed, float ragam, bool roti) {
	float y = fract(uv.y / baris);
	if (y < 0.09) return kayu;
	vec2 sel = vec2(floor(uv.x / lebar), floor(uv.y / baris));
	float h = acak(sel + seed * 17.0);
	float isi = 0.35 + 0.6 * acak(sel.yx + seed * 3.1);
	if (y > isi || h < 0.12) return kayu * 0.45;
	vec3 c = vec3(acak(sel + 1.3), acak(sel + 2.7), acak(sel + 4.1));
	if (roti) c = mix(vec3(0.5, 0.28, 0.12), vec3(0.92, 0.68, 0.38), acak(sel + 5.7));
	return mix(vec3(0.55, 0.5, 0.45), c, ragam) * (0.65 + 0.35 * h);
}

void fragment() {
	if (muka < 0.5) {
		ALBEDO = vec3(0.025);
		ROUGHNESS = 0.7;
	} else {
		vec3 p = p_lokal;
		vec3 d = normalize(p - kam_lokal);
		vec3 setengah = ukuran * 0.5;
		float jenis = floor(info.x + 0.5);
		float seed = info.y;
		float nyala = info.z;
		// Ruang: lebih lebar dan tinggi dari kaca.
		float sx = setengah.x;
		float sy = setengah.y;
		float depan = setengah.z;
		float W = max(sx + 0.6, 1.5);
		float lantai = -sy - tinggi_ambang;
		float plafon = sy + 0.45;
		float belakang = depan - kedalaman;
		float tz = (belakang - p.z) / min(d.z, -1e-4);
		float tx = ((d.x > 0.0 ? W : -W) - p.x) / (abs(d.x) < 1e-4 ? 1e-4 : d.x);
		float ty = ((d.y > 0.0 ? plafon : lantai) - p.y) / (abs(d.y) < 1e-4 ? 1e-4 : d.y);
		float t = min(tz, min(tx, ty));
		vec3 h = p + d * t;
		float dalam = depan - h.z;
		vec3 dinding;
		vec3 kayu = vec3(0.35, 0.22, 0.13);
		if (jenis < 0.5) dinding = vec3(0.75, 0.62, 0.32);       // warung
		else if (jenis < 1.5) dinding = vec3(0.45, 0.3, 0.2);    // buku
		else if (jenis < 2.5) dinding = vec3(0.85, 0.9, 0.86);   // apotek
		else if (jenis < 3.5) dinding = vec3(0.85, 0.7, 0.5);    // roti
		else if (jenis < 4.5) dinding = mix(vec3(0.7, 0.55, 0.6), vec3(0.5, 0.65, 0.7), seed); // kamar
		else if (jenis < 5.5) dinding = vec3(0.7, 0.66, 0.62);   // butik
		else if (jenis < 7.5) dinding = mix(vec3(0.38, 0.60, 0.57), vec3(0.55, 0.38, 0.31), jenis - 6.0); // loket
		else if (jenis < 9.5) dinding = vec3(0.30, 0.34, 0.47);  // elektronik
		else if (jenis < 10.5) dinding = vec3(0.68, 0.59, 0.48);  // galeri
		else if (jenis < 11.5) dinding = vec3(0.62, 0.43, 0.27);  // kopi
		else dinding = vec3(0.46, 0.56, 0.69);                   // bank
		vec3 c = dinding;
		float y_l = h.y - lantai;
		if (t == ty && d.y < 0.0) {
			// Lantai: papan kayu atau ubin.
			vec2 uv = vec2(h.x, dalam);
			c = (jenis > 3.5 && jenis < 4.5) ? kayu * (0.8 + 0.2 * step(0.5, fract(uv.x * 3.0))) :
				vec3(0.5) * (0.75 + 0.25 * step(0.5, fract(uv.x * 2.0) + fract(uv.y * 2.0) - 0.5 * step(1.0, fract(uv.x * 2.0) + fract(uv.y * 2.0))));
			if (jenis > 3.5 && jenis < 4.5 && dalam > kedalaman - 2.1 && abs(h.x - (seed - 0.5)) < 0.8)
				c = mix(vec3(0.75, 0.75, 0.8), vec3(0.6, 0.3, 0.35), seed); // kasur
		} else if (t == ty) {
			// Plafon dengan lampu.
			float l = length(vec2(h.x, dalam - kedalaman * 0.45));
			c = dinding * 0.75 + vec3(0.9) * smoothstep(0.3, 0.0, l);
		} else {
			vec2 uv = (t == tz) ? vec2(h.x, y_l) : vec2(dalam * sign(h.x), y_l);
			bool belakang_kena = t == tz;
			if (jenis < 0.5 || jenis > 1.5 && jenis < 3.5) {
				// Warung, apotek, roti: rak di dinding, meja di dinding belakang.
				if (y_l > 0.9 && y_l < 2.3) c = rak(uv + seed, jenis < 0.5 ? 0.38 : 0.45, jenis < 0.5 ? 0.13 : 0.2, kayu, seed, jenis > 1.5 && jenis < 2.5 ? 0.25 : 0.9, jenis > 2.5);
				if (belakang_kena && y_l < 0.95) c = jenis > 1.5 && jenis < 2.5 ? vec3(0.9) : kayu * 0.8;
				if (jenis > 1.5 && jenis < 2.5 && belakang_kena) {
					vec2 q = abs(vec2(h.x, y_l - 2.6));
					if ((q.x < 0.07 && q.y < 0.22) || (q.x < 0.22 && q.y < 0.07)) c = vec3(0.1, 1.6, 0.4); // salib hijau
				}
			} else if (jenis < 1.5) {
				c = rak(uv + seed, 0.34, 0.045, kayu, seed, 0.7, false); // buku penuh
			} else if (jenis < 4.5) {
				if (belakang_kena && abs(h.x + 0.6 - seed) < 0.35 && abs(y_l - 1.6) < 0.25) c = vec3(0.2, 0.4, 0.6) * (1.0 + seed); // bingkai foto
				if (!belakang_kena && dalam > 0.6 && dalam < 1.5 && y_l < 2.0) c = kayu * 0.9; // lemari
			} else if (jenis < 5.5) {
				// Butik: gantungan baju.
				if (y_l > 0.6 && y_l < 1.9 && abs(fract(uv.x * 4.0) - 0.5) < 0.35)
					c = vec3(acak(vec2(floor(uv.x * 4.0), 1.0)), acak(vec2(floor(uv.x * 4.0), 2.0)), acak(vec2(floor(uv.x * 4.0), 3.0)));
			} else if (jenis < 7.5 || jenis > 11.5) {
				float bilah = step(0.88, fract(uv.x * 3.5));
				c *= mix(1.0, 0.63, max(bilah, step(y_l, 1.05)));
			} else if (jenis < 9.5) {
				if (y_l > 0.8 && y_l < 2.05) c = rak(uv, 0.4, 0.28, vec3(0.14, 0.16, 0.22), seed, 0.48, false);
			} else if (jenis > 10.5) {
				if (y_l > 1.2 && y_l < 2.15) c = rak(uv, 0.41, 0.26, kayu, seed, 0.35, true);
			} else if (belakang_kena && y_l > 1.2 && y_l < 2.25 && abs(fract(uv.x * 0.95) - 0.5) < 0.31) {
				c = mix(vec3(0.20, 0.32, 0.48), vec3(0.60, 0.35, 0.30), acak(vec2(floor(uv.x * 0.95), seed)));
			}
		}
		// Cahaya ruang: lampu plafon, makin redup ke dalam dan ke sudut. Tiap bidang
		// diberi terang berbeda (belakang > samping > lantai) supaya kedalaman terbaca.
		float bidang = t == tz ? 1.0 : (t == tx ? 0.72 : (d.y < 0.0 ? 0.62 : 0.85));
		float cahaya = bidang * (0.5 + 0.5 * smoothstep(3.0, 0.0, length(vec2(h.x, y_l - 2.2))));
		cahaya *= mix(1.0, 0.6, clamp(dalam / kedalaman, 0.0, 1.0));
		// Orang lewat: siluet bergerak di kedalaman 1.3 m.
		if (info.w > 1.5) {
			// Dua siluet di bidang berbeda dan muka meja bar terakota.
			float tbar = (depan - 1.4 - p.z) / min(d.z, -1e-4);
			vec3 bar = p + d * tbar;
			float ybar = bar.y - lantai;
			bool meja = tbar > 0.0 && tbar < t && abs(bar.x) < W * 0.73 && ybar > 0.0 && ybar < 1.02;
			if (meja) {
				float ubin = step(0.95, fract(bar.x * 6.0)) + step(0.94, fract(ybar * 8.0));
				c = ybar > 0.94 ? vec3(0.55, 0.32, 0.18) : vec3(0.67, 0.25, 0.13) * (1.0 - 0.35 * min(ubin, 1.0));
			}
			for (int i = 0; i < 2; i++) {
				float orang = float(i);
				float to = (depan - mix(1.95, 0.82, orang) - p.z) / min(d.z, -1e-4);
				if (to <= 0.0 || to >= t || (meja && to > tbar)) continue;
				vec3 o = p + d * to;
				float oy = o.y - lantai;
				float ox = o.x - mix(-0.29, 0.46, orang) * W + 0.08 * sin(TIME * 0.8 + orang);
				float atas = mix(1.48, 1.14, orang);
				if (abs(ox) < 0.19 && oy > atas - 0.56 && oy < atas) c = mix(vec3(0.09, 0.25, 0.23), vec3(0.26, 0.11, 0.25), orang);
				if (length(vec2(ox, oy - atas - 0.13)) < 0.12) c = vec3(0.59, 0.35, 0.24);
			}
		} else if (info.w > 0.5) {
			float ts = (depan - 1.3 - p.z) / min(d.z, -1e-4);
			if (ts < t) {
				vec3 hs = p + d * ts;
				float jalur = W * 2.0 + 5.0;
				float arah = seed > 0.5 ? 1.0 : -1.0;
				float cx = mod(TIME * 0.55 * arah + seed * 37.0, jalur) - W - 2.5;
				float ys = hs.y - lantai;
				vec2 b = vec2(hs.x - cx, ys);
				float langkah = sin(TIME * 5.0 + seed * 6.0) * 0.04;
				bool badan = abs(b.x + langkah * step(ys, 0.8)) < 0.17 - 0.04 * step(ys, 0.85) && ys < 1.45 && ys > 0.0;
				bool kepala = length(b - vec2(0.0, 1.6)) < 0.12;
				if (badan || kepala) { c = vec3(0.02); cahaya = 0.2; }
			}
		}
		// Gorden di kamar: menutup sebagian kaca, tembus cahaya.
		if (jenis > 3.5 && jenis < 4.5 && abs(p.x) > sx * (0.35 + 0.4 * seed)) {
			c = mix(vec3(0.9, 0.75, 0.6), vec3(0.6, 0.75, 0.9), seed) * 0.8;
			cahaya = 0.7;
		}
		vec3 nyala_warna = c * tint * cahaya * terang;
		// Ruang gelap: sisa cahaya bulan, kadang layar TV berkedip.
		float tv = step(0.82, seed) * (0.6 + 0.4 * sin(TIME * 9.0 + seed * 40.0) * sin(TIME * 3.3));
		vec3 gelap = c * vec3(0.05, 0.06, 0.09) + vec3(0.1, 0.18, 0.35) * tv * 0.35;
		EMISSION = mix(gelap, nyala_warna, nyala);
		ALBEDO = vec3(0.01);
		ROUGHNESS = 0.05;
		SPECULAR = 0.7;
	}
}
