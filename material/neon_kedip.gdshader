shader_type spatial;
// Neon yang berdenyut halus dan sesekali padam sekejap. Warna dan energi bisa
// diatur per material; fase membedakan tiap papan supaya tidak serempak.
uniform vec4 warna : source_color = vec4(0.26, 1.0, 0.94, 1.0);
uniform float energi = 2.4;
uniform float fase = 0.0;

void fragment() {
	float t = TIME + fase * 13.0;
	float denyut = 0.93 + 0.07 * sin(t * 6.1) * sin(t * 1.7);
	float putus = step(0.975, fract(sin(floor(t * 8.0) * 12.9898 + fase * 78.233) * 43758.5453));
	ALBEDO = warna.rgb;
	ROUGHNESS = 0.4;
	EMISSION = warna.rgb * energi * denyut * (1.0 - 0.75 * putus);
}
