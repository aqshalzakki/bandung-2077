shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;

void fragment() {
	vec2 p = (UV - 0.5) * vec2(1.08, 1.0);
	float r = length(p);
	float theta = atan(p.y, p.x);
	float garis = 1.0 - smoothstep(0.009, 0.019, abs(r - 0.42));
	float sisi = step(0.23, fract(theta * 3.1 + TIME * 0.34));
	float cincin = garis * sisi;
	float dalam = 1.0 - smoothstep(0.008, 0.020, abs(r - 0.32));
	float gelombang = 1.0 - smoothstep(0.02, 0.08, abs(UV.y - fract(TIME * 0.65)));
	float scan = 0.68 + 0.32 * step(0.48, fract(UV.y * 48.0));
	ALBEDO = mix(vec3(0.09, 1.05, 1.4), vec3(1.16, 0.10, 0.65), gelombang * 0.56);
	ALPHA = scan * (0.04 * step(r, 0.43) + 0.55 * cincin + 0.23 * dalam);
}
