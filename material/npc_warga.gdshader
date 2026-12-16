shader_type spatial;
// Material NPC warga & payung MultiMesh (local-space dominant-axis):
// tenunan kain halus, efek lembap hujan di bahu/atas, micro-normal, rim light,
// serta clearcoat waterproof & rusuk payung bila adalah_payung > 0.5.
uniform sampler2D peta_detail : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float adalah_payung = 0.0;
uniform float kasar = 0.76;

varying vec3 lpos;
varying vec3 lnorm;

void vertex() {
	lpos = VERTEX;
	lnorm = normalize(NORMAL);
}

void fragment() {
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	vec3 an = abs(lnorm);
	vec2 uv_dom = (an.y >= an.x && an.y >= an.z) ? lpos.xz : ((an.x >= an.z) ? lpos.zy : lpos.xy);
	float makro = texture(peta_detail, uv_dom / 0.65).r;
	float mikro = texture(peta_detail, uv_dom / 0.14 + vec2(0.19, 0.53)).r;

	float tenun = mix(0.88, 1.10, 0.55 * makro + 0.45 * mikro);
	float atas = smoothstep(0.38, 0.85, lnorm.y);
	vec3 col = c * tenun * mix(1.0, 0.88, atas * 0.65);

	float bx = texture(peta_detail, uv_dom / 0.14 + vec2(0.225, 0.53)).r;
	float by = texture(peta_detail, uv_dom / 0.14 + vec2(0.19, 0.565)).r;
	vec3 n_shift = (an.y >= an.x && an.y >= an.z) ? vec3(mikro - bx, 0.0, mikro - by)
		: ((an.x >= an.z) ? vec3(0.0, mikro - by, mikro - bx) : vec3(mikro - bx, mikro - by, 0.0));
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX) * (mat3(MODEL_MATRIX) * (n_shift * 0.20)));

	if (adalah_payung > 0.5) {
		if (lpos.y > 0.44) {
			float sudut = atan(lpos.z, lpos.x);
			float rusuk = smoothstep(0.92, 0.99, abs(cos(sudut * 8.0)));
			col *= mix(1.0, 0.72, rusuk * 0.75);
		}
		ALBEDO = col;
		ROUGHNESS = 0.22;
		METALLIC = 0.06;
		SPECULAR = 0.85;
		CLEARCOAT = 0.88;
		CLEARCOAT_ROUGHNESS = 0.10;
		RIM = 0.55;
		RIM_TINT = 0.52;
	} else {
		ALBEDO = col;
		ROUGHNESS = clamp(mix(kasar, 0.46, atas * 0.55), 0.38, 0.88);
		METALLIC = 0.04;
		SPECULAR = mix(0.38, 0.62, atas);
		RIM = 0.50;
		RIM_TINT = 0.52;
	}
}
