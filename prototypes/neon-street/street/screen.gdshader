shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D a : source_color; uniform sampler2D b : source_color; uniform float power = 1.7; uniform float mixab = 0.0;
float h(float x){ return fract(sin(x*91.7)*4375.5); }
void fragment(){ vec2 uv = UV; float t = TIME; float tear = step(0.985, h(floor(uv.y*26.0)+floor(t*9.0)))*0.03; uv.x += tear;
	vec3 c = mix(texture(a, uv).rgb, texture(b, uv).rgb, mixab); c = pow(c, vec3(2.1))*1.25; vec2 led = fract(UV*vec2(300.0, 210.0))-0.5; float near = clamp(1.0-fwidth(UV.x)*300.0, 0.0, 1.0);
	c *= mix(1.0, smoothstep(0.62, 0.2, length(led))*1.5, near); float panel = step(0.955, h(floor(UV.x*16.0)*7.0+floor(UV.y*10.0)*3.1)); c *= 1.0-panel*(0.6+0.3*step(0.5, h(floor(t*12.0)+floor(UV.y*10.0))));
	c *= 0.9+0.1*sin(UV.y*40.0-t*3.0); ALBEDO = c*vec3(0.62, 1.0, 1.02)*power; }
