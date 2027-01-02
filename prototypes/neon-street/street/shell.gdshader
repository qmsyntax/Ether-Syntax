shader_type spatial;
render_mode cull_disabled;
// the syntactor's shell: a dented metal ball, a black dot display in front, and a hole you can see inside through
uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D face : filter_nearest, repeat_disable;
uniform vec3 glow : source_color = vec3(0.72, 0.95, 1.0); uniform float power = 7.0; uniform float broken = 1.0;
varying vec3 d;
float h(vec3 p){ return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453); }
float n(vec3 p){ vec3 i=floor(p), f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(mix(h(i),h(i+vec3(1,0,0)),f.x),mix(h(i+vec3(0,1,0)),h(i+vec3(1,1,0)),f.x),f.y),mix(mix(h(i+vec3(0,0,1)),h(i+vec3(1,0,1)),f.x),mix(h(i+vec3(0,1,1)),h(i+vec3(1,1,1)),f.x),f.y),f.z); }
uniform vec2 eye = vec2(-0.10, 0.06);
float dents(vec3 p){ return n(p*2.3)*0.6+n(p*6.0)*0.25+n(p*17.0)*0.10; }
float plates(vec3 p){ vec3 q = p*1.25+n(p*2.0)*0.5; vec3 i = floor(q), f = fract(q); float a = 9.0, b = 9.0; for (int x=-1;x<=1;x++) for (int y=-1;y<=1;y++) for (int z=-1;z<=1;z++) { vec3 c = vec3(float(x),float(y),float(z)); vec3 r = c+vec3(h(i+c),h(i+c+5.1),h(i+c+9.3))-f; float k = dot(r,r); if (k<a) { b=a; a=k; } else if (k<b) b=k; } return sqrt(b)-sqrt(a); }
void vertex(){ d = normalize(VERTEX); float e = length(d.xy-eye); float sunk = d.z < 0.0 ? smoothstep(0.47, 0.43, e)*0.10 - smoothstep(0.045, 0.0, abs(e-0.50))*0.035 : 0.0; VERTEX *= 1.0 - sunk + (dents(d)-0.5)*0.07*step(0.5, e); }
void fragment(){
	vec3 a = texture(tex, d.xy*1.3+d.z*0.4).rgb; float crag = n(d*7.0)*0.34 + n(d*19.0)*0.12;
	float hole = distance(d, normalize(vec3(0.72, 0.50, -0.50))) + crag - 0.74 + (1.0-broken)*2.0; if (hole < 0.0) discard;
	vec2 uv = vec2(-(d.x-eye.x), -(d.y-eye.y))/vec2(0.43, 0.43); float e = length(uv); float inside = (1.0-smoothstep(0.97, 1.0, e))*step(d.z, 0.0);
	float groove = smoothstep(0.022, 0.006, plates(d))*(1.0-inside); float rim = smoothstep(0.10, 0.04, abs(e-1.14))*step(d.z,0.0); groove *= 1.0-rim; float pit = n(d*34.0); float wear = n(d*5.0+7.0);
	ALBEDO = mix(vec3(0.20,0.20,0.19), vec3(0.17,0.085,0.045), smoothstep(0.55,0.8,wear*0.7+pit*0.3))*mix(0.75,1.05,pit)*mix(1.0, 0.08, groove); ALBEDO = mix(ALBEDO, vec3(0.035), rim); METALLIC = mix(0.9, 0.4, smoothstep(0.55,0.8,wear)); ROUGHNESS = clamp(0.27+pit*0.16+wear*0.22+groove*0.3, 0.1, 1.0); vec3 dx = dFdx(VERTEX), dy = dFdy(VERTEX); float hgt = dents(d)*0.010+pit*0.0005-groove*0.0012; vec3 r1 = cross(dy, NORMAL), r2 = cross(NORMAL, dx); float det = dot(dx, r1); vec3 grad = sign(det)*(dFdx(hgt)*r1+dFdy(hgt)*r2); NORMAL = normalize(abs(det)*NORMAL-grad*1.3*(1.0-inside));
	EMISSION = vec3(0.0);
	if (hole < 0.035) { ALBEDO = vec3(0.55, 0.5, 0.45); ROUGHNESS = 0.4; }
	if (inside > 0.0) { uv *= 1.04; vec2 g = (uv*0.5+0.5)*vec2(21.0, 21.0); vec2 c = fract(g)-0.5; float v = texture(face, (floor(g)+0.5)/vec2(21.0, 21.0)).r; float dot_ = smoothstep(0.44, 0.30, length(c));
		ALBEDO = mix(ALBEDO, vec3(0.006), inside); METALLIC = mix(METALLIC, 0.0, inside); ROUGHNESS = mix(ROUGHNESS, 0.08, inside); EMISSION = glow*dot_*(v*power+0.012)*inside*step(length(uv), 0.95); }
	if (!FRONT_FACING) { ALBEDO *= 0.3; EMISSION = glow*0.05; }
}
