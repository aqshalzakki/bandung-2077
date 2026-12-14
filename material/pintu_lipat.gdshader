shader_type spatial;
uniform sampler2D logam : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec4 cat : source_color = vec4(0.47,0.61,0.59,1.0);
varying vec2 panel_uv;

void vertex(){
	vec3 world = (MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
	panel_uv = vec2(world.z,-world.y)*0.82;
}
void fragment(){
	vec3 metal = texture(logam,panel_uv).rgb;
	float wear = smoothstep(0.045,0.14,metal.r-metal.b) * smoothstep(0.09,0.135,metal.r);
	float grit = dot(metal,vec3(0.3,0.59,0.11));
	ALBEDO = mix(cat.rgb*(0.84+0.26*grit),metal,wear*0.17);
	METALLIC = 0.26;
	ROUGHNESS = 0.52+0.13*wear;
}
