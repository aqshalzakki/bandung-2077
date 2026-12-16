shader_type spatial;
uniform sampler2D warna : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D kasar : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D peta_genangan : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float ukuran_meter : hint_range(1.0, 6.0) = 3.45;
uniform float skala_genangan : hint_range(2.0, 24.0) = 9.5;
uniform float genangan : hint_range(0.0, 1.0) = 0.63;
uniform float kekasaran_air : hint_range(0.01, 0.5) = 0.022;
uniform float riak : hint_range(0.0, 0.05) = 0.005;
uniform bool hujan_aktif = true;
instance uniform float pengali_riak_lokal : hint_range(0.0, 2.0) = 1.0;
instance uniform float lembut_genangan : hint_range(0.0, 1.0) = 0.0;
instance uniform float cahaya_dasar = 0.0;
instance uniform float pantulan_blok_cyber = 0.0;
varying vec2 street;

float hash2(vec2 p){
	return fract(4375.7*sin(dot(p,vec2(127.1,311.7))));
}

// Each cell has its own drop timing. Keep rings inside their cell.
vec2 rain_rings(vec2 point, float clock){
	vec2 cell = floor(point);
	float seed = hash2(cell);
	vec2 center = vec2(seed, hash2(cell+19.2))*0.25+0.375;
	vec2 delta = fract(point)-center;
	float radius = length(delta);
	float age = fract(clock*(0.64+0.23*seed)+seed);
	float wave = radius-age*0.50;
	float envelope = exp(-2400.0*wave*wave)*sin(110.0*wave);
	return delta/max(radius,0.001)*envelope*(1.0-smoothstep(0.48,0.72,age));
}

void vertex(){
	street=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
}
void fragment(){
	vec2 uv = street / ukuran_meter;
	vec2 uv_gen = (street * vec2(1.16, 0.46)) / skala_genangan;
	float basin = 0.78 * texture(peta_genangan, uv_gen).r
		+ 0.22 * texture(peta_genangan, uv_gen * 3.7 + vec2(0.37, 0.61)).r;
	float edge = max(fwidth(basin),mix(0.014,0.065,lembut_genangan));
	float blok = pantulan_blok_cyber * smoothstep(-15.0, -10.0, street.y)
		* (1.0 - smoothstep(26.0, 30.5, street.y));
	float water = smoothstep(-edge,edge,genangan + 0.061 * blok - basin);
	vec3 stone = texture(warna,uv).rgb;
	ALBEDO = mix(stone*0.56,stone*mix(0.09,0.24,lembut_genangan),water);
	EMISSION = stone * cahaya_dasar;
	float kasar_air = mix(max(kekasaran_air, 0.09 * lembut_genangan), 0.035, blok);
	ROUGHNESS = mix(0.24+0.40*texture(kasar,uv).r,kasar_air,water);
	SPECULAR = mix(0.52,0.92,water);
	CLEARCOAT = mix(0.18,0.92,water);
	CLEARCOAT_ROUGHNESS = mix(0.32,0.035,water);
	vec2 chips = texture(relief,uv).rg*2.0-1.0;
	vec2 ripple = vec2(
		texture(peta_genangan, uv_gen * 6.5).r,
		texture(peta_genangan, uv_gen * vec2(4.2, 11.5) + vec2(0.19, 0.73)).r
	) - 0.5;
	vec2 water_slope = ripple*riak;
	if (hujan_aktif && water > 0.0){
		vec2 cells = street*2.7;
		vec2 rings = rain_rings(cells,TIME)+0.65*rain_rings(cells+0.51,TIME+1.7);
		water_slope += rings*(0.13*pengali_riak_lokal)*(1.0-smoothstep(0.03,0.16,length(fwidth(cells))));
	}
	vec2 slope = mix(chips*0.58,water_slope,water);
	// World X and -Z are the axes of the OpenGL normal map.
	NORMAL = normalize(NORMAL + mat3(VIEW_MATRIX)*vec3(slope.x,0.0,-slope.y));
}
