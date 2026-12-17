shader_type spatial;
// Blob shadow lembut di bawah warga & kendaraan kota (PlaneMesh 1x1): menapakkan objek ke tanah tanpa shadow map.
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform float kuat = 0.62;

void fragment() {
	float r = length(UV * 2.0 - 1.0);
	float a = 1.0 - smoothstep(0.15, 1.0, r);
	ALBEDO = vec3(0.0);
	ALPHA = a * a * kuat;
}
