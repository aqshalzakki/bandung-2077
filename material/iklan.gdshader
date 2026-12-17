shader_type spatial;
// Papan iklan raksasa kota (desain prosedural sendiri, tanpa merek): gradasi warna, blok "judul" tebal,
// lingkaran produk, garis pindai LED dan kedip halus. INSTANCE_CUSTOM: x = tata letak (0..2), y = seed, z = rona kedua.
render_mode cull_disabled;

varying vec4 info;

void vertex() {
	info = INSTANCE_CUSTOM;
}

float kotak(vec2 uv, vec2 a, vec2 b) {
	vec2 d = step(a, uv) * step(uv, b);
	return d.x * d.y;
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	vec3 a = COLOR.rgb;
	vec3 b = vec3(0.5) + 0.5 * cos(6.2831 * (info.z + vec3(0.0, 0.33, 0.67)));
	float layout = floor(info.x + 0.5);
	vec3 col = mix(a * a * 0.45, b * b * 0.35, uv.x * 0.7 + uv.y * 0.3);  // latar pekat & gelap, elemen yang menyala
	float s = info.y;
	if (layout < 0.5) {
		// Produk bulat + judul di kiri.
		float r = length((uv - vec2(0.7, 0.5)) * vec2(1.6, 1.0));
		col = mix(col, b * 1.4, 1.0 - smoothstep(0.26, 0.28, r));
		col = mix(col, vec3(1.0), (1.0 - smoothstep(0.08, 0.1, abs(r - 0.18))) * 0.25);
		col = mix(col, vec3(0.95), kotak(uv, vec2(0.06, 0.62), vec2(0.42, 0.78)));
		col = mix(col, a * 1.3, kotak(uv, vec2(0.06, 0.48), vec2(0.34, 0.55)));
		col = mix(col, vec3(0.9), kotak(uv, vec2(0.06, 0.2), vec2(0.2, 0.3)));
	} else if (layout < 1.5) {
		// Pita miring + blok teks besar.
		float pita = step(0.5, fract((uv.x + uv.y * 0.6) * 3.0 + s));
		col = mix(col, b * 0.9, pita * 0.35);
		col = mix(col, vec3(0.97), kotak(uv, vec2(0.08, 0.55), vec2(0.92, 0.82)));
		col = mix(col, a * 0.25, kotak(uv, vec2(0.12, 0.6), vec2(0.88, 0.77)) * step(0.5, fract(uv.x * 7.0 + s * 3.0)));
		col = mix(col, b * 1.3, kotak(uv, vec2(0.08, 0.15), vec2(0.5, 0.35)));
	} else {
		// Siluet wajah/figur abstrak + kolom teks vertikal.
		float r = length((uv - vec2(0.38, 0.42)) * vec2(1.2, 0.9));
		col = mix(col, vec3(0.05), 1.0 - smoothstep(0.24, 0.25, r));
		col = mix(col, b * 1.5, (1.0 - smoothstep(0.0, 0.03, abs(r - 0.25))) * 0.9);
		float kolom = kotak(uv, vec2(0.74, 0.1), vec2(0.9, 0.9)) * step(0.35, fract(uv.y * 9.0 + s * 5.0));
		col = mix(col, vec3(0.95), kolom);
	}
	// Bingkai, garis pindai LED, kedip halus.
	float tepi = 1.0 - kotak(uv, vec2(0.015), vec2(0.985));
	col = mix(col, b * 1.6, tepi);
	float pindai = 0.86 + 0.14 * step(0.5, fract(uv.y * 120.0));
	float kedip = 0.92 + 0.08 * sin(TIME * (2.0 + s * 3.0) + s * 40.0);
	ALBEDO = col * 0.08;
	ROUGHNESS = 0.35;
	SPECULAR = 0.6;
	EMISSION = col * 1.35 * pindai * kedip;
}
