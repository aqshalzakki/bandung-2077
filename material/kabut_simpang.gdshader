shader_type fog;
void fog(){
	float depth = -WORLD_POSITION.z;
	float near_bank = smoothstep(22.0,27.0,depth)*(1.0-smoothstep(29.0,34.0,depth));
	float middle = smoothstep(35.0,41.0,depth);
	float low = 1.0-smoothstep(1.0,12.0,WORLD_POSITION.y);
	DENSITY = (0.010*near_bank+0.030*middle)*(0.25+0.75*low);
	ALBEDO = vec3(0.30,0.40,0.56);
	EMISSION = vec3(0.016,0.024,0.042);
}
