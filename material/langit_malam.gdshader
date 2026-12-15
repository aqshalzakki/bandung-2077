shader_type sky;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 3; i++) {
		v += a * noise(p);
		p = p * 2.04 + vec2(13.7, 7.3);
		a *= 0.5;
	}
	return v;
}

void sky() {
	vec3 dir = normalize(EYEDIR);
	float elev = clamp(dir.y, 0.0, 1.0);

	// Gradien langit malam Bandung: zenith biru gelap pekat -> horizon berpendar cahaya kota
	vec3 zenith = vec3(0.012, 0.022, 0.055);
	vec3 mid = vec3(0.032, 0.058, 0.135);
	vec3 horizon = mix(vec3(0.085, 0.058, 0.155), vec3(0.045, 0.105, 0.175), 0.5 + 0.5 * sin(dir.x * 2.2 + dir.z * 1.5));
	vec3 col = mix(horizon, mid, smoothstep(0.0, 0.24, elev));
	col = mix(col, zenith, smoothstep(0.18, 0.72, elev));

	// Awan hujan malam berlapis yang bergerak pelan, hanya dihitung pada pass layar (bukan cubemap)
	if (!AT_CUBEMAP_PASS && dir.y > 0.015) {
		vec2 uv = dir.xz / (dir.y + 0.22);
		float n1 = fbm(uv * 1.15 + vec2(TIME * 0.012, TIME * 0.006));
		float n2 = fbm(uv * 2.35 - vec2(TIME * 0.016, -TIME * 0.008));
		float awan = smoothstep(0.38, 0.78, n1 * 0.72 + n2 * 0.28);
		float pudar_horizon = smoothstep(0.015, 0.16, dir.y);
		vec3 bawah_awan = mix(vec3(0.12, 0.068, 0.185), vec3(0.058, 0.145, 0.205), n2);
		vec3 gelap_awan = vec3(0.016, 0.026, 0.060);
		vec3 warna_awan = mix(gelap_awan, bawah_awan, (1.0 - elev) * 0.85);
		col = mix(col, warna_awan, awan * pudar_horizon * 0.72);
	}

	// Pendar cahaya kota rendah dekat garis horizon (kabut neon Bandung 2077)
	float glow_kota = pow(1.0 - elev, 6.0);
	col += vec3(0.11, 0.05, 0.14) * glow_kota * 0.55;
	col += vec3(0.028, 0.095, 0.13) * glow_kota * (0.5 + 0.5 * cos(dir.z * 3.0)) * 0.40;

	// Gradasi sekitar Jalan Braga, hanya untuk langit yang dilihat kamera.
	// Probe dan cahaya ambient memakai langit bersama yang sama seperti sebelumnya.
	if (!AT_CUBEMAP_PASS) {
		float blok = (1.0 - smoothstep(4.6, 6.3, abs(POSITION.x - 18.0)))
			* smoothstep(-18.0, -12.0, POSITION.z) * (1.0 - smoothstep(27.0, 34.0, POSITION.z));
		vec3 malam = col * 0.18;
		vec3 bias = mix(vec3(0.045, 0.007, 0.082), vec3(0.004, 0.036, 0.058), smoothstep(-0.6, 0.7, dir.x));
		malam += bias * (0.18 + 0.82 * glow_kota);
		col = mix(col, malam, blok);
	}
	COLOR = col;
}
