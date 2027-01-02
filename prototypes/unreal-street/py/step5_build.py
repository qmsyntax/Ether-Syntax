"""Assembles the man as the game uses him: /Game/MetaHumans/Hero. The game pipeline at its top quality: hair in
real strands close up."""
import unreal, time
L = unreal.EditorAssetLibrary; S = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem); c = unreal.load_asset('/Game/People/Hero'); t = time.time()
assert S.try_add_object_to_edit(c)
try:
    S.assemble_for_preview(c); I = c.internal_collection.default_instance
    for s in I.get_slot_selection_data():
        sel = s.selection; n = str(sel.slot_name)
        for x in I.get_instance_parameters(unreal.MetaHumanPaletteItemPath(item_key=sel.selected_item)):
            k = str(x.name)
            if n == 'Outfits' and 'Color' in k: x.set_color(unreal.LinearColor(.022, .020, .019, 1) if 'Primary' in k else unreal.LinearColor(.05, .032, .02, 1))
            if n in ('Hair', 'Eyebrows', 'Beard', 'Mustache') and k == 'Melanin': x.set_float(.86 if n == 'Hair' else .95)
    for s in I.get_slot_selection_data():
        for x in I.get_instance_parameters(unreal.MetaHumanPaletteItemPath(item_key=s.selection.selected_item)):
            if str(x.name) == 'Melanin': unreal.log('NEON %s melanin %s' % (s.selection.slot_name, x.get_float() if hasattr(x, 'get_float') else '?'))
    unreal.log('NEON ready to build: %s' % S.can_build_meta_human(c, True))
    b = unreal.MetaHumanCharacterEditorBuildParameters(); b.pipeline_type = unreal.MetaHumanDefaultPipelineType.OPTIMIZED; b.pipeline_quality = unreal.MetaHumanQualityLevel.CINEMATIC
    b.absolute_build_path = '/Game/MetaHumans'; b.common_folder_path = '/Game/MetaHumans/Common'; b.enable_wardrobe_item_validation = False
    S.build_meta_human(character=c, params=b)
finally: S.remove_object_to_edit(c)
L.save_directory('/Game/MetaHumans', False, True); a = L.list_assets('/Game/MetaHumans'); unreal.log('NEON built %d files in %.0f s' % (len(a), time.time() - t))
for p in a:
    if '/Common/' not in p or 'Skeleton' in p or 'ABP' in p: unreal.log('NEON   %s' % p)
unreal.log('NEON BUILD DONE')
