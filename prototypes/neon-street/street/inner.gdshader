shader_type spatial;
render_mode unshaded;
uniform vec3 glow : source_color = vec3(0.72, 0.95, 1.0); uniform float power = 2.0;
varying vec3 d; void vertex(){ d = normalize(VERTEX); }
void fragment(){ float f = 0.0; vec3 p = d*3.0; for (int i=0;i<4;i++){ p = p.yzx*1.5+sin(p.zxy*2.1+TIME*0.35+float(i)); f += pow(1.0-abs(sin(p.x*1.7)*cos(p.y)), 14.0); } ALBEDO = glow*(0.04+f*power); }
