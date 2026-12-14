shader_type spatial;
// Paving basah, nat bergeser per baris, dengan ragam abu batu.
varying vec2 titik;

void vertex() {
	titik = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 uv = titik / vec2(0.68, 0.36);
	uv.x += mod(floor(uv.y), 2.0) * 0.5;
	vec2 sel = floor(uv);
	vec2 tepi = min(fract(uv), 1.0 - fract(uv));
	float batu = smoothstep(0.013, 0.045 + length(fwidth(uv)) * 0.45, min(tepi.x, tepi.y));
	float variasi = fract(sin(dot(sel, vec2(17.31, 51.71))) * 3482.13);
	float air = 0.5 + 0.5 * sin(titik.x * 0.71 + cos(titik.y * 0.39));
	ALBEDO = mix(vec3(0.035, 0.039, 0.048), mix(vec3(0.13, 0.14, 0.15), vec3(0.24, 0.23, 0.21), variasi), batu);
	ROUGHNESS = mix(0.84, mix(0.49, 0.22, air), batu);
	CLEARCOAT = batu * air * 0.48;
	EMISSION = ALBEDO * 0.11;
}
