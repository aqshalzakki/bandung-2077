shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

void fragment() {
	float t = TIME * 0.38;
	vec2 uv = UV;
	vec2 p = (uv - vec2(0.77, 0.50)) * vec2(3.2, 1.0);
	float r = length(p);
	float a = atan(p.y, p.x);
	float kepala = (1.0 - smoothstep(0.014, 0.034, abs(r - 0.32)))
		* (0.35 + 0.65 * step(0.28, fract(a * 2.3 + t)));
	float dial = 1.0 - smoothstep(0.007, 0.018, abs(r - 0.25));
	float sapuan = smoothstep(0.94, 0.995, cos(a - t * 4.0)) * (1.0 - smoothstep(0.17, 0.28, r));
	float tinggi = 0.10 + 0.15 * sin(floor(uv.x * 38.0) * 4.8 + t * 3.0);
	float bar = step(uv.y, 0.14 + tinggi) * step(0.13, uv.y) * step(0.29, fract(uv.x * 38.0));
	bar *= smoothstep(0.67, 0.55, uv.x);
	float tepi = 1.0 - smoothstep(0.006, 0.018, min(min(uv.x, 1.0 - uv.x), min(uv.y, 1.0 - uv.y)));
	float scan = 0.87 + 0.13 * sin(uv.y * 90.0 - t * 11.0);
	ALBEDO = vec3(0.018, 0.012, 0.064) * (0.8 + uv.y)
		+ vec3(0.95, 0.06, 0.43) * (bar * 0.42 + tepi * 0.7) * scan
		+ vec3(0.06, 1.30, 1.45) * (kepala + 0.48 * dial + 0.48 * sapuan) * scan;
}
