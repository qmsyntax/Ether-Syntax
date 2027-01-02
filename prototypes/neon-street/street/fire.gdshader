shader_type spatial;
render_mode blend_add, unshaded, depth_draw_never, cull_disabled, shadows_disabled;
varying vec4 col; varying float seed; uniform float power = 0.85;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ col = COLOR; seed = float(INSTANCE_ID)*0.731; float s = length(MODEL_MATRIX[0].xyz); MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s, INV_VIEW_MATRIX[1]*s, INV_VIEW_MATRIX[2]*s, MODEL_MATRIX[3]); }
void fragment(){ vec2 c = UV-0.5; float q = n(vec2(UV.x*3.5+seed*9.0, UV.y*2.6+TIME*3.2+seed))*0.62+n(vec2(UV.x*8.0+seed*3.0, UV.y*6.0+TIME*5.0))*0.38; float body = smoothstep(0.5, 0.0, length(c*vec2(1.15,0.95)+vec2(0.0,-0.04))); float f = smoothstep(1.0-col.a*0.95, 1.25-col.a*0.55, q*0.75+body*0.75);
	ALBEDO = mix(vec3(0.75,0.07,0.01), vec3(1.0,0.55,0.16), smoothstep(0.15,0.8,f*body*1.6))*power*f*body; ALPHA = clamp(f*body*2.0,0.0,1.0)*clamp((-VERTEX.z-0.3)*1.5,0.0,1.0); }
