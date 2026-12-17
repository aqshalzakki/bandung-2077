shader_type spatial;
// Volume cahaya palsu untuk lampu jalan & toko kota OSM: kotak MultiMesh yang membaca depth buffer,
// merekonstruksi posisi + normal permukaan, lalu menambahkan pendar seperti OmniLight tanpa biaya lampu nyata.
render_mode unshaded, blend_add, cull_front, depth_test_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform sampler2D tex_depth : hint_depth_texture, filter_nearest;
uniform sampler2D tex_layar : hint_screen_texture, filter_linear;
uniform float kuat = 3.3;     // penguat cahaya x warna permukaan (meniru albedo x lampu); dinaikkan karena dasar gedung kini kusam
uniform float dasar = 0.05;   // sedikit aditif supaya aspal hitam tetap tersentuh cahaya

varying flat vec3 pusat;
varying flat float jari;
varying flat vec4 warna;

void vertex() {
	// Kotak hanya dari tanah sampai 0,5 m di atas bohlam (cahaya ke atas terbuang): bohlam = puncak - 0,5 m.
	float tinggi_kotak = length(MODEL_MATRIX[1].xyz);
	pusat = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz + vec3(0.0, tinggi_kotak * 0.5 - 0.5, 0.0);
	jari = length(MODEL_MATRIX[0].xyz) * 0.5;
	warna = COLOR;
}

void fragment() {
	float d = texture(tex_depth, SCREEN_UV).r;
	vec4 v = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, d, 1.0);
	v.xyz /= v.w;
	vec3 dunia = (INV_VIEW_MATRIX * vec4(v.xyz, 1.0)).xyz;
	// Sumber cahaya di posisi bohlam; jangkauan = setengah lebar kotak.
	vec3 ke = pusat - dunia;
	float jatuh = smoothstep(1.0, 0.0, length(ke) / jari);
	vec3 n = normalize(cross(dFdx(dunia), dFdy(dunia)));  // derivatif sebelum discard
	if (jatuh <= 0.0) {
		discard;  // di luar jangkauan: lewati baca layar & blending
	}
	n *= sign(dot(n, INV_VIEW_MATRIX[3].xyz - dunia));  // hadapkan ke kamera
	float lambert = clamp(dot(n, ke / max(length(ke), 1e-3)), 0.0, 1.0);
	// Kilau basah: tambah sedikit pada permukaan datar (aspal/trotoar) dekat pusat.
	float datar = smoothstep(0.85, 1.0, abs(n.y));
	float kilau = datar * pow(jatuh, 2.0) * 0.6;
	float a = (jatuh * (0.25 + 0.75 * lambert) + kilau) * warna.a;
	vec3 layar = texture(tex_layar, SCREEN_UV).rgb;
	ALBEDO = warna.rgb * a * (layar * kuat + dasar);
}
