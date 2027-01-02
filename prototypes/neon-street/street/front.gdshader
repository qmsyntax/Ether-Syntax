shader_type spatial;
// a building front: its picture, under decades of soot and running water
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D ntex : filter_linear_mipmap_anisotropic; uniform sampler2D rtex : filter_linear_mipmap; uniform sampler2D grit : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 w;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ w = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec2 uv = UV*0.93+0.035; vec2 q = vec2(w.x+w.z, w.y); vec3 a = texture(tex, uv).rgb; float streak = n(vec2(q.x*3.5, q.y*0.16))*0.6+n(vec2(q.x*11.0, q.y*0.3))*0.4; float soot = n(q*0.35)*0.6+n(q*1.3)*0.4; vec3 g = texture(grit, q*0.3).rgb;
	a = mix(a, a*g*3.0, 0.65); a *= mix(0.16, 0.8, smoothstep(0.25, 0.75, streak*0.6+soot*0.5)); a *= vec3(0.95, 0.98, 0.92);
	ALBEDO = a; NORMAL_MAP = texture(ntex, uv).rgb; NORMAL_MAP_DEPTH = 1.4; ROUGHNESS = clamp(texture(rtex, uv).r*0.7+0.1 - smoothstep(0.45,0.8,streak)*0.35, 0.12, 1.0); SPECULAR = 0.55; }
