shader_type spatial;
render_mode cull_disabled;
// Detail murah pada jejak gedung OSM: satu material, tanpa node/lampu baru.
varying vec3 dunia;
varying vec3 arah;
void vertex() {
	dunia = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	arah = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec2 sepanjang = normalize(vec2(-arah.z, arah.x) + vec2(0.00001));
	float horizontal = dot(sepanjang, dunia.xz);
	float pilot = 1.0 - step(0.94, COLOR.a);
	float gaya = mix(step(0.13, COLOR.r) + step(0.16, COLOR.b), floor(COLOR.a * 7.0 + 0.5) - 1.0, pilot);
	vec2 pitch = vec2(2.35 + 0.37 * gaya, 2.75 + 0.26 * gaya);
	vec2 grid = (vec2(horizontal, dunia.y - 0.9) / pitch);
	vec2 sel = floor(grid);
	vec2 tepi = abs(fract(grid) - 0.5);
	vec2 aa = max(fwidth(grid), vec2(0.005));
	vec2 kaca = 1.0 - smoothstep(vec2(0.29, 0.30) - aa, vec2(0.29, 0.30) + aa, tepi);
	float seed = fract(sin(dot(sel + floor(dunia.xz * 0.03), vec2(17.31, 51.71))) * 3482.13);
	float sisi = step(abs(arah.y), 0.3);
	float lengkung = (1.0 - smoothstep(0.285, 0.31 + aa.x, length(vec2(
		tepi.x, max(0.0, fract(grid.y) - 0.58) * 1.35))));
	float berlengkung = pilot * (1.0 - step(0.1, abs(gaya))) + pilot * (1.0 - step(0.1, abs(gaya - 2.0)));
	float jendela = mix(kaca.x, lengkung, berlengkung) * kaca.y * sisi * step(3.65, dunia.y);
	float nyala = jendela * step(0.38, seed);
	vec3 cahaya = mix(vec3(0.30, 0.57, 0.64), vec3(0.95, 0.66, 0.34), step(0.68, seed));
	float lis = (1.0 - smoothstep(0.025, 0.052 + aa.y, abs(fract(grid.y + 0.33) - 0.5))) * sisi;
	float kusen = smoothstep(0.021, 0.049 + aa.x, abs(fract(grid.x) - 0.5));
	float plin = step(dunia.y, 0.62) * sisi;
	vec3 dinding = COLOR.rgb * (1.0 + lis * 0.36 - plin * 0.41);
	ALBEDO = mix(dinding, vec3(0.035, 0.06, 0.08), jendela * kusen);
	ROUGHNESS = mix(0.85, 0.32, jendela);
	float kisi = 1.0 - smoothstep(0.016, 0.04 + aa.y, abs(fract(grid.y) - 0.47));
	vec3 bias_kaca = mix(vec3(0.028, 0.044, 0.073), vec3(0.07, 0.085, 0.11), kisi);
	EMISSION = dinding * 0.10 + jendela * bias_kaca + cahaya * nyala * mix(0.055, 0.49, kusen);
}
