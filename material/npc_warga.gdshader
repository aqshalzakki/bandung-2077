shader_type spatial;
// Material NPC warga & payung MultiMesh (local-space dominant-axis):
// tenunan kain halus, efek lembap hujan di bahu/atas, micro-normal, rim light,
// serta clearcoat waterproof & rusuk payung bila adalah_payung > 0.5.
uniform sampler2D peta_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float adalah_payung = 0.0;
uniform float kasar = 0.76;
// 0 badan, 1 kepala, 2 lengan, 3 kaki (lengan & kaki: 2 instance per orang).
uniform int bagian = 0;

varying vec3 lpos;
varying vec3 lnorm;
varying flat float orang;

void vertex() {
	lpos = VERTEX;
	lnorm = normalize(NORMAL);
	orang = float(bagian >= 2 ? INSTANCE_ID / 2 : INSTANCE_ID);
}

float acak(float n, float k) {
	return fract(sin(n * 12.9898 + k * 78.233) * 43758.5453);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 an = abs(lnorm);
	vec2 uv_dom = (an.y >= an.x && an.y >= an.z) ? lpos.xz : ((an.x >= an.z) ? lpos.zy : lpos.xy);
	float makro = texture(peta_detail, uv_dom / 0.65).r;
	float mikro = texture(peta_detail, uv_dom / 0.14 + vec2(0.19, 0.53)).r;

	float tenun = mix(0.88, 1.10, 0.55 * makro + 0.45 * mikro);
	float atas = smoothstep(0.38, 0.85, lnorm.y);
	vec3 col = c * tenun * mix(1.0, 0.88, atas * 0.65);
	float r1 = acak(orang, 1.0);
	float r2 = acak(orang, 2.0);
	float tambah_kasar = 0.0;
	if (adalah_payung < 0.5) {
		if (bagian == 1) {
			// Kepala (y 1,485..1,712, wajah ke +z): rambut / jilbab + bayangan rongga mata & alis.
			float hy = (lpos.y - 1.485) / 0.227;
			vec3 rambut = mix(vec3(0.018, 0.014, 0.012), vec3(0.09, 0.055, 0.035), r2);
			float jilbab = step(0.8, r1);
			// Garis rambut lembut: dahi bergelombang (~0,74), sisi turun (~0,5), belakang sampai tengkuk (~0,3).
			float garis = 0.74 - 0.03 * cos(lpos.x * 70.0 + r2 * 6.0);
			garis = mix(garis, 0.5, smoothstep(0.06, 0.088, abs(lpos.x)));
			garis = mix(garis, 0.3, smoothstep(0.0, -0.04, lpos.z));
			float m_rambut = smoothstep(garis - 0.025, garis + 0.025, hy);
			float wajah = step(0.035, lpos.z) * step(0.2, hy) * step(hy, 0.78) * step(abs(lpos.x), 0.068);
			float m_jilbab = jilbab * (1.0 - wajah);
			vec3 kain = vec3(0.5) + 0.35 * cos(6.2831 * (r2 + vec3(0.0, 0.33, 0.67)));
			col = mix(col, rambut, m_rambut * (1.0 - jilbab));
			col = mix(col, kain * kain * 0.7, m_jilbab);
			float mata = (1.0 - smoothstep(0.012, 0.024, length(vec2(abs(lpos.x) - 0.038, (hy - 0.55) * 0.227))));
			float depan = step(0.07, lpos.z) * (1.0 - m_jilbab) * (1.0 - m_rambut);
			col *= 1.0 - mata * 0.3 * depan;  // bayangan rongga mata lembut (titik mata sudah ada di model)
		} else if (bagian == 0) {
			// Badan (y 0,825..1,5, depan +z): kerah, keliman, ritsleting jaket, pita hoodie.
			float by = (lpos.y - 0.825) / 0.675;
			col *= 1.0 - step(0.92, by) * 0.3 - step(by, 0.07) * 0.22;
			float zip = step(0.08, lpos.z) * (1.0 - step(0.007, abs(lpos.x))) * step(r1, 0.6) * step(0.08, by) * step(by, 0.92);
			col = mix(col, vec3(0.55, 0.56, 0.58), zip);
			float pita = step(0.6, r1) * step(r1, 0.8) * step(0.5, by) * step(by, 0.58);
			col = mix(col, mix(col, vec3(0.85), 0.55), pita);
		} else if (bagian == 2) {
			// Lengan (y -0,465..0,025): telapak tangan warna kulit + manset.
			vec3 kulit_palet[5] = vec3[](vec3(0.84, 0.66, 0.55), vec3(0.71, 0.53, 0.42), vec3(0.88, 0.72, 0.61), vec3(0.78, 0.59, 0.48), vec3(0.66, 0.47, 0.37));
			vec3 kulit = pow(kulit_palet[int(mod(orang, 5.0))], vec3(2.2));
			float tangan = 1.0 - step(-0.38, lpos.y);
			col = mix(col, kulit, tangan);
			col *= 1.0 - step(-0.38, lpos.y) * step(lpos.y, -0.34) * 0.3;
			tambah_kasar = tangan * -0.2;
		} else if (bagian == 3) {
			// Kaki (y -0,872..0,02): sepatu gelap, sebagian sneakers bersol putih.
			float sepatu = 1.0 - step(-0.78, lpos.y);
			vec3 w_sepatu = mix(vec3(0.02, 0.02, 0.022), vec3(0.16, 0.1, 0.06), step(0.7, r2));
			col = mix(col, w_sepatu, sepatu);
			float sol = (1.0 - step(-0.845, lpos.y)) * step(0.5, r1);
			col = mix(col, vec3(0.75, 0.74, 0.7), sol);
			tambah_kasar = sepatu * -0.25;
		}
	}

	float bx = texture(peta_detail, uv_dom / 0.14 + vec2(0.225, 0.53)).r;
	float by = texture(peta_detail, uv_dom / 0.14 + vec2(0.19, 0.565)).r;
	vec3 n_shift = (an.y >= an.x && an.y >= an.z) ? vec3(mikro - bx, 0.0, mikro - by)
		: ((an.x >= an.z) ? vec3(0.0, mikro - by, mikro - bx) : vec3(mikro - bx, mikro - by, 0.0));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * (n_shift * 0.20)));

	if (adalah_payung > 0.5) {
		if (lpos.y > 0.44) {
			float sudut = atan(lpos.z, lpos.x);
			float rusuk = smoothstep(0.92, 0.99, abs(cos(sudut * 8.0)));
			col *= mix(1.0, 0.72, rusuk * 0.75);
		}
		ALBEDO = col;
		ROUGHNESS = 0.22;
		METALLIC = 0.06;
		SPECULAR = 0.85;
		CLEARCOAT = 0.88;
		CLEARCOAT_ROUGHNESS = 0.10;
		RIM = 0.55;
		RIM_TINT = 0.52;
	} else {
		ALBEDO = col;
		ROUGHNESS = clamp(mix(kasar, 0.46, atas * 0.55) + tambah_kasar, 0.3, 0.88);
		METALLIC = 0.04;
		SPECULAR = mix(0.38, 0.62, atas);
		RIM = 0.50;
		RIM_TINT = 0.52;
	}
}
