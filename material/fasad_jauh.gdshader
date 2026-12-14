shader_type spatial;
render_mode unshaded;
instance uniform float gaya = 0.0;
varying vec3 world;
varying vec3 face;
void vertex(){
	world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
	face = MODEL_NORMAL_MATRIX*NORMAL;
}
void fragment(){
	float horizontal = abs(face.x)>0.5 ? world.z : world.x;
	vec2 pitch = vec2(0.85,0.66);
	vec2 pane = vec2(0.27,0.22);
	if (gaya == 1.0){
		pitch = vec2(1.35,0.62);
		pane = vec2(0.20,0.33);
	} else if (gaya == 2.0){
		pitch = vec2(0.57,0.80);
		pane = vec2(0.42,0.13);
	} else if (gaya == 3.0){
		pitch = vec2(1.15,0.85);
		pane = vec2(0.33,0.28);
	}
	vec2 grid = vec2(horizontal,world.y)*pitch;
	vec2 cell = floor(grid);
	float room = fract(sin(dot(cell+floor(world.z*0.12),vec2(17.31,51.71)))*3482.13);
	vec2 edge = abs(fract(grid)-0.5);
	vec2 blur = clamp(fwidth(grid),vec2(0.008),vec2(0.2));
	vec2 window = 1.0-smoothstep(pane-blur,pane+blur,edge);
	// Haze per building row (world z ~ -30, -44, -58): volumetric fog only reaches ~36 m.
	float depth = -world.z;
	float haze = 0.25*smoothstep(26.0,31.0,depth)+0.35*smoothstep(39.0,45.0,depth)+0.35*smoothstep(53.0,59.0,depth);
	float lit = window.x*window.y*step(0.62+0.3*haze,room)*step(abs(face.y),0.3);
	vec3 glass = mix(vec3(0.10,0.30,0.38),vec3(0.62,0.34,0.14),step(0.84,room));
	float ledge = smoothstep(0.42,0.49,edge.y);
	float mullion = smoothstep(0.016,0.04,edge.x);
	float side_light = 0.35+0.65*max(face.z,0.0);
	float street_glow = 0.4+0.6*exp(-world.y*0.12);
	vec3 siding = vec3(0.0045,0.0075,0.014)*(1.0-0.5*ledge)*side_light*street_glow;
	vec3 lamps = glass*lit*(0.35+0.65*room)*mix(0.45,1.0,mullion)*(1.0-0.6*haze);
	ALBEDO = mix(siding+lamps,vec3(0.009,0.015,0.032),haze);
}
