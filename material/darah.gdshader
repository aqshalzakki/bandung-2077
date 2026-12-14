shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled;

instance uniform float pudar = 1.0;
instance uniform float benih = 0.0;

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(p);
	float a = atan(p.y, p.x);

	float gelombang = (sin(a * 3.0 + benih * 6.2831) * 0.12
		+ cos(a * 5.0 - benih * 11.3) * 0.08
		+ sin(a * 9.0 + benih * 4.1) * 0.04) * 0.75;
	float batas = 0.38 + gelombang;
	float pool = 1.0 - smoothstep(batas - 0.045, batas + 0.025, r);

	float tetes = 0.0;
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		float ang = benih * 6.2831 + fi * 1.5708 + sin(benih * 17.0 + fi * 2.3) * 0.45;
		float rad = 0.48 + 0.20 * fract(sin((benih + fi * 0.19) * 43.7) * 19.3);
		vec2 pusat = vec2(cos(ang), sin(ang)) * rad;
		float ukuran = 0.032 + 0.028 * fract(cos((benih + fi * 0.31) * 29.1) * 13.7);
		float d = length(p - pusat);
		tetes = max(tetes, 1.0 - smoothstep(ukuran - 0.012, ukuran + 0.010, d));
	}

	float mask = clamp(pool + tetes, 0.0, 1.0);
	if (mask < 0.01) {
		discard;
	}

	vec3 warna_inti = vec3(0.16, 0.005, 0.010);
	vec3 warna_tepi = vec3(0.36, 0.016, 0.025);
	ALBEDO = mix(warna_tepi, warna_inti, smoothstep(0.60, 0.05, r));
	EMISSION = vec3(0.018, 0.001, 0.002) * mask * pudar;
	ROUGHNESS = 0.07;
	SPECULAR = 0.90;
	METALLIC = 0.04;
	ALPHA = mask * pudar * 0.78;
}
