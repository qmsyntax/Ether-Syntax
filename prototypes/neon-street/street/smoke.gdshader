shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
uniform float density = 0.25;
varying vec4 col; varying float seed;
float h(vec2 p){ return fract(sin(dot(p, vec2(127.1,311.7)))*43758.5); }
float n(vec2 p){ vec2 i=floor(p),f=fract(p); f=f*f*(3.0-2.0*f); return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1,1)),f.x),f.y); }
void vertex(){ col = COLOR; seed = INSTANCE_CUSTOM.x+float(INSTANCE_ID)*0.37; float s = length(MODEL_MATRIX[0].xyz); MODELVIEW_MATRIX = VIEW_MATRIX*mat4(INV_VIEW_MATRIX[0]*s, INV_VIEW_MATRIX[1]*s, INV_VIEW_MATRIX[2]*s, MODEL_MATRIX[3]); }
void fragment(){ vec2 c = UV-0.5; float q = n(UV*3.0+seed*9.0-vec2(0.0,-TIME*0.25))*0.65+n(UV*7.0+seed*5.0)*0.35; float a = smoothstep(0.5, 0.06, length(c))*smoothstep(0.25, 0.8, q);
	ALBEDO = vec3(0.75,0.8,0.8); ROUGHNESS = 1.0; SPECULAR = 0.0; ALPHA = a*density*col.a*clamp((-VERTEX.z-0.4)*0.8, 0.0, 1.0); NORMAL = normalize(vec3(c.x, -c.y, 0.55)); }
void light(){ DIFFUSE_LIGHT += LIGHT_COLOR*ATTENUATION*(0.35+0.25*dot(NORMAL, LIGHT))/3.14; }
