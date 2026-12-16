shader_type spatial;
// Bodi kendaraan (Angkot, Mobil, Motor) local-space:
// variasi cat metalik, livery strip angkot Bandung, garis panel pintu & trim,
// road grime di bagian bawah bodi, micro-normal halus, dan clearcoat basah hujan.
uniform vec4 warna_bodi : source_color = vec4(0.12, 0.45, 0.36, 1.0);
uniform vec4 warna_livery : source_color = vec4(0.92, 0.86, 0.64, 1.0);
uniform sampler2D peta_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float logam = 0.50;
uniform float kasar = 0.20;
uniform float livery_angkot = 0.0;

varying vec3 lpos;
varying vec3 lnorm;

void vertex() {
	lpos = VERTEX;
	lnorm = normalize(NORMAL);
}

void fragment() {
	vec3 an = abs(lnorm);
	vec2 uv_dom = (an.y >= an.x && an.y >= an.z) ? lpos.xz : ((an.x >= an.z) ? lpos.zy : lpos.xy);
	float makro = texture(peta_detail, uv_dom / 1.8).r;
	float mikro = texture(peta_detail, uv_dom / 0.28 + vec2(0.23, 0.67)).r;

	float var_cat = mix(0.92, 1.08, 0.55 * makro + 0.45 * mikro);
	vec3 col = warna_bodi.rgb * var_cat;

	// Livery strip angkot Bandung di sisi samping & belakang bodi
	if (livery_angkot > 0.5 && an.y < 0.5) {
		float strip_utama = smoothstep(0.675, 0.682, lpos.y) * (1.0 - smoothstep(0.758, 0.765, lpos.y));
		float garis_bawah = smoothstep(0.648, 0.652, lpos.y) * (1.0 - smoothstep(0.673, 0.677, lpos.y));
		float garis_atas = smoothstep(0.763, 0.767, lpos.y) * (1.0 - smoothstep(0.783, 0.787, lpos.y));
		col = mix(col, warna_livery.rgb * var_cat, strip_utama * 0.92);
		col = mix(col, warna_bodi.rgb * 0.38, clamp(garis_bawah + garis_atas, 0.0, 1.0) * 0.85);
	}

	// Garis panel pintu & trim pada sisi samping
	float celah = 0.0;
	if (an.x > 0.65) {
		float p1 = 1.0 - smoothstep(0.004, 0.011, abs(lpos.z - 0.42));
		float p2 = 1.0 - smoothstep(0.004, 0.011, abs(lpos.z + 0.52));
		float p3 = 1.0 - smoothstep(0.004, 0.011, abs(lpos.z - 1.25));
		float trim = 1.0 - smoothstep(0.003, 0.008, abs(lpos.y - 0.48));
		celah = clamp(max(max(p1, p2), max(p3, trim)), 0.0, 1.0);
		col *= mix(1.0, 0.56, celah);
	}

	// Cipratan jalan basah (road grime) di bagian bawah bodi
	float grime = (1.0 - smoothstep(0.36, 0.64, lpos.y)) * smoothstep(0.32, 0.74, makro);
	col = mix(col, vec3(0.06, 0.065, 0.075), grime * 0.52);

	ALBEDO = col;
	METALLIC = logam * (1.0 - grime * 0.5);
	ROUGHNESS = clamp(mix(kasar, 0.58, max(grime * 0.85, celah * 0.7)), 0.14, 0.85);
	SPECULAR = 0.85;
	CLEARCOAT = mix(0.92, 0.35, grime);
	CLEARCOAT_ROUGHNESS = mix(0.08, 0.28, grime);

	float bx = texture(peta_detail, uv_dom / 0.28 + vec2(0.265, 0.67)).r;
	float by = texture(peta_detail, uv_dom / 0.28 + vec2(0.23, 0.705)).r;
	vec3 n_shift = (an.y >= an.x && an.y >= an.z) ? vec3(mikro - bx, 0.0, mikro - by)
		: ((an.x >= an.z) ? vec3(0.0, mikro - by, mikro - bx) : vec3(mikro - bx, mikro - by, 0.0));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * (n_shift * 0.22)));
}
