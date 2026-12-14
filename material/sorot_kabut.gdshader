shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec4 warna : source_color = vec4(1.0, 0.85, 0.58, 1.0);
uniform float kuat : hint_range(0.0, 0.5) = 0.095;

void fragment() {
	// UV.y = 0 di puncak lampu, 1 di bawah kerucut
	float vertikal = smoothstep(0.0, 0.14, UV.y) * pow(1.0 - UV.y, 1.75);
	float fresnel = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	float alpha = vertikal * fresnel * kuat;
	ALBEDO = warna.rgb;
	ALPHA = alpha;
}
