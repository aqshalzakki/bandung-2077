shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying float age;
varying float seed;
void vertex(){
	age = INSTANCE_CUSTOM.y;
	seed = INSTANCE_CUSTOM.x;
	float scale = length(MODEL_MATRIX[0].xyz)*(0.42+age*1.2);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= scale;
	VERTEX.x += scale*sin(age*5.0+seed)*0.09;
}
void fragment(){
	vec2 p = UV*2.0-1.0;
	float radius = length(p)+0.11*sin(p.y*5.0+age*3.0+seed)*sin(p.x*4.0+seed);
	float fade = smoothstep(0.0,0.13,age)*(1.0-smoothstep(0.45,1.0,age));
	ALBEDO = vec3(0.82,0.76,0.67);
	ALPHA = (1.0-smoothstep(0.1,0.96,radius))*fade*0.22;
}
