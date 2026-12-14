shader_type spatial;
// Kaca etalase: bening di tengah, memantul di sudut pandang miring (fresnel).
// Pantulan nyata dari SSR tidak berlaku untuk benda transparan, jadi pantulan
// jalan dipalsukan: pita cahaya lampu dan neon dari arah pantul dunia.
render_mode blend_mix, cull_back, depth_draw_opaque;

uniform vec4 warna_pantul : source_color = vec4(1.0, 0.78, 0.55, 1.0);
instance uniform vec4 warna_neon : source_color = vec4(0.25, 0.9, 1.0, 1.0);
uniform float kuat = 0.55;

void fragment() {
	float f = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.5);
	vec3 r = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).xyz;
	float sudut = atan(r.z, r.x);
	float pita = pow(max(0.0, sin(sudut * 7.0 + 1.3)), 24.0) * smoothstep(-0.1, 0.25, r.y);
	float neon = pow(max(0.0, sin(sudut * 4.0 + 0.4)), 40.0) * smoothstep(0.1, 0.5, r.y);
	ALBEDO = vec3(0.02, 0.025, 0.03);
	ROUGHNESS = 0.04;
	SPECULAR = 0.9;
	EMISSION = (warna_pantul.rgb * pita + warna_neon.rgb * neon) * kuat * (0.3 + f);
	ALPHA = mix(0.08, 0.6, f);
}
