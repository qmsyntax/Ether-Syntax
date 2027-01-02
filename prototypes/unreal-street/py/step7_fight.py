"""What the fight needs on top of the street: sounds, weapons checked, and the man's skeleton allowed to use the template's fight movements."""
import unreal, os, glob
L = unreal.EditorAssetLibrary; T = unreal.AssetToolsHelpers.get_asset_tools(); here = unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()); ts = []
for f in glob.glob(os.path.join(here, 'sounds', '*.wav')):
    k = unreal.AssetImportTask(); k.filename = f; k.destination_path = '/Game/Sound'; k.automated = True; k.replace_existing = True; k.save = True; ts.append(k)
T.import_asset_tasks(ts); r = unreal.load_asset('/Game/Sound/rain'); r.set_editor_property('looping', True); L.save_loaded_asset(r)
sk = unreal.load_asset('/Game/Characters/Mannequins/Meshes/SK_Mannequin')
if L.does_asset_exist('/Game/MetaHumans/Hero/Body/SKM_Hero_BodyMesh'):
    m = unreal.load_asset('/Game/MetaHumans/Hero/Body/SKM_Hero_BodyMesh'); s = m.get_editor_property('skeleton'); s.add_compatible_skeleton(sk); L.save_loaded_asset(s, False); unreal.log('NEON man skeleton %s accepts %s' % (s.get_path_name(), sk.get_name()))
M = unreal.load_asset('/Game/Characters/Mannequins/Meshes/SKM_Manny_Simple'); unreal.log('NEON manny body %s' % M.get_editor_property('physics_asset'))
for n in ('HandGrip_R', 'weapon_r', 'HandGrip_L'):
    q = M.find_socket(n)
    if q: unreal.log('NEON socket %s on %s at %s turn %s' % (n, q.get_editor_property('bone_name'), q.get_editor_property('relative_location'), q.get_editor_property('relative_rotation')))
A = '/Game/Characters/Mannequins/Anims/'
for p in ('Pistol/MF_Pistol_Idle_ADS', 'Pistol/MM_Pistol_Fire', 'Pistol/MM_Pistol_Reload', 'Pistol/Jog/MF_Pistol_Jog_Fwd', 'Pistol/Walk/MF_Pistol_Walk_Fwd', 'Rifle/MF_Rifle_Idle_ADS', 'Rifle/MM_Rifle_Fire', 'Rifle/Jog/MF_Rifle_Jog_Fwd', 'Rifle/Walk/MF_Rifle_Walk_Fwd', 'Rifle/HitReact/MM_HitReact_Front_Lgt_01', 'Rifle/HitReact/MM_HitReact_Front_Hvy_01', 'Unarmed/Attack/MM_ChargedAttack', 'Unarmed/Attack/MM_Attack_01', 'Unarmed/Jog/MF_Unarmed_Jog_Fwd', 'Unarmed/Jump/MM_Dash', 'Death/MM_Death_Front_01'):
    a = unreal.load_asset(A + p); unreal.log('NEON clip %-38s %.2f s additive %s root %s' % (p, a.get_play_length(), a.get_editor_property('additive_anim_type'), a.get_editor_property('enable_root_motion')) if a else 'NEON missing ' + p)
for w in ('Pistol/Meshes/SM_Pistol', 'Rifle/Meshes/SM_Rifle'):
    b = unreal.load_asset('/Game/Weapons/' + w).get_bounding_box(); unreal.log('NEON %s from %s to %s' % (w, b.min, b.max))
# see-through light for the shove, the shields and the tracers: bright at the edges, adds to what is behind it
mel = unreal.MaterialEditingLibrary; W = '/Game/Mat/M_Wave'
if L.does_asset_exist(W): L.delete_asset(W)
m = T.create_asset('M_Wave', '/Game/Mat', unreal.Material, unreal.MaterialFactoryNew()); m.set_editor_property('blend_mode', unreal.BlendMode.BLEND_ADDITIVE); m.set_editor_property('shading_model', unreal.MaterialShadingModel.MSM_UNLIT); m.set_editor_property('two_sided', False)
def ex(c, x, y, **k):
    q = mel.create_material_expression(m, getattr(unreal, 'MaterialExpression' + c), x, y)
    for a, b in k.items(): q.set_editor_property(a, b)
    return q
fr = ex('Fresnel', -700, 0, exponent=2.2, base_reflect_fraction=.05); co = ex('VectorParameter', -700, 160, parameter_name='Color', default_value=unreal.LinearColor(.25, .85, 1, 1)); po = ex('ScalarParameter', -700, 360, parameter_name='Power', default_value=3); a = ex('Multiply', -450, 60); b = ex('Multiply', -250, 120)
for x, xo, y, yi in ((fr, '', a, 'A'), (co, '', a, 'B'), (a, '', b, 'A'), (po, '', b, 'B')):
    if not mel.connect_material_expressions(x, xo, y, yi): unreal.log_error('NEON wave cannot join')
mel.connect_material_property(b, '', unreal.MaterialProperty.MP_EMISSIVE_COLOR); mel.recompile_material(m); L.save_loaded_asset(m)
unreal.log('NEON FIGHT READY')
