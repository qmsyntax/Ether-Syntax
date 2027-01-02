shader_type spatial;
// wet asphalt: dirt where it drains, still black water where it does not, rings where the rain lands
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D ntex : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float rain = 1.0;
varying vec3 w;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p){ vec2 i = floor(p), f = fract(p); f = f*f*(3.0-2.0*f); return mix(mix(h(i), h(i+vec2(1,0)), f.x), mix(h(i+vec2(0,1)), h(i+vec2(1,1)), f.x), f.y); }
vec2 rings(vec2 p, float t){ vec2 i = floor(p), sum = vec2(0.0);
	for (int y=-1; y<=1; y++) for (int x=-1; x<=1; x++) { vec2 c = i + vec2(float(x), float(y)); float k = h(c); float a = fract(t*(0.7+k*0.6)+k*7.0); vec2 d = p - c - vec2(h(c+3.1), h(c+9.7)); float l = length(d);
		sum += normalize(d+1e-4) * sin((l - a*0.9)*38.0) * smoothstep(0.12, 0.0, abs(l - a*0.9)) * (1.0-a); } return sum; }
void vertex(){ w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 p = w.xz; vec3 a = texture(tex, p*0.22).rgb * mix(0.6, 1.1, n(p*0.35)); vec3 nm = texture(ntex, p*0.22).rgb*2.0-1.0;
	float pud = smoothstep(0.42, 0.56, n(p*0.45+4.0)*0.65 + n(p*1.6)*0.25 + (1.0-dot(a, vec3(0.5)))*0.12);
	vec2 sway = vec2(n(p*2.2+TIME*0.5)-0.5, n(p*2.2+9.0-TIME*0.45)-0.5)*0.5 + vec2(n(p*6.0-TIME)-0.5, n(p*6.0+TIME)-0.5)*0.35; vec2 r = sway + (rings(p*3.0, TIME) + rings(p*4.3+20.0, TIME*1.2)) * rain;
	vec3 tn = normalize(vec3(mix(nm.xy*0.75, r*0.11, pud), 1.0));
	ALBEDO = a * mix(0.33, 0.07, pud); ROUGHNESS = mix(0.34 + n(p*9.0)*0.15, 0.035, pud); SPECULAR = mix(0.5, 0.75, pud);
	NORMAL = normalize((VIEW_MATRIX * vec4(tn.x, tn.z, tn.y, 0.0)).xyz);
}
