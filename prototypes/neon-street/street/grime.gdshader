shader_type spatial;
// any built surface, mapped from world space so boxes need no UVs; grime gathers under ledges and near the street
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float scale = 0.35; uniform float metal = 0.0; uniform float wet = 0.5;
varying vec3 w; varying vec3 wn;
void vertex(){ mat4 m = MODEL_MATRIX; w = (m*vec4(VERTEX,1.0)).xyz; wn = normalize(mat3(m)*NORMAL); }
void fragment(){
	vec3 b = pow(abs(wn), vec3(4.0)); b /= b.x+b.y+b.z;
	vec3 a = texture(tex, w.zy*scale).rgb*b.x + texture(tex, w.xz*scale).rgb*b.y + texture(tex, w.xy*scale).rgb*b.z;
	float l = dot(a, vec3(0.33)); float drip = texture(tex, vec2(w.x+w.z, w.y*0.06)*0.7).g;
	ALBEDO = a*tint*mix(0.45, 1.0, drip); METALLIC = metal*smoothstep(0.1, 0.5, l); ROUGHNESS = clamp(mix(0.85, 0.28, wet*drip*1.3) - b.y*0.15, 0.1, 1.0);
}
