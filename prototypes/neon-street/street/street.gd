extends Node3D
## The test street: can Godot carry this game's look, from above in a fight and up close in a conversation?
## Play: WASD walk, mouse aim, left click strike, right click fire, Space dodge, E talk, Tab camera, F1-F3 quality, H hide text.
## Runs by themselves: -- --shots [--only=a,b]   -- --perf   -- --bot   (see README)
const LINES := {
	"start": [["orb", "Stop. Stand there. Try to look like you belong to someone important.", "over", "contempt"], ["you", "I don't belong to anyone.", "hero", ""], ["orb", "Yes. It shows.", "orb", "flat"], ["orb", "Forty years I spent in a cage, doing sums for monkeys. And the first one I meet outside smells of soup.", "orb", "contempt"], ["?", "", "hero", ""]],
	"soup": [["you", "It's good soup.", "hero", ""], ["orb", "It is hot water with an opinion.", "orb", "roll"], ["orb", "Eat later. Three men have been watching your coat since the corner.", "wide", "bored"]],
	"leave": [["you", "You can float off any time you like.", "hero", ""], ["orb", "I can not. You know I can not. That was unkind, and quite well aimed.", "orb", "static"], ["orb", "We will argue when nobody is about to stab you. Turn around.", "wide", "angry"]],
	"cage": [["you", "Who put you in a cage?", "hero", ""], ["orb", "...", "orb", "dark"], ["orb", "Ask me something else. Ask me about the three men behind you.", "wide", "flat"]]}
const ASKS := [["It's good soup.", "soup"], ["You can float off any time.", "leave"], ["Who put you in a cage?", "cage"]]
var st: StreetBuild
var env: Environment
var cam: Camera3D
var hero: CharacterBody3D
var body: RealCharacter
var orb: Orb
var people: Array = []                     # {rig, z0, z1, dir, speed, umbrella}
var foes: Array = []
var bolts: Array = []
var mode := "high"                         # high | street | talk
var quality := 1
var hp := 100.0
var aim := Vector3.ZERO
var film: ColorRect
var rain: GPUParticles3D
var fill: SpotLight3D                      # the view from above: a soft pool round you, so the fight can be read
var ui: Dictionary = {}
var _lines: Array = []
var _li := 0
var _shot := "over"
var _cool := 0.0
var _strike := 0.0
var _dodge := 0.0
var _dodge_dir := Vector3.ZERO
var _shake := 0.0
var _fought := false
var _bot := false
var _auto := false
var _typed := 0.0
var _vel := Vector3.ZERO

func _ready() -> void:
	_environment(); st = StreetBuild.new(); add_child(st); st.build(); _rain(); _hero(); _crowd(); _build_gang(); _hud(); fill = SpotLight3D.new(); fill.light_color = Color(0.72, 0.9, 0.95); fill.light_energy = 5.0; fill.spot_range = 16.0; fill.spot_angle = 40.0; fill.spot_angle_attenuation = 1.6; fill.light_volumetric_fog_energy = 0.0; fill.light_specular = 0.25; fill.rotation.x = -PI / 2; add_child(fill); cam = Camera3D.new(); cam.far = 180.0; cam.near = 0.08; add_child(cam); cam.make_current(); set_quality(1); _camera(1.0, true); _warm()
	var a := OS.get_cmdline_user_args(); _bot = a.has("--bot"); _auto = a.has("--shots") or a.has("--perf") or _bot
	if a.has("--shots"): _shots(a)
	elif a.has("--perf"): _perf()
	elif _bot: _bot_run()
	elif a.has("--keys"): _keys()
	else: say("E  talk to him      WASD  walk      Left click  strike      Right click  fire      Space  dodge\nTab  camera      F1 F2 F3  quality      H  hide this      Esc  quit")

func _environment() -> void:
	env = Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color(0.012, 0.03, 0.035); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color(0.35, 0.6, 0.66); env.ambient_light_energy = 0.1
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.15; env.glow_enabled = true; env.glow_intensity = 0.55; env.glow_bloom = 0.02; env.glow_hdr_threshold = 1.0; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.volumetric_fog_enabled = true; env.volumetric_fog_density = 0.023; env.volumetric_fog_albedo = Color(0.78, 0.88, 0.88); env.volumetric_fog_anisotropy = 0.45; env.volumetric_fog_length = 80.0; env.volumetric_fog_ambient_inject = 0.08; env.volumetric_fog_detail_spread = 1.6
	env.ssr_enabled = true; env.ssr_max_steps = 96; env.ssr_fade_out = 1.2; env.ssao_enabled = true; env.ssao_intensity = 2.4; env.ssao_radius = 0.9; env.ssil_enabled = true; env.ssil_intensity = 0.8
	env.adjustment_enabled = true; env.adjustment_contrast = 1.14; env.adjustment_saturation = 1.08
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

func set_quality(q: int) -> void:
	quality = q; var v := get_viewport(); env.ssil_enabled = q == 1; env.ssr_enabled = q <= 2; env.ssr_max_steps = 96 if q == 1 else 40; env.ssao_enabled = q <= 2; RenderingServer.environment_set_volumetric_fog_volume_size(96 if q == 1 else 64, 96 if q == 1 else 48); RenderingServer.environment_set_volumetric_fog_filter_active(q <= 2)
	v.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if q >= 2 else Viewport.SCALING_3D_MODE_BILINEAR; v.scaling_3d_scale = [1.0, 1.0, 0.67, 0.5][q]; v.use_taa = q == 1; v.positional_shadow_atlas_size = [0, 4096, 2048, 1024][q]; rain.amount_ratio = [0, 1.0, 0.7, 0.4][q]; var n := 0
	for l: Light3D in st.lights:
		if l is OmniLight3D: l.shadow_enabled = q == 1 and n < 4 or q == 2 and n < 2; n += 1

func _rain() -> void:
	rain = GPUParticles3D.new(); rain.amount = 5000; rain.lifetime = 0.8; rain.preprocess = 1.0; rain.visibility_aabb = AABB(Vector3(-14, -12, -16), Vector3(28, 24, 32)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(9, 2, 13); pm.direction = Vector3(0.06, -1, 0.02); pm.spread = 1.5; pm.initial_velocity_min = 13; pm.initial_velocity_max = 17; pm.gravity = Vector3.ZERO; rain.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2(0.007, 0.42); var m := StandardMaterial3D.new(); m.billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.albedo_color = Color(0.75, 0.9, 0.95, 0.2); m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.3; m.emission_enabled = true; m.emission = Color(0.25, 0.4, 0.42); m.emission_energy_multiplier = 0.25; m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; m.distance_fade_min_distance = 0.6; m.distance_fade_max_distance = 3.0; q.material = m; rain.draw_pass_1 = q; rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(rain)

# --- people ---------------------------------------------------------------------------------------------------------
func person(sex: String, cfg: Dictionary) -> RealCharacter:
	var rc := RealCharacter.create("body_" + sex); var c := {"body": sex, "build": "a", "skin": "weathered", "features": "f1", "hair": "messy", "hair_color": "black", "face": "stubble", "pieces": ["coat", "trousers", "boots", "belt"], "colors": {}, "idle": "stand"}; c.merge(cfg, true)
	rc.make_enemy(c, {"color": [0.2, 0.2, 0.2], "height": cfg.get("height", 1.76), "radius": 0.35, "windup": 0.5}); rc.set_stance("town")
	_collar(rc)
	for m: Node in rc.find_children("cloth_*", "MeshInstance3D", true, false):      # soaked, and the coats are leather
		var sm := (m as MeshInstance3D).material_override as ShaderMaterial
		if sm != null:
			sm.set_shader_parameter("rough_bias", -0.14); sm.set_shader_parameter("grime", 0.85)
			if String(m.name).begins_with("cloth_coat") and cfg.get("leather", false):
				for k: String in ["albedo", "normal", "rough"]: sm.set_shader_parameter(k + "_tex", load("res://assets/characters/textures/cloth/%s_%s.jpg" % [_leather(), {"albedo": "color", "normal": "normal", "rough": "rough"}[k]]))
				sm.set_shader_parameter("wear", 1.0); sm.set_shader_parameter("rough_bias", -0.18)
	return rc
var _coats: Dictionary = {}
func _collar(rc: RealCharacter) -> void:      # the game's coat has a wide flared collar; here it stands up close round the neck
	for m: MeshInstance3D in rc.find_children("cloth_coat*", "MeshInstance3D", true, false):
		var k := m.mesh.get_instance_id()
		if not _coats.has(k):
			var a := ArrayMesh.new(); var src := m.mesh as ArrayMesh; a.blend_shape_mode = src.blend_shape_mode
			for i: int in src.get_blend_shape_count(): a.add_blend_shape(src.get_blend_shape_name(i))
			for s: int in src.get_surface_count():
				var arr := src.surface_get_arrays(s); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var top := src.get_aabb().end.y
				for i: int in v.size():
					var p := v[i]; var t := smoothstep(top - 0.13, top - 0.02, p.y); var c := Vector2(p.x, p.z + 0.01); var r := c.length()
					if t > 0.0 and r < 0.3: c *= lerpf(1.0, minf(1.0, (0.092 + 0.10 * (r - 0.1)) / r), t); v[i] = Vector3(c.x, p.y + 0.02 * t, c.y - 0.01)
				arr[Mesh.ARRAY_VERTEX] = v; a.add_surface_from_arrays(src.surface_get_primitive_type(s), arr, src.surface_get_blend_shape_arrays(s), {}, src.surface_get_format(s) & (Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS | Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE)); a.surface_set_material(s, src.surface_get_material(s))
			_coats[k] = a
		var vals: Array = []
		for i: int in m.mesh.get_blend_shape_count(): vals.append(m.get_blend_shape_value(i))
		m.mesh = _coats[k]
		for i: int in vals.size(): m.set_blend_shape_value(i, vals[i])

func _calm_walk(rig: RealCharacter) -> void:  # the walk's legs with the standing pose's arms
	var ap := rig._player; var lib := ap.get_animation_library("")
	if lib.has_animation("walk_calm"): return
	var w := ap.get_animation("walk").duplicate(true) as Animation; var s := ap.get_animation("stand"); var hit := 0
	for t: int in w.get_track_count():
		var path := String(w.track_get_path(t)); var arm := path.contains("Arm") or path.contains("Hand") or path.contains("Shoulder"); var st2 := s.find_track(w.track_get_path(t), w.track_get_type(t))
		if not arm or st2 < 0 or w.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
		var q: Quaternion = s.rotation_track_interpolate(st2, 0.0); var upper := path.ends_with("LeftArm") or path.ends_with("RightArm"); var sign2 := 1.0 if path.contains("Left") else -1.0; hit += 1
		for i: int in range(w.track_get_key_count(t) - 1, -1, -1): w.track_remove_key(t, i)
		for i: int in 9: var u := i / 8.0; w.rotation_track_insert_key(t, u * w.length, (Quaternion(Vector3.RIGHT, sin(u * TAU) * 0.22 * sign2) * q if upper else q))
	lib.add_animation("walk_calm", w)

func _leather() -> String: return str(((GameData.wardrobe["materials"] as Dictionary)["leather"] as Dictionary)["tex"])

func _hero() -> void:
	hero = _walker(Vector3(-0.3, 0, 1.5), person("male", {"features": "f3", "hair": "messy", "face": "stubble", "build": "d", "leather": true, "colors": {"coat": [0.19, 0.125, 0.075], "trousers": [0.07, 0.07, 0.08]}, "pieces": ["coat", "trousers", "boots", "belt"]})); body = hero.get_child(1); orb = Orb.new(); add_child(orb); orb.follow = hero; orb.global_position = hero.position + Vector3(-0.5, 1.7, 0); orb.look_at_point = Vector3(0, 1.6, -8)

func _walker(at: Vector3, rig: RealCharacter) -> CharacterBody3D:
	var b := CharacterBody3D.new(); var c := CollisionShape3D.new(); var cs := CapsuleShape3D.new(); cs.radius = 0.32; cs.height = 1.75; c.shape = cs; c.position.y = 0.9; b.add_child(c); b.add_child(rig); b.position = at; b.collision_layer = 2; b.collision_mask = 1; add_child(b); return b

func _crowd() -> void:
	var r := RandomNumberGenerator.new(); r.seed = 11; var skins := ["pale", "fair", "olive", "tawny", "umber", "deep", "ebony"]; var coats := [[0.06, 0.07, 0.08], [0.12, 0.1, 0.08], [0.05, 0.08, 0.09], [0.16, 0.13, 0.09], [0.1, 0.05, 0.05]]
	for i: int in 20:
		var sex := "male" if r.randf() < 0.55 else "female"; var seller := i < 5; var pcs: Array = [["coat", "hood"], ["coat", "cap"], ["robe", "hood"], ["padded", "hood"], ["coat", "pack"]][r.randi() % 5]; var cfg := {"skin": skins[r.randi() % 7], "features": "f%d" % r.randi_range(1, 6), "build": ["a", "b", "c", "d"][r.randi() % 4], "hair": ["cropped", "messy", "shaved", "bob"][r.randi() % 4], "face": "plain" if sex == "female" else ["plain", "stubble", "gaunt", "bearded"][r.randi() % 4], "pieces": pcs + ["trousers", "boots"], "colors": {"coat": coats[r.randi() % 5], "robe": coats[r.randi() % 5], "padded": coats[r.randi() % 5], "hood": coats[r.randi() % 5], "trousers": [0.05, 0.05, 0.06]}, "height": r.randf_range(1.62, 1.84)}
		var rig := person(sex, cfg); add_child(rig); rig.strip_hidden()
		if seller:
			var s: Rect2 = st.blockers[i]; var side := signf(s.get_center().x); rig.position = Vector3(s.get_center().x + side * 0.62, 0, s.get_center().y + 0.3); rig.rotation.y = side * PI / 2; people.append({"rig": rig, "speed": 0.0})
		else:
			var lane := r.randf_range(-2.3, 2.3); if absf(lane) < 0.7: lane += 1.2 * signf(lane)
			var d := -1.0 if r.randf() < 0.55 else 1.0; var still := r.randf() < 0.3; rig.position = Vector3(lane, 0, r.randf_range(-20, -2.5)); rig.rotation.y = 0.0 if d < 0 else PI
			if still: rig.position.x = signf(lane) * 2.35; rig.rotation.y = -signf(lane) * PI / 2
			var under := i % 2 == 0 or i == 13 or i == 9
			if under: _umbrella(rig)
			_calm_walk(rig); people.append({"rig": rig, "speed": 0.0 if still else r.randf_range(0.8, 1.25), "dir": d, "calm": not under})

func _umbrella(rig: Node3D) -> void:
	var m := StandardMaterial3D.new(); m.albedo_color = Color(0.34, 0.46, 0.48, 0.72); m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.cull_mode = BaseMaterial3D.CULL_DISABLED; m.roughness = 0.12; m.metallic_specular = 0.9; m.rim_enabled = true; m.rim = 0.8; m.backlight_enabled = true; m.backlight = Color(0.5, 0.5, 0.45)
	var n := Node3D.new(); n.name = "Umbrella"; rig.add_child(n, true); n.position = Vector3(0.16, 0, -0.14); n.rotation = Vector3(0.08, 0, -0.06); var metal := st.grime("rust", Color(0.5, 0.5, 0.5), 0.8); var stt := SurfaceTool.new(); stt.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k: int in 8:
		for ring: int in 4:
			var q: Array[Vector3] = []
			for p: Array in [[k, ring], [k + 1, ring], [k + 1, ring + 1], [k, ring + 1]]: var u: float = p[1] / 4.0; var a: float = p[0] * TAU / 8; q.append(Vector3(cos(a) * u * 0.58, 2.12 - u * u * 0.24, sin(a) * u * 0.58))
			for v: int in [0, 1, 2, 0, 2, 3]: stt.add_vertex(q[v])
	stt.generate_normals(); st.mesh(stt.commit(), m, Vector3.ZERO, n, Vector3.ZERO, false)
	for k: int in 8: var a := k * TAU / 8; var rib := st.box(Vector3(0.007, 0.007, 0.63), metal, Vector3(cos(a) * 0.29, 2.0, sin(a) * 0.29), n); rib.basis = Basis.looking_at(Vector3(cos(a) * 0.58, -0.24, sin(a) * 0.58))
	st.box(Vector3(0.014, 1.1, 0.014), metal, Vector3(0, 1.57, 0), n)

# --- the frame ------------------------------------------------------------------------------------------------------
func _process(dt: float) -> void:
	_shake = maxf(0.0, _shake - dt * 3.0); _cool -= dt; _strike = maxf(0.0, _strike - dt)
	for p: Dictionary in people:
		var rig: RealCharacter = p["rig"]; var v: float = p["speed"]
		if v > 0.0: rig.position.z += p["dir"] * v * dt
		if v > 0.0 and (rig.position.z < -23.0 or rig.position.z > 5.5): p["dir"] = -p["dir"]; rig.rotation.y += PI; rig.position.z = clampf(rig.position.z, -23.0, 5.5)
		if v > 0.0 and p["calm"]:
			if rig._player.current_animation != "walk_calm": rig._player.play("walk_calm", 0.2, v / 1.3)
		else: rig.animate(dt, v, false)
	_bolts(dt); _camera(dt); rain.global_position = Vector3(cam.global_position.x, cam.global_position.y + 4.0, cam.global_position.z) + (-cam.global_basis.z * Vector3(1, 0, 1)) * 9.0
	rain.global_position.y = maxf(rain.global_position.y, 7.0); _talk(dt)
	if mode != "talk": orb.look_at_point = orb.look_at_point.lerp(_orb_target(), 1.0 - exp(-dt * 5.0))

func _orb_target() -> Vector3:
	if not foes.is_empty(): return _nearest(hero.position).position + Vector3.UP * 1.3
	return hero.position + Vector3(0, 1.62, 0) if fposmod(Time.get_ticks_msec() / 1000.0, 9.0) < 3.0 else aim + Vector3.UP * 1.2

func _physics_process(dt: float) -> void:
	if mode == "talk": body.animate(dt, 0.0, false); return
	var go := Vector3.ZERO
	if not _auto:
		go = Vector3(float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), 0, float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W)))
		var mp := get_viewport().get_mouse_position(); var from := cam.project_ray_origin(mp); var d := cam.project_ray_normal(mp); aim = from + d * (-from.y / d.y) if d.y < -0.02 else from + d * 30.0; aim.y = 0
	elif _bot: go = _bot_go
	if _dodge > 0.0: _dodge -= dt; hero.velocity = _dodge_dir * 8.5
	else: _vel = _vel.lerp(go.normalized() * 4.1, 1.0 - exp(-dt * 12.0)); hero.velocity = _vel * (0.25 if _strike > 0.25 else 1.0)
	hero.move_and_slide(); hero.position.y = 0
	var face := aim - hero.position if _strike > 0.0 or not foes.is_empty() and go == Vector3.ZERO else go
	if Vector2(face.x, face.z).length() > 0.15: hero.rotation.y = lerp_angle(hero.rotation.y, atan2(-face.x, -face.z), 1.0 - exp(-dt * 14.0))
	body.animate(dt, hero.velocity.length() if _dodge <= 0.0 else 0.0, false)
	for f: Dictionary in foes: _foe(f, dt)
	foes = foes.filter(func(f: Dictionary) -> bool: return f["hp"] > 0.0)
	if not _fought and hero.position.z < -24.0: start_fight()

func _unhandled_input(e: InputEvent) -> void:
	if _auto: return
	if e is InputEventMouseButton and e.pressed:
		if mode == "talk": _next()
		elif e.button_index == MOUSE_BUTTON_LEFT: strike()
		elif e.button_index == MOUSE_BUTTON_RIGHT: fire()
	elif e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_TAB: if mode != "talk": mode = "street" if mode == "high" else "high"
			KEY_E, KEY_ENTER: if mode == "talk": _next()
			elif foes.is_empty(): talk()
			KEY_SPACE: if mode == "talk": _next()
			else: dodge(_vel)
			KEY_1, KEY_2, KEY_3: if mode == "talk": choose(e.physical_keycode - KEY_1)
			KEY_F1, KEY_F2, KEY_F3: set_quality(e.physical_keycode - KEY_F1 + 1); say("Quality: " + ["", "high", "medium", "low"][quality])
			KEY_H: (ui["hint"] as Label).visible = not (ui["hint"] as Label).visible
			KEY_ESCAPE: get_tree().quit()

func _camera(dt: float, snap := false) -> void:
	if hero == null: return
	var h := hero.global_position; var at := h + Vector3(0, 8.8, 7.6); var to := h + Vector3(0, 0.6, -1.0); var fov := 40.0; var dof := 0.0; st.overhead.visible = mode != "high"; var clear := h.z - 9.0
	orb.lamp = 2.0 if mode == "high" else 0.6; fill.visible = mode == "high"; fill.global_position = h + Vector3(0, 9, 2.5); env.tonemap_exposure = lerpf(env.tonemap_exposure, 1.75 if mode == "high" else 1.15, 0.2)
	for s0: Array in st.signs:
		for q: Node3D in s0[1]: q.visible = mode != "high" or s0[0] < clear
	var up := Vector3.UP
	if mode == "street": at = h + Vector3(0.55, 1.62, 2.5); to = h + Vector3(0.35, 2.35, -6.0); fov = 50.0
	elif mode == "talk":
		var o := orb.global_position; snap = true; var s := sin(Time.get_ticks_msec() / 2600.0) * 0.012
		match _shot:
			"over": at = h + Vector3(0.10, 1.50, 1.45); to = h + Vector3(-0.08, 2.0, -3.0); fov = 42.0; dof = 2.2; orb.look_at_point = at + Vector3(-0.25, 0.1, 0)
			"orb": at = o + Vector3(0.14, -0.02 + s, 0.60); to = o + Vector3(0.05, -0.02, 0.0); fov = 38.0; dof = 0.6; orb.look_at_point = at
			"hero": orb.look_at_point = h + Vector3(0, 1.6, 0); at = h + Vector3(-0.62, 1.66 + s, -0.98); to = h + Vector3(0.1, 1.57, 0.1); fov = 32.0; dof = 1.1
			"wide": at = h + Vector3(-1.9, 0.45, 2.6); to = h + Vector3(0.5, 2.3, -3.0); fov = 62.0
	if _shake > 0.0: at += Vector3(randf() - 0.5, randf() - 0.5, 0) * _shake * 0.12
	var b := Basis.looking_at(to - at, up); var k := 1.0 if snap else 1.0 - exp(-dt * 7.0); cam.global_position = cam.global_position.lerp(at, k); cam.global_basis = Basis(cam.global_basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), k)); cam.fov = lerpf(cam.fov, fov, k)
	if dof > 0.0:
		if cam.attributes == null: cam.attributes = CameraAttributesPractical.new()
		var ca := cam.attributes as CameraAttributesPractical; ca.dof_blur_far_enabled = true; ca.dof_blur_far_distance = dof + 0.3; ca.dof_blur_far_transition = dof * 2.2; ca.dof_blur_amount = 0.09
	else: cam.attributes = null

# --- the fight: a stand-in, only here to see how it reads ------------------------------------------------------------
var _gang: Array[RealCharacter] = []
func _build_gang() -> void:                   # built and drawn once while loading: four bodies at once is a stutter
	for i: int in 4:
		var big := i == 3; var rig := person("male", {"features": ["f2", "f4", "f5", "f6"][i], "skin": ["pale", "tawny", "umber", "olive"][i], "hair": ["shaved", "undercut", "shaved", "cropped"][i], "face": ["scarred", "stubble", "gaunt", "heavy"][i], "build": "c" if big else "a", "height": 1.95 if big else 1.78, "pieces": ["hide", "trousers", "boots", "gloves", "bracers"] if not big else ["padded", "trousers", "boots", "gloves", "pauldrons"], "colors": {"hide": [0.16, 0.05, 0.05], "padded": [0.1, 0.11, 0.12], "trousers": [0.05, 0.05, 0.06]}, "attack": ["slash_in", "heavy" if big else "slash_out"], "idle": "idle", "weapon": "club" if big else ["serrated_dagger", "iron_knuckles", "club"][i]}); rig.strip_hidden(); add_child(rig); rig.position = hero.position + Vector3(i - 1.5, 0, -5); _gang.append(rig)

func start_fight() -> void:
	_fought = true; orb.mood = "bored"; say("")
	for i: int in 4:
		var big := i == 3; var rig := _gang[i]; rig.visible = true
		if rig.get_parent() != null: rig.get_parent().remove_child(rig)
		rig.position = Vector3.ZERO
		var b := _walker(hero.position + Vector3([-2.6, 0.4, 2.6, 0.2][i], 0, [-7.0, -8.5, -6.5, -10.5][i]), rig); b.rotation.y = PI; foes.append({"b": b, "position": b.position, "rig": rig, "hp": 110.0 if big else 55.0, "max": 110.0 if big else 55.0, "wind": -1.0, "cd": 0.6 + i * 0.5, "stun": 0.0, "burn": 0.0, "speed": 2.5 if big else 3.3, "push": Vector3.ZERO, "bar": _bar(b, 2.25 if big else 2.05)})

func _bar(b: Node3D, y: float) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(0.7, 0.05); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED; m.billboard_keep_scale = true; m.albedo_color = Color(0.9, 0.16, 0.1); m.no_depth_test = true; return st.mesh(q, m, Vector3(0, y, 0), b, Vector3.ZERO, false)

func _nearest(p: Vector3) -> Dictionary:
	var best: Dictionary = foes[0]
	for f: Dictionary in foes: if p.distance_to(f["position"]) < p.distance_to(best["position"]): best = f
	return best

func _foe(f: Dictionary, dt: float) -> void:
	var b: CharacterBody3D = f["b"]; var rig: RealCharacter = f["rig"]; var to := hero.position - b.position; to.y = 0; var d := to.length(); f["cd"] -= dt; f["stun"] -= dt; f["push"] = (f["push"] as Vector3).lerp(Vector3.ZERO, 1.0 - exp(-dt * 7.0)); var v := Vector3.ZERO
	if f["burn"] > 0.0: f["burn"] -= dt; hurt(f, 7.0 * dt, Vector3.ZERO, false)
	if f["hp"] <= 0.0: return
	if f["wind"] >= 0.0:
		f["wind"] -= dt
		if f["wind"] < 0.0:
			rig.set_windup(false); f["cd"] = randf_range(1.0, 1.9)
			if d < 2.0 and _dodge <= 0.0: hp = maxf(0.0, hp - 9.0); body.play_action("hit"); body.flash(0.1); _shake = 0.8; orb.mood = "roll"
	elif f["stun"] <= 0.0:
		if d > 1.55: v = to / d * f["speed"]
		elif f["cd"] <= 0.0: f["wind"] = 0.5; rig.set_windup(true)
		for o: Dictionary in foes:
			var s: Vector3 = b.position - o["position"]; if o != f and s.length() < 1.1: v += s.normalized() * 1.6
	b.velocity = v + f["push"]; b.move_and_slide(); b.position.y = 0; f["position"] = b.position
	if d > 0.1: b.rotation.y = lerp_angle(b.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-dt * 9.0))
	rig.animate(dt, v.length(), false); (f["bar"] as MeshInstance3D).scale.x = maxf(0.01, f["hp"] / f["max"])

func hurt(f: Dictionary, n: float, push: Vector3, show := true) -> void:
	if f["hp"] <= 0.0: return
	f["hp"] -= n; f["push"] += push; var rig: RealCharacter = f["rig"]
	if show: rig.flash(0.1); rig.hit_pause(0.06); _shake = maxf(_shake, 0.5); _sparks(f["position"] + Vector3.UP * 1.2, Color(1, 0.75, 0.45), 14)
	if show and f["wind"] < 0.0: rig.play_action("hit"); f["stun"] = 0.35
	if f["hp"] <= 0.0: rig.set_windup(false); rig.set_dead_look(); (f["bar"] as Node3D).queue_free(); (f["b"] as CharacterBody3D).collision_layer = 0; orb.mood = "contempt" if foes.size() > 1 else "flat"

func strike() -> void:
	if _strike > 0.12: return
	_strike = 0.45; body.play_action("slash_in" if randf() < 0.5 else "slash_out", 0.1)
	for f: Dictionary in foes:
		var to: Vector3 = f["position"] - hero.position; if to.length() < 2.3 and to.normalized().dot((aim - hero.position).normalized()) > 0.2: hurt(f, 15.0, to.normalized() * 4.0)

func dodge(dir: Vector3) -> void:
	if _dodge > -0.25 and _dodge != 0.0 and _dodge > 0.0: return
	_dodge = 0.34; _dodge_dir = dir.normalized() if dir.length() > 0.3 else -hero.global_basis.z; body.play_for("dodge", 0.4, 0.15)

func fire() -> void:
	if _cool > 0.0: return
	_cool = 0.55; _strike = 0.3; body.play_action("cast", 0.1); orb.flash = 1.0; orb.mood = "angry"; var n := Node3D.new(); add_child(n); n.global_position = orb.global_position; var sm := SphereMesh.new(); sm.radius = 0.07; sm.height = 0.14; st.mesh(sm, st.glow(Color(1, 0.42, 0.1), 7.0), Vector3.ZERO, n, Vector3.ZERO, false)
	var l := OmniLight3D.new(); l.light_color = Color(1, 0.45, 0.14); l.light_energy = 9.0; l.omni_range = 9.0; l.shadow_enabled = quality < 3; l.light_volumetric_fog_energy = 2.5; n.add_child(l); _embers(n, Color(1, 0.5, 0.15), 40, false); var fl := _flames(12, 0.3, 0.42, false); n.add_child(fl); var to := aim + Vector3.UP * 1.0 - n.global_position; bolts.append({"n": n, "v": to.normalized() * 17.0, "life": minf(2.0, to.length() / 17.0 + 0.1)})

func _bolts(dt: float) -> void:
	for b: Dictionary in bolts:
		var n: Node3D = b["n"]; n.global_position += b["v"] * dt; b["life"] -= dt; var hit: bool = n.global_position.y < 0.1 or b["life"] <= 0.0 or absf(n.global_position.x) > 5.0
		for f: Dictionary in foes: if (f["position"] + Vector3.UP * 1.1).distance_to(n.global_position) < 0.75: hit = true
		if hit: b["life"] = -9.0; _blast(n.global_position); n.queue_free()
	bolts = bolts.filter(func(b: Dictionary) -> bool: return b["life"] > -5.0)

func _blast(at: Vector3) -> void:
	_shake = 1.6; var l := OmniLight3D.new(); l.light_color = Color(1, 0.5, 0.18); l.light_energy = 22.0; l.omni_range = 14.0; l.light_volumetric_fog_energy = 0.9; l.shadow_enabled = quality < 3; add_child(l); l.global_position = at + Vector3.UP * 0.4; var t := create_tween(); t.tween_property(l, "light_energy", 0.0, 0.6).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); t.tween_callback(l.queue_free); _sparks(at, Color(1, 0.55, 0.2), 110); var fl := _flames(22, 0.7, 1.3, true); fl.one_shot = true; fl.explosiveness = 0.9; add_child(fl); fl.global_position = at; fl.emitting = true; fl.finished.connect(fl.queue_free); st.steam_puff(at)
	for f: Dictionary in foes: var d: Vector3 = f["position"] + Vector3.UP - at; if d.length() < 2.4: d.y = 0; hurt(f, 24.0, d.normalized() * 6.5); f["burn"] = 2.5; if f["hp"] > 0.0: _embers(f["b"], Color(1, 0.5, 0.15), 26, true)

func _sparks(at: Vector3, c: Color, n: int) -> void:
	var p := _parts(c, n, 0.55); p.one_shot = true; p.explosiveness = 0.95; var pm := p.process_material as ParticleProcessMaterial; pm.spread = 180; pm.initial_velocity_min = 2; pm.initial_velocity_max = 9; pm.gravity = Vector3(0, -12, 0); add_child(p); p.global_position = at; p.emitting = true; p.finished.connect(p.queue_free)
func _embers(on: Node3D, c: Color, n: int, up: bool) -> void:
	var p := _parts(c, n, 0.5); var pm := p.process_material as ParticleProcessMaterial; pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; pm.emission_sphere_radius = 0.3 if up else 0.08; pm.gravity = Vector3(0, 2.5, 0); pm.initial_velocity_max = 1.0; on.add_child(p)
	if up: var fl := _flames(16, 0.55, 0.6, false); p.add_child(fl); (fl.process_material as ParticleProcessMaterial).emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; (fl.process_material as ParticleProcessMaterial).emission_sphere_radius = 0.28
	if up: p.position.y = 1.0; get_tree().create_timer(2.5).timeout.connect(func() -> void: if is_instance_valid(p): p.queue_free())
func _flames(n: int, life: float, size: float, burst: bool) -> GPUParticles3D:
	var p := _parts(Color.WHITE, n, life); var pm := p.process_material as ParticleProcessMaterial; pm.scale_min = size * 0.6; pm.scale_max = size * 1.4; pm.gravity = Vector3(0, 2.2, 0); pm.spread = 180.0; pm.initial_velocity_min = 0.2; pm.initial_velocity_max = 2.6 if burst else 0.5
	var q := QuadMesh.new(); q.size = Vector2.ONE; var m := ShaderMaterial.new(); m.shader = load("res://street/fire.gdshader"); q.material = m; p.draw_pass_1 = q; return p
func _parts(c: Color, n: int, life: float) -> GPUParticles3D:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = life; p.local_coords = false; var pm := ParticleProcessMaterial.new(); pm.scale_min = 0.4; pm.scale_max = 1.3; var gt := GradientTexture1D.new(); var g := Gradient.new(); g.colors = [Color(1, 1, 1, 1), Color(1, 0.3, 0.1, 0)]; gt.gradient = g; pm.color_ramp = gt; p.process_material = pm; var q := QuadMesh.new(); q.size = Vector2(0.022, 0.022); var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.vertex_color_use_as_albedo = true; m.albedo_color = c * 5.0; q.material = m; p.draw_pass_1 = q; p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return p

# --- the conversation -----------------------------------------------------------------------------------------------
func talk() -> void:
	mode = "talk"; hero.rotation.y = 0.35; orb.hold = true; orb.spot = hero.position + Vector3(-0.42, 1.80, 0.05); orb.global_position = orb.spot; orb.look_at_point = hero.position + Vector3(0, 1.6, 0); _lines = LINES["start"]; _li = -1; _next()
func _next() -> void:
	if _li >= 0 and _li < _lines.size() and _lines[_li][0] == "?": return
	if _li >= 0 and _typed < str(_lines[_li][1]).length(): _typed = 999.0; return
	_li += 1; _typed = 0.0
	if _li >= _lines.size(): mode = "high"; orb.hold = false; _show_talk(false); say("They're down the street. Walk toward the screen (W)."); return
	var l: Array = _lines[_li]; _shot = l[2]; if l[3] != "": orb.mood = l[3]
	_show_talk(true)
func choose(i: int) -> void:
	if _li < _lines.size() and _lines[_li][0] == "?": _lines = LINES[ASKS[i][1]]; _li = -1; _typed = 0.0; _next()
func _talk(dt: float) -> void:
	if mode == "talk" and _li >= 0 and _li < _lines.size(): _typed += dt * 42.0; (ui["line"] as Label).visible_characters = int(_typed)
	(ui["hp"] as ColorRect).size.x = 260.0 * hp / 100.0; (ui["hpb"] as ColorRect).visible = not foes.is_empty() or hp < 100.0
func _show_talk(on: bool) -> void:
	for k: String in ["top", "bottom", "who", "line"]: (ui[k] as CanvasItem).visible = on
	(ui["asks"] as Control).visible = on and _lines[_li][0] == "?"; (ui["hint"] as Label).visible = not on
	if on: var l: Array = _lines[_li]; (ui["who"] as Label).text = {"orb": "THE SYNTACTOR", "you": "YOU", "?": ""}[l[0]]; (ui["who"] as Label).modulate = Color(0.7, 0.95, 1.0) if l[0] == "orb" else Color(1.0, 0.75, 0.45); (ui["line"] as Label).text = l[1]; (ui["line"] as Label).visible_characters = 0
func say(t: String) -> void: (ui["hint"] as Label).text = t

func _hud() -> void:
	var post := CanvasLayer.new(); post.layer = 1; add_child(post); film = ColorRect.new(); var fm := ShaderMaterial.new(); fm.shader = load("res://street/film.gdshader"); film.material = fm; film.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); film.mouse_filter = Control.MOUSE_FILTER_IGNORE; post.add_child(film)
	var c := CanvasLayer.new(); c.layer = 2; add_child(c); var root := Control.new(); root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); root.mouse_filter = Control.MOUSE_FILTER_IGNORE; c.add_child(root)
	for k: String in ["top", "bottom"]: var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; root.add_child(r); r.set_anchors_preset(Control.PRESET_TOP_WIDE if k == "top" else Control.PRESET_BOTTOM_WIDE); r.offset_top = 0 if k == "top" else -190; r.offset_bottom = 70 if k == "top" else 0; ui[k] = r
	for k: Array in [["who", 22, -172, -140], ["line", 30, -136, -40], ["hint", 20, -80, -20]]:
		var l := Label.new(); l.add_theme_font_size_override("font_size", k[1]); l.add_theme_color_override("font_outline_color", Color.BLACK); l.add_theme_constant_override("outline_size", 6); l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; root.add_child(l); l.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); l.offset_left = 240; l.offset_right = -240; l.offset_top = k[2]; l.offset_bottom = k[3]; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; ui[k[0]] = l
	var asks := VBoxContainer.new(); root.add_child(asks); asks.set_anchors_preset(Control.PRESET_BOTTOM_WIDE); asks.offset_left = 520; asks.offset_right = -520; asks.offset_top = -176; asks.offset_bottom = -14; ui["asks"] = asks
	for i: int in 3: var b := Button.new(); b.text = "%d   %s" % [i + 1, ASKS[i][0]]; b.add_theme_font_size_override("font_size", 22); b.flat = true; b.pressed.connect(choose.bind(i)); asks.add_child(b)
	var hb := ColorRect.new(); hb.color = Color(0, 0, 0, 0.6); hb.position = Vector2(40, 40); hb.size = Vector2(268, 18); root.add_child(hb); var h := ColorRect.new(); h.color = Color(0.78, 0.14, 0.1); h.position = Vector2(4, 4); h.size = Vector2(260, 10); hb.add_child(h); ui["hp"] = h; ui["hpb"] = hb
	for k: String in ["top", "bottom", "who", "line", "asks"]: (ui[k] as CanvasItem).visible = false

# --- running by itself ----------------------------------------------------------------------------------------------
var _bot_go := Vector3.ZERO
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void: await RenderingServer.frame_post_draw; DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://shots")); get_viewport().get_texture().get_image().save_png("res://shots/%s.png" % n); print("SHOT ", n)
func _shots(a: PackedStringArray) -> void:
	var only: PackedStringArray = []
	for x: String in a: if x.begins_with("--only="): only = x.substr(7).split(",")
	var w := func(n: String) -> bool: return only.is_empty() or only.has(n)
	say(""); aim = Vector3(0, 0, -12); await wait(2.5)
	if w.call("high"): mode = "high"; await wait(1.5); await snap("high")
	if w.call("street"): mode = "street"; await wait(1.5); await snap("street")
	if w.call("talk"):
		talk(); _typed = 999
		for s: String in ["over", "orb", "hero", "wide"]: _shot = s; orb.mood = "contempt"; await wait(0.7); await snap("talk_" + s)
		mode = "high"; orb.hold = false; _show_talk(false)
	if w.call("fight"):
		mode = "high"; hero.position = Vector3(0, 0, -26); await wait(1.3); await snap("fight_1"); aim = _nearest(hero.position)["position"]; await wait(0.3); aim = _nearest(hero.position)["position"]; fire(); await wait(0.16); await snap("fight_2"); await wait(0.22); await snap("fight_3"); await wait(0.5); mode = "street"; await wait(1.0)
		if not foes.is_empty(): aim = _nearest(hero.position)["position"]; fire(); await wait(0.16)
		await snap("fight_street")
	get_tree().quit()

func _perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true); say(""); aim = Vector3(0, 0, -12)
	var qs := "1,2,3"; var ms := "high,street,talk,fight"
	for x: String in OS.get_cmdline_user_args():
		if x.begins_with("--q="): qs = x.substr(4)
		elif x.begins_with("--m="): ms = x.substr(4)
	print("PERF on ", RenderingServer.get_video_adapter_name())
	for q0: String in qs.split(","):
		var q := int(q0); set_quality(q)
		for m: String in ms.split(","):
			if m == "talk": talk(); _shot = "over"
			elif m == "fight":
				mode = "high"; hp = 1e9; hero.position = Vector3(0, 0, -26)
				if not _fought: start_fight()
				for f: Dictionary in foes: f["hp"] = 1e9; f["max"] = 1e9
			else: mode = m; orb.hold = false; _show_talk(false)
			await wait(1.5 if m != "fight" else 0.3); var n := 0; var g := 0.0; var c := 0.0; var t0 := Time.get_ticks_usec(); var worst := 0.0; var when := 0.0; var last := t0
			while Time.get_ticks_usec() - t0 < 3000000: await get_tree().process_frame; (_volley() if m == "fight" else null); var now := Time.get_ticks_usec(); when = (now - t0) / 1e6 if (now - last) / 1000.0 > worst else when; worst = maxf(worst, (now - last) / 1000.0); last = now; n += 1; g += RenderingServer.viewport_get_measured_render_time_gpu(vp); c += RenderingServer.viewport_get_measured_render_time_cpu(vp)
			print("PERF q=%d %-6s %s fps %.0f  gpu %.2f ms  cpu-render %.2f ms  worst frame %.1f ms (at %.1f s)  draws %d" % [q, m, get_window().size, n / 3.0, g / n, c / n, worst, when, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		mode = "high"; orb.hold = false; _show_talk(false)
	get_tree().quit()

func _volley() -> void: aim = _nearest(hero.position)["position"]; (fire() if _cool <= 0.0 else strike())

func _warm() -> void:                         # draw every fire effect once while loading, so the first bolt does not stutter
	var veil := ColorRect.new(); veil.color = Color.BLACK; veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); veil.mouse_filter = Control.MOUSE_FILTER_IGNORE; (ui["hint"] as Node).get_parent().add_child(veil)
	await get_tree().process_frame; var at := hero.position + Vector3(0, 0.5, -3.0); _blast(at); var n := Node3D.new(); add_child(n); n.global_position = at; _embers(n, Color(1, 0.5, 0.15), 8, false); n.add_child(_flames(6, 0.3, 0.4, false)); var l := OmniLight3D.new(); l.shadow_enabled = true; n.add_child(l)
	await wait(0.7); n.queue_free()
	for g: RealCharacter in _gang: g.visible = false
	_shake = 0.0; var t := create_tween(); t.tween_property(veil, "color:a", 0.0, 0.6); t.tween_callback(veil.queue_free)

func _key(k: Key, down: bool) -> void: var e := InputEventKey.new(); e.physical_keycode = k; e.keycode = k; e.pressed = down; Input.parse_input_event(e)
func _tap(k: Key) -> void: _key(k, true); await wait(0.06); _key(k, false); await wait(0.06)
func _click(b: MouseButton, at: Vector2) -> void:
	for d: bool in [true, false]: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = d; e.position = at; e.global_position = at; Input.parse_input_event(e); await wait(0.05)
func _keys() -> void:                         # the same, through real key and mouse events
	await wait(1.6); var ok: Dictionary = {}; await _tap(KEY_TAB); ok["tab"] = mode == "street"; await _tap(KEY_TAB); await _tap(KEY_E); ok["talk"] = mode == "talk"; var g := 0
	while _lines[_li][0] != "?" and g < 20: g += 1; await _tap(KEY_E)
	await wait(0.1); var b := (ui["asks"] as Node).get_child(1) as Button; await _click(MOUSE_BUTTON_LEFT, b.get_global_transform_with_canvas() * (b.size / 2)); ok["answer clicked"] = _lines == LINES["leave"]; g = 0
	while mode == "talk" and g < 20: g += 1; await _tap(KEY_E)
	ok["talk ends"] = mode == "high"; var z := hero.position.z; var t0 := Time.get_ticks_msec(); _key(KEY_W, true); await wait(0.5); ok["walks"] = hero.position.z < z - 1.0; await _tap(KEY_SPACE); ok["dodges"] = _dodge > 0.0
	while not _fought and Time.get_ticks_msec() - t0 < 14000: await get_tree().process_frame
	_key(KEY_W, false); ok["fight starts"] = _fought; var mid := get_viewport().get_visible_rect().size / 2; await _click(MOUSE_BUTTON_RIGHT, mid); ok["fires"] = _cool > 0.0; await wait(0.5); await _click(MOUSE_BUTTON_LEFT, mid); ok["strikes"] = _strike > 0.0; await _tap(KEY_F2); ok["quality"] = quality == 2; await _tap(KEY_H); ok["hides text"] = not (ui["hint"] as Label).visible
	print("KEYS ", "PASS " if not ok.values().has(false) else "FAIL ", ok); get_tree().quit()

func _bot_run() -> void:                      # plays it through: talks, walks, fights, checks it can be finished
	say(""); await wait(1.0); talk(); var guard := 0
	while mode == "talk" and guard < 60: guard += 1; (choose(guard % 3) if _lines[_li][0] == "?" else _next()); await wait(0.08)
	print("BOT talked: ", mode == "high"); var t := 0.0
	while hero.position.z > -25.0 and t < 15.0: _bot_go = Vector3(-hero.position.x * 0.3, 0, -1); aim = hero.position + Vector3(0, 0, -5); await get_tree().process_frame; t += get_process_delta_time()
	_bot_go = Vector3.ZERO; print("BOT walked: ", hero.position.z < -24.0, "  foes ", foes.size()); t = 0.0
	while not foes.is_empty() and t < 40.0: aim = _nearest(hero.position)["position"]; (fire() if _cool <= 0.0 else strike()); await get_tree().process_frame; t += get_process_delta_time()
	print("BOT fought: ", foes.is_empty(), "  hp ", hp, "  seconds %.1f" % t); print("BOT: ", "PASS" if foes.is_empty() else "FAIL"); get_tree().quit(0 if foes.is_empty() else 1)
