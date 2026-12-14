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
	float horizontal = abs(arah.x) > abs(arah.z) ? dunia.z : dunia.x;
	vec2 grid = vec2(horizontal / 2.6, (dunia.y - 0.9) / 3.0);
	vec2 sel = floor(grid);
	vec2 tepi = abs(fract(grid) - 0.5);
	vec2 aa = max(fwidth(grid), vec2(0.005));
	vec2 kaca = 1.0 - smoothstep(vec2(0.29, 0.30) - aa, vec2(0.29, 0.30) + aa, tepi);
	float seed = fract(sin(dot(sel + floor(dunia.xz * 0.03), vec2(17.31, 51.71))) * 3482.13);
	float jendela = kaca.x * kaca.y * step(abs(arah.y), 0.3) * step(1.1, dunia.y);
	float nyala = jendela * step(0.38, seed);
	vec3 cahaya = mix(vec3(0.30, 0.57, 0.64), vec3(0.95, 0.66, 0.34), step(0.68, seed));
	vec3 dinding = COLOR.rgb;
	ALBEDO = mix(dinding, vec3(0.035, 0.06, 0.08), jendela);
	ROUGHNESS = mix(0.85, 0.32, jendela);
	EMISSION = dinding * 0.10 + cahaya * nyala * 0.48;
}
