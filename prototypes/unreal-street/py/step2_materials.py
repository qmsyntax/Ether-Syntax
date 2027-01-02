# the Godot street's shaders, carried over line for line where possible
import unreal
mel = unreal.MaterialEditingLibrary; eal = unreal.EditorAssetLibrary; at = unreal.AssetToolsHelpers.get_asset_tools()
T = unreal.CustomMaterialOutputType; MP = unreal.MaterialProperty
NOISE = '''struct FN { float h(float2 p){ return frac(sin(dot(p, float2(127.1,311.7)))*43758.5453); }
float n(float2 p){ float2 i=floor(p), f=frac(p); f=f*f*(3-2*f); return lerp(lerp(h(i),h(i+float2(1,0)),f.x),lerp(h(i+float2(0,1)),h(i+float2(1,1)),f.x),f.y); }
float h3(float3 p){ return frac(sin(dot(p, float3(127.1,311.7,74.7)))*43758.5453); }
float n3(float3 p){ float3 i=floor(p), f=frac(p); f=f*f*(3-2*f); return lerp(lerp(lerp(h3(i),h3(i+float3(1,0,0)),f.x),lerp(h3(i+float3(0,1,0)),h3(i+float3(1,1,0)),f.x),f.y),lerp(lerp(h3(i+float3(0,0,1)),h3(i+float3(1,0,1)),f.x),lerp(h3(i+float3(0,1,1)),h3(i+float3(1,1,1)),f.x),f.y),f.z); }
float2 rings(float2 p, float t){ float2 i=floor(p), s=0; for(int y=-1;y<=1;y++) for(int x=-1;x<=1;x++){ float2 c=i+float2(x,y); float k=h(c); float a=frac(t*(0.7+k*0.6)+k*7); float2 d=p-c-float2(h(c+3.1),h(c+9.7)); float l=length(d); s+=normalize(d+1e-4)*sin((l-a*0.9)*38)*smoothstep(0.12,0,abs(l-a*0.9))*(1-a);} return s; }
float dents(float3 p){ return n3(p*2.3)*0.6+n3(p*6)*0.25+n3(p*17)*0.10; }
float plates(float3 p){ float3 q=p*1.25+n3(p*2)*0.5; float3 i=floor(q), f=frac(q); float a=9,b=9; for(int x=-1;x<=1;x++) for(int y=-1;y<=1;y++) for(int z=-1;z<=1;z++){ float3 c=float3(x,y,z); float3 r=c+float3(h3(i+c),h3(i+c+5.1),h3(i+c+9.3))-f; float k=dot(r,r); if(k<a){b=a;a=k;} else if(k<b) b=k;} return sqrt(b)-sqrt(a); } }; FN F;
'''
def mat(name, **props):
    p = '/Game/Mat/' + name
    if eal.does_asset_exist(p): eal.delete_asset(p)
    m = at.create_asset(name, '/Game/Mat', unreal.Material, unreal.MaterialFactoryNew())
    for k, v in props.items(): m.set_editor_property(k, v)
    m.set_editor_property('used_with_instanced_static_meshes', True)
    return m
def ex(m, cls, x=-900, y=0, **props):
    e = mel.create_material_expression(m, getattr(unreal, 'MaterialExpression' + cls), x, y)
    for k, v in props.items(): e.set_editor_property(k, v)
    return e
def texp(m, n, d, normal=False):
    t = unreal.load_asset('/Game/Tex/' + d); return ex(m, 'TextureObjectParameter', parameter_name=n, texture=t, sampler_type=unreal.MaterialSamplerType.SAMPLERTYPE_NORMAL if normal else (unreal.MaterialSamplerType.SAMPLERTYPE_MASKS if d.endswith('_r') else unreal.MaterialSamplerType.SAMPLERTYPE_COLOR))
def num(m, n, v): return ex(m, 'ScalarParameter', parameter_name=n, default_value=v)
def col(m, n, r, g, b): return ex(m, 'VectorParameter', parameter_name=n, default_value=unreal.LinearColor(r, g, b, 1))
def mk(cls, **props):
    o = cls()
    for k, v in props.items(): o.set_editor_property(k, v)
    return o
def custom(m, code, ins, outs=(), ret=T.CMOT_FLOAT3, x=-400, y=0):
    c = ex(m, 'Custom', x, y, code=NOISE + code, output_type=ret, inputs=[mk(unreal.CustomInput, input_name=k) for k in ins], additional_outputs=[mk(unreal.CustomOutput, output_name=a, output_type=b) for a, b in outs])
    for k, e in ins.items():
        if not mel.connect_material_expressions(e, '', c, k): unreal.log_error('NEON cannot join %s in %s' % (k, m.get_name()))
    return c
def out(c, n, prop):
    if not mel.connect_material_property(c, n, prop) and not mel.connect_material_property(c, '', prop): unreal.log_error('NEON cannot connect %s' % prop)
def done(m): mel.recompile_material(m); eal.save_loaded_asset(m); unreal.log('NEON material ' + m.get_name())
W = lambda m: ex(m, 'WorldPosition'); TM = lambda m: ex(m, 'Time'); UV = lambda m: ex(m, 'TextureCoordinate')
GP = 'float3 w = float3(WP.y, WP.z, -WP.x)*0.01;\n'      # the Godot street's axes, in metres

m = mat('M_Ground', tangent_space_normal=False)
c = custom(m, GP + '''float2 p = w.xz; float3 a = Texture2DSample(Tex, TexSampler, p*0.22).rgb*lerp(0.6,1.1,F.n(p*0.35)); float3 nm = UnpackNormalMap(Texture2DSample(NTex, NTexSampler, p*0.22)).xyz;
float pud = smoothstep(0.42,0.56,F.n(p*0.45+4)*0.65+F.n(p*1.6)*0.25+(1-dot(a,0.5))*0.12); float2 sway = float2(F.n(p*2.2+T*0.5)-0.5,F.n(p*2.2+9-T*0.45)-0.5)*0.5+float2(F.n(p*6-T)-0.5,F.n(p*6+T)-0.5)*0.35;
float2 r = sway+(F.rings(p*3,T)+F.rings(p*4.3+20,T*1.2)); float2 t = lerp(nm.xy*0.75,r*0.11,pud); nrm = normalize(float3(-t.y,t.x,1)); rough = lerp(0.34+F.n(p*9)*0.15,0.045,pud); spec = lerp(0.5,0.75,pud); return a*lerp(0.33,0.07,pud);''',
 {'WP': W(m), 'T': TM(m), 'Tex': texp(m, 'Tex', 'ground'), 'NTex': texp(m, 'NTex', 'ground_n', True)}, [('rough', T.CMOT_FLOAT1), ('spec', T.CMOT_FLOAT1), ('nrm', T.CMOT_FLOAT3)])
out(c, 'return', MP.MP_BASE_COLOR); out(c, 'rough', MP.MP_ROUGHNESS); out(c, 'spec', MP.MP_SPECULAR); out(c, 'nrm', MP.MP_NORMAL); done(m)

m = mat('M_Front')
c = custom(m, GP + '''float2 uv = UV*0.93+0.035; float2 q = float2(w.x+w.z,w.y); float3 a = Texture2DSample(Tex,TexSampler,uv).rgb; float st = F.n(float2(q.x*3.5,q.y*0.16))*0.6+F.n(float2(q.x*11,q.y*0.3))*0.4; float so = F.n(q*0.35)*0.6+F.n(q*1.3)*0.4; float3 g = Texture2DSample(Grit,GritSampler,q*0.3).rgb;
a = lerp(a,a*g*3,0.65); a *= lerp(0.16,0.8,smoothstep(0.25,0.75,st*0.6+so*0.5)); nrm = UnpackNormalMap(Texture2DSample(NTex,NTexSampler,uv)).xyz; nrm.xy *= 1.4; nrm = normalize(nrm); rough = clamp(Texture2DSample(RTex,RTexSampler,uv).r*0.7+0.1-smoothstep(0.45,0.8,st)*0.35,0.12,1); return a*float3(0.95,0.98,0.92);''',
 {'WP': W(m), 'UV': UV(m), 'Tex': texp(m, 'Tex', 'facade_a'), 'NTex': texp(m, 'NTex', 'facade_a_n', True), 'RTex': texp(m, 'RTex', 'facade_a_r'), 'Grit': texp(m, 'Grit', 'rust')}, [('rough', T.CMOT_FLOAT1), ('nrm', T.CMOT_FLOAT3)])
out(c, 'return', MP.MP_BASE_COLOR); out(c, 'rough', MP.MP_ROUGHNESS); out(c, 'nrm', MP.MP_NORMAL); done(m)

m = mat('M_Grime')
for u in ('used_with_instanced_static_meshes',): m.set_editor_property(u, True)
c = custom(m, GP + '''float3 wn = float3(VN.y,VN.z,-VN.x); float3 b = pow(abs(wn),4); b /= b.x+b.y+b.z; float3 a = Texture2DSample(Tex,TexSampler,w.zy*Scale).rgb*b.x+Texture2DSample(Tex,TexSampler,w.xz*Scale).rgb*b.y+Texture2DSample(Tex,TexSampler,w.xy*Scale).rgb*b.z;
float l = dot(a,0.33); float d = Texture2DSample(Tex,TexSampler,float2(w.x+w.z,w.y*0.06)*0.7).g; met = Metal*smoothstep(0.1,0.5,l); rough = clamp(lerp(0.85,0.28,Wet*d*1.3)-b.y*0.15,0.1,1); return a*Tint*lerp(0.45,1,d);''',
 {'WP': W(m), 'VN': ex(m, 'VertexNormalWS'), 'Tex': texp(m, 'Tex', 'rust'), 'Tint': col(m, 'Tint', 1, 1, 1), 'Scale': num(m, 'Scale', .35), 'Metal': num(m, 'Metal', 0), 'Wet': num(m, 'Wet', .5)}, [('rough', T.CMOT_FLOAT1), ('met', T.CMOT_FLOAT1)])
out(c, 'return', MP.MP_BASE_COLOR); out(c, 'rough', MP.MP_ROUGHNESS); out(c, 'met', MP.MP_METALLIC); done(m)

m = mat('M_Plain', two_sided=True); m.set_editor_property('used_with_instanced_static_meshes', True); m.set_editor_property('used_with_skeletal_mesh', True)
out(col(m, 'Color', .1, .1, .1), '', MP.MP_BASE_COLOR); out(num(m, 'Rough', .4), '', MP.MP_ROUGHNESS); out(num(m, 'Metal', 0), '', MP.MP_METALLIC); done(m)

m = mat('M_Glow', shading_model=unreal.MaterialShadingModel.MSM_UNLIT); m.set_editor_property('used_with_instanced_static_meshes', True)
c = custom(m, 'return C*P;', {'C': col(m, 'Color', 1, .6, .2), 'P': num(m, 'Power', 5)}); out(c, 'return', MP.MP_EMISSIVE_COLOR); done(m)
m = mat('M_Pic', two_sided=True)
c = custom(m, 'float3 a = Texture2DSample(Tex,TexSampler,UV).rgb; em = a*P; return a*A;', {'UV': UV(m), 'Tex': texp(m, 'Tex', 'sign_noodles'), 'P': num(m, 'Power', 3.2), 'A': num(m, 'Albedo', 0)}, [('em', T.CMOT_FLOAT3)])
out(c, 'return', MP.MP_BASE_COLOR); out(c, 'em', MP.MP_EMISSIVE_COLOR); out(num(m, 'Rough', .3), '', MP.MP_ROUGHNESS); done(m)

m = mat('M_Screen', shading_model=unreal.MaterialShadingModel.MSM_UNLIT, two_sided=True)
c = custom(m, '''float2 uv = UV; uv.x += step(0.985,F.h(float2(floor(uv.y*26),floor(T*9))))*0.03; float3 c = lerp(Texture2DSample(A,ASampler,uv).rgb,Texture2DSample(B,BSampler,uv).rgb,Mix); c = pow(c,2.1)*1.25; float p = step(0.955,F.h(float2(floor(UV.x*16),floor(UV.y*10)))); c *= 1-p*(0.6+0.3*step(0.5,F.h(float2(floor(T*12),floor(UV.y*10))))); return c*(0.9+0.1*sin(UV.y*40-T*3))*float3(0.62,1,1.02)*P;''',
 {'UV': UV(m), 'T': TM(m), 'A': texp(m, 'A', 'screen_hand_tall'), 'B': texp(m, 'B', 'screen_eye_tall'), 'Mix': num(m, 'Mix', 0), 'P': num(m, 'Power', 5)}); out(c, 'return', MP.MP_EMISSIVE_COLOR); done(m)

m = mat('M_Tarp', two_sided=True, shading_model=unreal.MaterialShadingModel.MSM_TWO_SIDED_FOLIAGE)
c = custom(m, 'float3 a = Texture2DSample(Tex,TexSampler,UV).rgb; nrm = UnpackNormalMap(Texture2DSample(NTex,NTexSampler,UV)).xyz; nrm.xy *= 1.8; nrm = normalize(nrm); sub = a*Tint*0.55; return a*Tint*0.6;', {'UV': UV(m), 'Tex': texp(m, 'Tex', 'tarp'), 'NTex': texp(m, 'NTex', 'tarp_n', True), 'Tint': col(m, 'Tint', .72, .85, .88)}, [('nrm', T.CMOT_FLOAT3), ('sub', T.CMOT_FLOAT3)])
out(c, 'return', MP.MP_BASE_COLOR); out(c, 'nrm', MP.MP_NORMAL); out(c, 'sub', MP.MP_SUBSURFACE_COLOR); out(num(m, 'Rough', .25), '', MP.MP_ROUGHNESS); done(m)

m = mat('M_Glass', two_sided=True, blend_mode=unreal.BlendMode.BLEND_TRANSLUCENT, translucency_lighting_mode=unreal.TranslucencyLightingMode.TLM_SURFACE)
out(col(m, 'Color', .34, .46, .48), '', MP.MP_BASE_COLOR); out(num(m, 'Opacity', .6), '', MP.MP_OPACITY); out(num(m, 'Rough', .12), '', MP.MP_ROUGHNESS); done(m)

# rain: thousands of thin planes that fall in the vertex shader, wrapped in a box round the camera
m = mat('M_Rain', two_sided=True, blend_mode=unreal.BlendMode.BLEND_TRANSLUCENT, shading_model=unreal.MaterialShadingModel.MSM_UNLIT); m.set_editor_property('used_with_instanced_static_meshes', True)
r = ex(m, 'PerInstanceRandom'); cam = ex(m, 'CameraPositionWS'); op = ex(m, 'ObjectPositionWS')
wpo = custom(m, '''float3 box = float3(2600,1800,1200); float3 s = float3(frac(R*17.13),frac(R*91.7),frac(R*371.3))*box; s.z -= T*lerp(1350,1700,frac(R*53.1)); s.x += 0.05*s.z; float3 q = s-C; q = q-floor(q/box+0.5)*box; float3 centre = C+q; float3 look = normalize(float3(q.xy,0.001)); float3 side = float3(-look.y,look.x,0);
return centre+side*(UV.x-0.5)*0.55+float3(0.05,0.0,1)*(0.5-UV.y)*42 - WP;''', {'R': r, 'T': TM(m), 'C': cam, 'UV': UV(m), 'WP': ex(m, 'WorldPosition', world_position_shader_offset=unreal.WorldPositionIncludedOffsets.WPT_EXCLUDE_ALL_SHADER_OFFSETS)})
out(wpo, 'return', MP.MP_WORLD_POSITION_OFFSET); out(custom(m, 'return 0.18*float3(0.75,0.95,1);', {'UV': UV(m)}), 'return', MP.MP_EMISSIVE_COLOR)
out(custom(m, 'return smoothstep(0,0.3,UV.x)*smoothstep(1,0.7,UV.x)*saturate((D-60)/240)*0.22;', {'UV': UV(m), 'D': ex(m, 'PixelDepth')}, ret=T.CMOT_FLOAT1), 'return', MP.MP_OPACITY); done(m)

# steam: soft noisy sprites that rise in the vertex shader
m = mat('M_Steam', two_sided=True, blend_mode=unreal.BlendMode.BLEND_TRANSLUCENT, translucency_lighting_mode=unreal.TranslucencyLightingMode.TLM_VOLUMETRIC_NON_DIRECTIONAL); m.set_editor_property('used_with_instanced_static_meshes', True)
WX = lambda: ex(m, 'WorldPosition', world_position_shader_offset=unreal.WorldPositionIncludedOffsets.WPT_EXCLUDE_ALL_SHADER_OFFSETS); r = ex(m, 'PerInstanceRandom')
wpo = custom(m, '''float u = frac(T/4.5+R); float s = Size*lerp(0.4,1.7,u)*100; float3 c = O+float3((frac(R*31)-0.5)*40+u*30,(frac(R*77)-0.5)*40+u*45,u*(190+Size*130)); float3 f = normalize(C-c); float3 a = normalize(cross(float3(0,0,1),f)); float3 b = cross(f,a); return c+a*(UV.x-0.5)*s+b*(0.5-UV.y)*s-WP;''', {'T': TM(m), 'R': r, 'O': ex(m, 'ObjectPositionWS'), 'C': ex(m, 'CameraPositionWS'), 'UV': UV(m), 'WP': WX(), 'Size': num(m, 'Size', 1)})
out(wpo, 'return', MP.MP_WORLD_POSITION_OFFSET); out(custom(m, 'return 0.75;', {'UV': UV(m)}), 'return', MP.MP_BASE_COLOR)
o = custom(m, '''float u = frac(T/4.5+R); float2 c = UV-0.5; float q = F.n(UV*3+R*90+float2(0,T*0.25))*0.65+F.n(UV*7+R*50)*0.35; return smoothstep(0.5,0.06,length(c))*smoothstep(0.25,0.8,q)*0.3*smoothstep(0,0.2,u)*smoothstep(1,0.3,u)*saturate((D-40)/80);''', {'UV': UV(m), 'T': TM(m), 'R': r, 'D': ex(m, 'PixelDepth')}, ret=T.CMOT_FLOAT1)
fade = ex(m, 'DepthFade', fade_distance_default=40); mel.connect_material_expressions(o, '', fade, 'Opacity'); out(fade, '', MP.MP_OPACITY); done(m)

# him
m = mat('M_Shell', two_sided=True, blend_mode=unreal.BlendMode.BLEND_MASKED, tangent_space_normal=True)
LP = ex(m, 'LocalPosition') if hasattr(unreal, 'MaterialExpressionLocalPosition') else None
c = custom(m, '''float3 d = normalize(float3(UV0.x,UV0.y,UV1.x)); float crag = F.n3(d*7)*0.34+F.n3(d*19)*0.12; float hole = distance(d,normalize(float3(0.72,0.5,-0.5)))+crag-0.74; mask = hole<0?0:1;
float2 eye = float2(-0.10,0.06); float2 uv = float2(-(d.x-eye.x),-(d.y-eye.y))/0.43; float e = length(uv); float ins = (1-smoothstep(0.97,1,e))*step(d.z,0); float gr = smoothstep(0.022,0.006,F.plates(d))*(1-ins); float rim = smoothstep(0.10,0.04,abs(e-1.14))*step(d.z,0); gr *= 1-rim; float pit = F.n3(d*34); float wear = F.n3(d*5+7);
float3 a = lerp(float3(0.20,0.20,0.19),float3(0.17,0.085,0.045),smoothstep(0.55,0.8,wear*0.7+pit*0.3))*lerp(0.75,1.05,pit)*lerp(1,0.08,gr); a = lerp(a,0.035,rim); met = lerp(0.9,0.4,smoothstep(0.55,0.8,wear)); rough = clamp(0.27+pit*0.16+wear*0.22+gr*0.3,0.1,1); em = 0; if (hole<0.035){ a = float3(0.55,0.5,0.45); rough = 0.4; }
if (ins>0){ uv *= 1.04; float2 g = (uv*0.5+0.5)*21; float v = Texture2DSampleLevel(Face,FaceSampler,(floor(g)+0.5)/21,0).r; float dt = smoothstep(0.44,0.30,length(frac(g)-0.5)); a = lerp(a,0.006,ins); met = lerp(met,0,ins); rough = lerp(rough,0.08,ins); em = float3(0.72,0.95,1)*dt*(v*Power+0.012)*ins*step(length(uv),0.95); } return a;''',
 {'UV0': ex(m, 'TextureCoordinate'), 'UV1': ex(m, 'TextureCoordinate', coordinate_index=1), 'Face': texp(m, 'Face', 'rust'), 'Power': num(m, 'Power', 7)}, [('rough', T.CMOT_FLOAT1), ('met', T.CMOT_FLOAT1), ('mask', T.CMOT_FLOAT1), ('em', T.CMOT_FLOAT3)])
out(c, 'return', MP.MP_BASE_COLOR); out(c, 'rough', MP.MP_ROUGHNESS); out(c, 'met', MP.MP_METALLIC); out(c, 'mask', MP.MP_OPACITY_MASK); out(c, 'em', MP.MP_EMISSIVE_COLOR); done(m)
m = mat('M_Inner', shading_model=unreal.MaterialShadingModel.MSM_UNLIT)
c = custom(m, 'float f=0; float3 p=N*3; for(int i=0;i<4;i++){ p=p.yzx*1.5+sin(p.zxy*2.1+T*0.35+i); f+=pow(1-abs(sin(p.x*1.7)*cos(p.y)),14);} return float3(0.72,0.95,1)*(0.04+f*2);', {'N': ex(m, 'VertexNormalWS'), 'T': TM(m)}); out(c, 'return', MP.MP_EMISSIVE_COLOR); done(m)
unreal.log('NEON STEP2 DONE')
