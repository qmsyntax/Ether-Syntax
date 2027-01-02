shader_type canvas_item;
uniform sampler2D s : hint_screen_texture, filter_linear; uniform float amount = 1.0;
float h(vec2 p){ return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment(){ vec2 c = SCREEN_UV-0.5; vec2 o = c*dot(c,c)*0.008*amount; vec3 k = vec3(texture(s, SCREEN_UV+o).r, texture(s, SCREEN_UV).g, texture(s, SCREEN_UV-o).b);
	float l = dot(k, vec3(0.3,0.59,0.11)); k = mix(k, k*mix(vec3(0.78,1.03,1.1), vec3(1.03,1.0,0.95), smoothstep(0.02,0.5,l)), amount);
	float g = h(floor(FRAGCOORD.xy/1.25)+fract(TIME)*97.0)-0.5; k += g*0.05*amount*(1.0-l*0.6); k *= 1.0-dot(c,c)*0.75*amount; COLOR = vec4(k,1.0); }
