shader_type spatial;
// Gang props: colour comes from MultiMesh instance colour (or vertex colour on cables).
uniform float nyala = 0.0;
uniform float kasar = 0.62;
void fragment(){
	// Instance colours are written as sRGB hex, so convert to linear like albedo_color does.
	vec3 c = pow(COLOR.rgb, vec3(2.2));
	ALBEDO = c;
	ROUGHNESS = kasar;
	METALLIC = 0.12;
	EMISSION = c * nyala;
}
