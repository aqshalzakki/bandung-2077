shader_type fog;

void fog() {
	vec3 p = abs(UVW * 2.0 - 1.0);
	float batas = (1.0 - smoothstep(0.65, 1.0, p.x))
		* (1.0 - smoothstep(0.66, 1.0, p.z)) * (1.0 - smoothstep(0.72, 1.0, p.y));
	float gradasi = smoothstep(0.18, 0.82, UVW.x);
	float rendah = 1.0 - smoothstep(0.14, 0.73, UVW.y);
	vec3 warna = mix(vec3(0.39, 0.075, 0.62), vec3(0.056, 0.41, 0.55), gradasi);
	DENSITY = batas * mix(0.023, 0.085, rendah);
	ALBEDO = warna;
	EMISSION = warna * 0.036;
}
