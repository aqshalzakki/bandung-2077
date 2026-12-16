shader_type spatial;
// Fasad Art Deco, pilaster, lis, kerb, dan props MultiMesh:
// warna dasar dari instance/vertex sRGB -> linear, ditambah tekstur dominan-axis
// weathering, ground grime, micro-normal, variasi roughness, dan kilau basah hujan.
uniform sampler2D peta_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float nyala = 0.0;
uniform float kasar = 0.62;

varying vec3 wpos;
varying vec3 wnorm;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnorm = normalize(mat3(MODEL_MATRIX) * NORMAL);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	if (nyala > 0.01) {
		ALBEDO = c;
		ROUGHNESS = kasar;
		METALLIC = 0.12;
		EMISSION = c * nyala;
	} else {
		vec3 aw = abs(wnorm);
		vec2 uv_dom = (aw.y >= aw.x && aw.y >= aw.z) ? wpos.xz : ((aw.x >= aw.z) ? wpos.zy : wpos.xy);
		float makro = texture(peta_detail, uv_dom / 6.5).r;
		float mikro = texture(peta_detail, uv_dom / 1.45 + vec2(0.31, 0.71)).r;

		float grime = mix(0.68, 1.0, smoothstep(0.0, 1.45, max(wpos.y, 0.0)));
		float var_tone = mix(0.84, 1.14, 0.62 * makro + 0.38 * mikro);
		ALBEDO = c * var_tone * grime;

		float lembap = smoothstep(0.45, 0.76, makro);
		float atas = smoothstep(0.35, 0.85, wnorm.y);
		float basah = max(atas * 0.70, lembap * 0.65);
		ROUGHNESS = mix(clamp(kasar + 0.22, 0.56, 0.90), 0.28, basah);
		SPECULAR = mix(0.42, 0.72, basah);
		METALLIC = 0.12;
		EMISSION = vec3(0.0);

		float bx = texture(peta_detail, uv_dom / 1.45 + vec2(0.345, 0.71)).r;
		float by = texture(peta_detail, uv_dom / 1.45 + vec2(0.31, 0.745)).r;
		vec3 n_shift = (aw.y >= aw.x && aw.y >= aw.z) ? vec3(mikro - bx, 0.0, mikro - by)
			: ((aw.x >= aw.z) ? vec3(0.0, mikro - by, mikro - bx) : vec3(mikro - bx, mikro - by, 0.0));
		NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (n_shift * 0.52));
	}
}
