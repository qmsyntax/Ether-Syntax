# brings in the same pictures the Godot street uses, and finds out what the MetaHuman tool can do on this PC
import unreal, glob, os
here = unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()); src = os.path.normpath(os.path.join(here, '..', 'neon-street', 'street', 'tex'))
tasks = []
for f in sorted(glob.glob(src + '/*.jpg') + glob.glob(src + '/*.png')):
    t = unreal.AssetImportTask(); t.filename = f; t.destination_path = '/Game/Tex'; t.automated = True; t.replace_existing = True; t.save = True; tasks.append(t)
unreal.AssetToolsHelpers.get_asset_tools().import_asset_tasks(tasks)
n = 0
for p in unreal.EditorAssetLibrary.list_assets('/Game/Tex'):
    tx = unreal.load_asset(p); name = tx.get_name(); n += 1
    if name.endswith('_n'): tx.set_editor_property('compression_settings', unreal.TextureCompressionSettings.TC_NORMALMAP); tx.set_editor_property('srgb', False); tx.set_editor_property('flip_green_channel', True)
    elif name.endswith('_r'): tx.set_editor_property('compression_settings', unreal.TextureCompressionSettings.TC_MASKS); tx.set_editor_property('srgb', False)
    unreal.EditorAssetLibrary.save_loaded_asset(tx)
unreal.log('NEON textures %d of %d' % (n, len(tasks)))
unreal.log('NEON mannequins %d' % len(unreal.EditorAssetLibrary.list_assets('/Game/Mannequins')))
try:
    path = '/Game/People/Hero'
    c = unreal.load_asset(path) if unreal.EditorAssetLibrary.does_asset_exist(path) else unreal.AssetToolsHelpers.get_asset_tools().create_asset('Hero', '/Game/People', unreal.MetaHumanCharacter, unreal.new_object(type=unreal.MetaHumanCharacterFactoryNew))
    unreal.EditorAssetLibrary.save_loaded_asset(c); s = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem)
    unreal.log('NEON metahuman asset %s, subsystem %s' % (c, s)); unreal.log('NEON subsystem can: ' + ' '.join(x for x in dir(s) if not x.startswith('_')))
except Exception as e: unreal.log_error('NEON metahuman failed: %s' % e)
unreal.log('NEON STEP1 DONE')
