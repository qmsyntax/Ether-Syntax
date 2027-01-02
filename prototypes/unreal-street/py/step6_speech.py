"""Makes the face move to the recorded line: Unreal listens to voice/line.wav and works out mouth, brows, blinks and head.
Runs on this PC, no internet. Writes /Game/Voice/Talk (the face movement) and /Game/Voice/line (the sound)."""
import unreal, bisect, os, time
L = unreal.EditorAssetLibrary; T = unreal.AssetToolsHelpers.get_asset_tools(); here = unreal.Paths.convert_relative_path_to_full(unreal.Paths.project_dir()); t = time.time()
k = unreal.AssetImportTask(); k.filename = os.path.join(here, 'voice', 'line.wav'); k.destination_path = '/Game/Voice'; k.automated = True; k.replace_existing = True; k.save = True; T.import_asset_tasks([k])
w = unreal.load_asset('/Game/Voice/line'); unreal.log('NEON line %.1f s' % w.get_editor_property('duration'))
P = '/Game/Voice/Performance'; p = unreal.load_asset(P) if L.does_asset_exist(P) else T.create_asset('Performance', '/Game/Voice', unreal.MetaHumanPerformance, unreal.MetaHumanPerformanceFactoryNew())
p.set_editor_property('input_type', unreal.DataInputType.AUDIO); p.set_editor_property('audio', w)
o = unreal.AudioDrivenAnimationSolveOverrides(); o.mood = unreal.AudioDrivenAnimationMood.ANGER; o.mood_intensity = .35; p.set_editor_property('audio_driven_animation_solve_overrides', o)
p.set_editor_property('audio_driven_animation_output_controls', unreal.AudioDrivenAnimationOutputControls.FULL_FACE); p.set_editor_property('head_movement_mode', unreal.PerformanceHeadMovementMode.CONTROL_RIG)
p.set_blocking_processing(True); r = p.start_pipeline(); unreal.log('NEON solve %s, moves %s, %.0f s' % (r, p.contains_animation_data(), time.time() - t))
sk = [a for a in L.list_assets('/Game/MetaHumans') if 'Face_Archetype_Skeleton' in a]; unreal.log('NEON face skeleton %s' % sk)
e = unreal.MetaHumanPerformanceExportAnimationSettings(); e.show_export_dialog = False; e.package_path = '/Game/Voice'; e.asset_name = 'Talk'; e.enable_head_movement = True; e.export_range = unreal.PerformanceExportRange.PROCESSING_RANGE
e.target_skeleton_or_skeletal_mesh = unreal.load_asset(sk[0]) if sk else None
a = unreal.MetaHumanPerformanceExportUtils.export_animation_sequence(p, e); unreal.log('NEON face movement %s, %.1f s' % (a, a.get_play_length() if a else 0))
# the solver hardly blinks with this voice, so he gets blinks of his own: quick shut, slower open, at uneven gaps
A = unreal.AnimationLibrary; B = [1.1, 4.3, 6.2, 9.4, 9.75, 12.3, 15.1]
def shut(x): return max([0] + [(x - b + .08) / .08 if b - .08 <= x < b else 1 if b <= x < b + .03 else 1 - (x - b - .03) / .16 if b + .03 <= x < b + .19 else 0 for b in B])
def level(ts, vs, x):  # the file keeps a key only where the value changes, so read between them
    i = bisect.bisect_right(ts, x)
    return vs[0] if i == 0 else vs[-1] if i == len(ts) else vs[i - 1] + (vs[i] - vs[i - 1]) * (x - ts[i - 1]) / max(1e-6, ts[i] - ts[i - 1])
for side in 'LR':
    k = 'CTRL_expressions_eyeBlink' + side; ts, vs = (list(q) for q in A.get_float_keys(a, k)); x = sorted(set(ts) | {i / 60 for i in range(int(a.get_play_length() * 60))})
    A.add_float_curve_keys(a, k, x, [max(level(ts, vs, q), shut(q)) for q in x])
    unreal.log('NEON blink %s: most shut %.2f before, %.2f after' % (side, max(vs), max(A.get_float_keys(a, k)[1])))
L.save_directory('/Game/Voice', False, True); unreal.log('NEON SPEECH DONE')
