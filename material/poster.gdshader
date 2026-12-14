shader_type spatial;
// Procedural original posters and stickers on a QuadMesh MultiMesh.
// INSTANCE_CUSTOM: x = layout (0 event, 1 stripes, 2 "dicari", 3 round sticker), y = variation seed, z = paper tone.
// Instance colour = accent colour.
varying vec4 info;
void vertex(){
	info = INSTANCE_CUSTOM;
}
float hash(vec2 p){
	return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);
}
void fragment(){
	vec2 uv = vec2(UV.x,1.0-UV.y);
	float layout = floor(info.x+0.5);
	vec3 accent = pow(COLOR.rgb,vec3(2.2));
	vec3 paper = mix(vec3(0.62,0.58,0.49),vec3(0.70,0.55,0.20),info.z);
	vec3 ink = vec3(0.015,0.018,0.03);
	float row = floor(uv.y*16.0);
	float reach = 0.3+0.55*hash(vec2(row,info.y*91.0));
	float lines = step(0.45,fract(uv.y*16.0))*step(0.1,uv.x)*step(uv.x,0.1+reach*0.8);
	vec3 col = paper;
	if (layout < 0.5){
		float band = step(0.76,uv.y);
		float disc = 1.0-step(0.2,length(uv-vec2(0.5,0.53)));
		col = mix(col,accent,max(band,disc));
		col = mix(col,ink,lines*step(0.06,uv.y)*step(uv.y,0.32));
	} else if (layout < 1.5){
		float stripes = step(0.5,fract((uv.x+uv.y)*5.0+info.y));
		col = mix(col,accent,stripes*step(0.62,uv.y));
		col = mix(col,ink,step(0.42,uv.y)*step(uv.y,0.56)*step(0.08,uv.x)*step(uv.x,0.92));
		col = mix(col,ink,lines*step(0.05,uv.y)*step(uv.y,0.36));
	} else if (layout < 2.5){
		float photo = step(0.2,uv.x)*step(uv.x,0.8)*step(0.44,uv.y)*step(uv.y,0.84);
		col = mix(col,accent*0.35,photo);
		col = mix(col,ink,step(0.88,uv.y)*step(uv.y,0.95)*step(0.15,uv.x)*step(uv.x,0.85));
		col = mix(col,ink,lines*step(0.2,uv.y)*step(uv.y,0.4));
		float tab = floor(uv.x*7.0);
		if (uv.y < 0.15 && fract(uv.x*7.0) > 0.85) col = ink;
		if (uv.y < 0.15 && hash(vec2(tab,info.y)) > 0.6) discard;
	} else {
		float d = length(uv-0.5);
		if (d > 0.5) discard;
		col = mix(accent,paper,step(0.3,d)*step(d,0.4));
		col = mix(col,ink,1.0-step(0.15,d));
	}
	if (layout < 2.5 && info.y > 0.55 && uv.x+(1.0-uv.y) < (info.y-0.55)*0.9) discard;
	float grime = hash(floor(uv*vec2(20.0,40.0))+info.y*13.0);
	col *= (0.8+0.2*grime)*mix(0.65,1.0,smoothstep(0.0,0.3,uv.y));
	ALBEDO = col;
	ROUGHNESS = 0.78;
}
