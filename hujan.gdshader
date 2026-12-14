shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 world_point;
void vertex(){
	vec3 right = normalize(INV_VIEW_MATRIX[0].xyz * vec3(1.0,0.0,1.0));
	vec3 center = MODEL_MATRIX[3].xyz;
	float depth = -(VIEW_MATRIX*vec4(center,1.0)).z;
	float width_scale = mix(0.24,1.0,smoothstep(0.4,3.2,depth));
	world_point = center + right*VERTEX.x*width_scale + vec3(0.0,VERTEX.y,0.0);
	POSITION = PROJECTION_MATRIX*VIEW_MATRIX*vec4(world_point,1.0);
}
void fragment(){
	// Clip below the road and beneath the food cart canopy.
	vec2 p = world_point.xz - vec2(1.15,8.85);
	vec2 cart = vec2(0.9872*p.x+0.1593*p.y,-0.1593*p.x+0.9872*p.y);
	if(world_point.y < 0.015 || (world_point.y < 2.04 && abs(cart.x)<0.59 && abs(cart.y)<0.925)){
		discard;
	}
	float core = 1.0-abs(UV.x*2.0-1.0);
	ALBEDO = vec3(0.49,0.66,0.82);
	ALPHA = core*(0.12+0.26*UV.y)*sin(UV.y*3.14159);
}
