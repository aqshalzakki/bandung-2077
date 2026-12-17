shader_type spatial;
// Contact shadow kaki dinding gedung kota OSM: strip tanah di depan tiap fasad (UV.y 0 = dinding, 1 = 1,3 m keluar),
// alpha hitam menggelapkan trotoar di dekat dinding. Satu mesh per chunk.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float kuat = 0.78;

void fragment() {
	float ujung = smoothstep(0.0, 0.06, UV.x) * smoothstep(1.0, 0.94, UV.x);
	float gelap = pow(1.0 - UV.y, 1.6) * ujung;
	ALBEDO = vec3(0.0);
	ALPHA = gelap * kuat;
}
