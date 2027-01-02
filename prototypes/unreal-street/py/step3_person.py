"""The person, our own man, an adult, not a stock face. A starting face with our own shape on it, then skin,
eyes, hair. Nothing here needs the internet. Writes /Game/People/Hero."""
import unreal
L = unreal.EditorAssetLibrary; S = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem)
P = '/MetaHumanCharacter/Optional/Presets/'; W = '/MetaHumanCharacter/Optional/Grooms/Bindings/'
import math
base = 'Lorenzo'; g = lambda v, m, w: math.exp(-((v - m) / w) ** 2)
def shape(q):
    """how far one marker moves, in cm (x across, y forward, z up)"""
    x, y, z = q.x, q.y, q.z; side = 1 if x > 0 else -1; front = max(0, min(1, (y - 2) / 8)); X = abs(x); d = unreal.Vector(0, 0, 0)
    d.x += x * .075 * g(z, 160.5, 3.2)                                        # heavier jaw
    d.y += .35 * front * g(z, 160.5, 2.0); d.z -= .30 * front * g(z, 159.5, 2)  # longer, stronger chin
    d.x -= side * .30 * g(X, 6.2, 1.8) * g(z, 167, 2); d.x += side * .18 * g(X, 7.4, 1.6) * g(z, 171.8, 1.4)   # hollow cheeks under wide bones
    d.z -= .22 * front * g(z, 175, 1.3); d.y += .18 * front * g(z, 175.2, 1.2)  # low brow
    nose = g(X, 0, 2.2) * g(z, 169.5, 2.4) * front; d.y += .22 * nose; d.x += .20 * nose                       # broken once, set badly
    d.x += x * .05 * g(z, 165, 1.2) * front                                   # wider mouth
    return d
H = '/Game/People/Hero'
assert not L.does_asset_exist(H), 'delete Content/People first, before Unreal starts: a copy made in the run that deleted the old one refuses new hair'
c = L.duplicate_asset(P + base, H)
for slot, folder, item in (('Hair', 'Hair', 'WI_Hair_S_Messy'), ('Eyebrows', 'Eyebrows', 'WI_Eyebrows_M_Natural'), ('Eyelashes', 'Eyelashes', 'WI_Eyelashes_S_Fine'), ('Beard', 'Beards', 'WI_Beard_S_Stubble'), ('Mustache', 'Mustaches', 'WI_Mustache_S_Stubble'), ('Peachfuzz', 'Peachfuzz', 'WI_Peachfuzz_M_Thin')):
    w = unreal.load_asset(W + folder + '/' + item); w.get_editor_property('principal_asset'); k = c.internal_collection.try_add_item_from_wardrobe_item(slot, w)
    if k is None: unreal.log_error('NEON could not add %s (loaded: %s)' % (item, w)); continue
    c.internal_collection.default_instance.set_single_slot_selection(slot, k)
assert S.try_add_object_to_edit(c)
try:
    me = list(S.get_face_landmarks(c)); d = [shape(q) for q in me]
    S.translate_face_landmarks(c, list(range(len(d))), d); S.commit_face_state(c)
    unreal.log('NEON landmarks %d, largest move %.2f cm' % (len(d), max(x.length() for x in d)))
    sk = unreal.MetaHumanCharacterSkinSettings(); p = unreal.MetaHumanCharacterSkinProperties(); p.u = .40; p.v = .46; p.face_texture_index = 28; p.body_texture_index = 3; p.roughness = .98; sk.skin = p
    a = unreal.MetaHumanCharacterAccentRegions()
    for k, (r, s, l) in {'nose': (.60, .55, .48), 'cheeks': (.57, .54, .49), 'under_eye': (.62, .52, .40), 'ears': (.60, .55, .5), 'lips': (.50, .45, .46)}.items():
        q = unreal.MetaHumanCharacterAccentRegionProperties(); q.redness = r; q.saturation = s; q.lightness = l; setattr(a, k, q)
    sk.accents = a; S.commit_skin_settings(c, sk)
    S.assemble_for_preview(c)
    for s in c.internal_collection.default_instance.get_slot_selection_data():
        sel = s.selection; path = unreal.MetaHumanPaletteItemPath(item_key=sel.selected_item); ps = c.internal_collection.default_instance.get_instance_parameters(path)
        unreal.log('NEON wears %s: %s [%s]' % (sel.slot_name, sel.selected_item.to_asset_name_string(), ' '.join(str(x.name) for x in ps)[:160]))
        if str(sel.slot_name) in ('Hair', 'Eyebrows', 'Beard', 'Mustache'):
            for x in ps:
                if str(x.name) == 'Melanin': x.set_float(.78 if sel.slot_name == 'Hair' else .72)
                if str(x.name) == 'Redness': x.set_float(.22)
    unreal.log('NEON rig state %s, can build %s' % (S.get_rigging_state(c) if hasattr(S, 'get_rigging_state') else '?', S.can_build_meta_human(c)))
finally: S.remove_object_to_edit(c)
L.save_loaded_asset(c); unreal.log('NEON PERSON DONE')
