"""The person, the two steps Epic's servers do: the face rig (so he can speak and blink) and the skin pictures. Needs the
owner signed in to Epic: Unreal opens Epic's own sign-in page in the browser if it has no saved sign-in. Then builds him."""
import unreal, time
L = unreal.EditorAssetLibrary; S = unreal.get_editor_subsystem(unreal.MetaHumanCharacterEditorSubsystem); c = unreal.load_asset('/Game/People/Hero')
assert S.try_add_object_to_edit(c); t = time.time()
try:
    q = unreal.MetaHumanCharacterAutoRiggingRequestParams(); q.blocking = True; q.report_progress = False; q.rig_type = unreal.MetaHumanRigType.JOINTS_AND_BLEND_SHAPES
    S.request_auto_rigging(c, q); unreal.log('NEON rig asked, %.0f s' % (time.time() - t))
    q = unreal.MetaHumanCharacterTextureRequestParams(); q.blocking = True; q.report_progress = False
    S.request_texture_sources(c, q); unreal.log('NEON skin pictures: %s, %.0f s' % (c.has_high_resolution_textures, time.time() - t)); ok = S.can_build_meta_human(c, True); unreal.log('NEON ready to build: %s' % ok)
finally: S.remove_object_to_edit(c)
L.save_loaded_asset(c); unreal.log('NEON ONLINE DONE')
