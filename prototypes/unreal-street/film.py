import bpy, glob, os, sys
a = sys.argv[sys.argv.index('--') + 1:] if '--' in sys.argv else ['voice/line.wav', 'he-speaks']
here = os.path.dirname(os.path.abspath(__file__)); f = sorted(glob.glob(here + '/shots/film/*.png')); s = bpy.context.scene
e = s.sequence_editor_create(); st = e.strips
v = st.new_image('v', f[0], 1, 1)
for p in f[1:]: v.elements.append(os.path.basename(p))
v.frame_final_duration = len(f); st.new_sound('a', here + '/' + a[0], 2, 1)
s.frame_start = 1; s.frame_end = len(f); r = s.render; r.fps = 30; r.resolution_x = 1920; r.resolution_y = 1080; r.resolution_percentage = 100; s.view_settings.view_transform = 'Standard'
if hasattr(r.image_settings, 'media_type'): r.image_settings.media_type = 'VIDEO'
r.image_settings.file_format = 'FFMPEG'; g = r.ffmpeg; g.format = 'MPEG4'; g.codec = 'H264'; g.constant_rate_factor = 'HIGH'; g.audio_codec = 'AAC'; g.audio_bitrate = 192; r.filepath = here + '/pictures/' + a[1] + '.mp4'; r.use_file_extension = False
bpy.ops.render.render(animation=True); print('NEON wrote', r.filepath)
