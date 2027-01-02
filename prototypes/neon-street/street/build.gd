class_name StreetBuild
extends Node3D
## The street: a canyon of filthy building fronts, stalls down both sides, cables overhead, one huge screen at the end.
## Runs along -z from 8 to -64, 10 m wide. Everything is code plus the pictures in street/tex.
const LEN := 72.0
const HALF := 5.0
var rng := RandomNumberGenerator.new()
var overhead: Node3D                       # cables and banners: hidden from the high camera
var lights: Array[Light3D] = []
var signs: Array = []                      # [z, nodes]: the high camera hides the ones in its way
var flickers: Array = []                   # [light, mesh material, base energy, seed]
var screen: ShaderMaterial
var screen_light: AreaLight3D
var blockers: Array[Rect2] = []            # stalls, for the crowd
var _mats: Dictionary = {}
var _multi: Dictionary = {}                # key -> {mesh, mat, xf[]}
var _t := 0.0

func tex(n: String) -> Texture2D: return load("res://street/tex/" + n)
func grime(t: String, tint := Color.WHITE, metal := 0.0, wet := 0.5, scale := 0.35) -> ShaderMaterial:
	var k := "%s%s%s%s%s" % [t, tint, metal, wet, scale]
	if not _mats.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://street/grime.gdshader"); m.set_shader_parameter("tex", tex(t + ".jpg")); m.set_shader_parameter("tint", tint); m.set_shader_parameter("metal", metal); m.set_shader_parameter("wet", wet); m.set_shader_parameter("scale", scale); _mats[k] = m
	return _mats[k]
func front(t: String) -> ShaderMaterial:
	if not _mats.has(t):
		var m := ShaderMaterial.new(); m.shader = load("res://street/front.gdshader"); m.set_shader_parameter("tex", tex(t + ".jpg")); m.set_shader_parameter("ntex", tex(t + "_n.png")); m.set_shader_parameter("rtex", tex(t + "_r.png")); m.set_shader_parameter("grit", tex("rust.jpg")); _mats[t] = m
	return _mats[t]
func glow(c: Color, e: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_color = Color.BLACK; m.emission_enabled = true; m.emission = c; m.emission_energy_multiplier = e; return m
func mesh(me: Mesh, mat: Material, at: Vector3, parent: Node3D = self, rot := Vector3.ZERO, shadow := true) -> MeshInstance3D:
	var i := MeshInstance3D.new(); i.mesh = me; i.material_override = mat; i.position = at; i.rotation = rot; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; parent.add_child(i); return i
func box(size: Vector3, mat: Material, at: Vector3, parent: Node3D = self, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new(); b.size = size; return mesh(b, mat, at, parent, rot)
func quad(size: Vector2, mat: Material, at: Vector3, yaw: float, parent: Node3D = self) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = size; return mesh(q, mat, at, parent, Vector3(0, yaw, 0), false)
func many(key: String, me: Mesh, mat: Material, xf: Transform3D) -> void:
	if not _multi.has(key): _multi[key] = {"mesh": me, "mat": mat, "xf": []}
	(_multi[key]["xf"] as Array).append(xf)
func solid(size: Vector3, at: Vector3) -> void:
	var s := StaticBody3D.new(); var c := CollisionShape3D.new(); var b := BoxShape3D.new(); b.size = size; c.shape = b; s.add_child(c); s.position = at; add_child(s)
func omni(c: Color, e: float, r: float, at: Vector3, shadow := false, fog := 1.0) -> OmniLight3D:
	var l := OmniLight3D.new(); l.light_color = c; l.light_energy = e; l.omni_range = r; l.shadow_enabled = shadow; l.light_volumetric_fog_energy = fog; l.position = at; l.shadow_blur = 1.5; add_child(l); lights.append(l); return l

func build() -> void:
	rng.seed = 7; overhead = Node3D.new(); add_child(overhead)
	var g := ShaderMaterial.new(); g.shader = load("res://street/ground.gdshader"); g.set_shader_parameter("tex", tex("ground.jpg")); g.set_shader_parameter("ntex", tex("ground_n.png"))
	var pm := PlaneMesh.new(); pm.size = Vector2(60, LEN + 40); mesh(pm, g, Vector3(0, 0, -28))
	solid(Vector3(60, 1, 140), Vector3(0, -0.5, -28)); solid(Vector3(1, 6, 140), Vector3(-HALF - 0.4, 3, -28)); solid(Vector3(1, 6, 140), Vector3(HALF + 0.4, 3, -28)); solid(Vector3(14, 6, 1), Vector3(0, 3, 8)); solid(Vector3(14, 6, 1), Vector3(0, 3, -43))
	for side: float in [-1.0, 1.0]: _wall(side)
	_far_end(); _stalls(); _signs(); _cables(); _litter()
	for k: String in _multi:
		var d: Dictionary = _multi[k]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = d["mesh"]; mm.instance_count = d["xf"].size()
		for i: int in d["xf"].size(): mm.set_instance_transform(i, d["xf"][i])
		var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; mi.material_override = d["mat"]; add_child(mi)
	var p := ReflectionProbe.new(); p.size = Vector3(11, 16, 72); p.position = Vector3(0, 7.5, -28); p.origin_offset = Vector3(0, -5.5, 8); p.box_projection = true; p.interior = true; p.ambient_mode = ReflectionProbe.AMBIENT_DISABLED; p.intensity = 0.8; p.update_mode = ReflectionProbe.UPDATE_ONCE; add_child(p)

func _wall(side: float) -> void:
	var fronts := ["facade_a", "facade_b", "facade_c", "facade_d", "facade_e"]; var yaw := -side * PI / 2
	var pipe := CylinderMesh.new(); pipe.top_radius = 0.09; pipe.bottom_radius = 0.09; pipe.height = 6.0; pipe.radial_segments = 10; var ac := BoxMesh.new(); ac.size = Vector3(0.55, 0.62, 0.95); var fat := CylinderMesh.new(); fat.top_radius = 0.28; fat.bottom_radius = 0.28; fat.height = 6.0; fat.radial_segments = 14
	var rail := BoxMesh.new(); rail.size = Vector3(0.03, 0.03, 3.4); var bar := BoxMesh.new(); bar.size = Vector3(0.025, 0.9, 0.025); var slab := BoxMesh.new(); slab.size = Vector3(1.0, 0.1, 3.4)
	var metal := grime("rust", Color(0.55, 0.55, 0.55), 0.6, 0.8); var dark := grime("concrete", Color(0.5, 0.52, 0.52), 0.0, 0.7)
	for c: int in 13:
		var z := 5.0 - c * 6.0; var out := rng.randf_range(0.0, 0.5)
		for f: int in 7:
			var y := 3.3 + f * 6.0 + 3.0; var push := out + (rng.randf_range(-0.2, 1.0) if f > 0 else 0.0); var x := side * (HALF + 0.9 - push)
			quad(Vector2(6, 6), front(fronts[rng.randi() % 5]), Vector3(x, y, z), yaw)
			box(Vector3(3.0, 6.0, 5.98), dark, Vector3(x + side * 1.52, y, z))
			box(Vector3(0.35, 0.28, 6.0), metal, Vector3(x, y - 3.0, z))
			if rng.randf() < 0.75: many("pipe", pipe, metal, Transform3D(Basis(), Vector3(x - side * 0.12, y, z + rng.randf_range(-2.8, 2.8))))
			if rng.randf() < 0.3: many("fat", fat, metal, Transform3D(Basis(), Vector3(x - side * 0.3, y, z + rng.randf_range(-2.6, 2.6))))
			if rng.randf() < 0.3: many("run", fat, metal, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(x - side * 0.35, y + rng.randf_range(-2, 2), z)))
			for k: int in rng.randi_range(0, 3): many("ac", ac, grime("rust", Color(0.9, 0.95, 0.9), 0.3, 0.6, 0.9), Transform3D(Basis(), Vector3(x - side * 0.28, y + rng.randf_range(-2.2, 2.2), z + rng.randf_range(-2.3, 2.3))))
			if f > 0 and rng.randf() < 0.45:          # a balcony
				var by := y - 1.4; var bx := x - side * 0.5; many("slab", slab, dark, Transform3D(Basis(), Vector3(bx, by, z)))
				for r: float in [0.45, 0.9]: many("rail", rail, metal, Transform3D(Basis(), Vector3(bx - side * 0.48, by + r, z)))
				for b: int in 12: many("bar", bar, metal, Transform3D(Basis(), Vector3(bx - side * 0.48, by + 0.45, z - 1.65 + b * 0.3)))
			if rng.randf() < 0.55:                    # someone is home
				var warm := Color(1.0, 0.62, 0.28) if rng.randf() < 0.75 else Color(0.5, 0.9, 1.0)
				quad(Vector2(rng.randf_range(0.5, 1.1), rng.randf_range(0.6, 1.0)), glow(warm, rng.randf_range(0.5, 2.2)), Vector3(x - side * 0.03, y + rng.randf_range(-2, 2), z + rng.randf_range(-2.2, 2.2)), yaw)
		var s := "shop_a" if rng.randf() < 0.5 else "shop_b"; var sx := side * (HALF + 0.75)
		quad(Vector2(6, 3.4), front(s), Vector3(sx, 1.7, z), yaw); box(Vector3(2, 3.4, 5.98), dark, Vector3(sx + side * 1.02, 1.7, z)); box(Vector3(0.5, 3.4, 0.4), metal, Vector3(sx, 1.7, z + 3))
		box(Vector3(1.5, 0.06, 5.0), grime("rust", Color(0.8, 0.85, 0.88), 0.5, 0.9, 0.8), Vector3(side * (HALF - 0.1), 3.25, z), overhead, Vector3(0, 0, side * 0.16))
		if c % 2 == 0: quad(Vector2(0.9, 1.3), _poster(1 + (c / 2 + int(side > 0)) % 4), Vector3(sx - side * 0.27, 1.6, z + 2.55 - 0.0), yaw)

func _poster(i: int) -> StandardMaterial3D:
	var m := StandardMaterial3D.new(); m.albedo_texture = tex("poster_%d.jpg" % i); m.albedo_color = Color(0.7, 0.7, 0.7); m.roughness = 0.35; return m

func _far_end() -> void:
	screen = ShaderMaterial.new(); screen.shader = load("res://street/screen.gdshader"); screen.set_shader_parameter("a", tex("screen_hand_tall.jpg")); screen.set_shader_parameter("b", tex("screen_eye_tall.jpg")); screen.set_shader_parameter("power", 5.0)
	quad(Vector2(10.4, 14.4), screen, Vector3(0.3, 13.6, -46), 0.0); box(Vector3(10.9, 14.9, 0.8), grime("rust", Color(0.4, 0.4, 0.4), 0.6), Vector3(0.3, 13.6, -46.5))
	screen_light = AreaLight3D.new(); screen_light.area_size = Vector2(10, 14); screen_light.area_range = 62.0; screen_light.area_texture = tex("screen_hand_tall.jpg"); screen_light.area_normalize_energy = true
	screen_light.light_color = Color(0.5, 0.95, 1.0); screen_light.light_energy = 14.0; screen_light.light_volumetric_fog_energy = 0.5; screen_light.position = Vector3(0.3, 13.6, -45.8); screen_light.rotation = Vector3(0, PI, 0); add_child(screen_light); lights.append(screen_light)
	var s := SpotLight3D.new(); s.light_color = Color(0.72, 0.97, 1.0); s.light_energy = 16.0; s.spot_range = 90.0; s.spot_angle = 20.0; s.spot_attenuation = 0.7; s.shadow_enabled = true; s.light_volumetric_fog_energy = 1.1; s.position = Vector3(1.5, 23, -45.5); add_child(s); s.look_at(Vector3(-0.5, 0, -14)); lights.append(s)
	for t: Array in [[-13, 62, 11], [12, 78, 13], [0, 96, 16]]: _tower(Vector3(t[0], t[1] / 2.0, -78.0 - absf(t[0])), Vector3(t[2], t[1], 10))

func _tower(at: Vector3, size: Vector3) -> void:
	box(size, grime("rust", Color(0.2, 0.22, 0.24)), at); var w := QuadMesh.new(); w.size = Vector2(0.5, 0.35)
	for i: int in 90: many("win%d" % (i % 2), w, glow(Color(1, 0.7, 0.4) if i % 2 == 0 else Color(0.6, 0.95, 1.0), 2.5), Transform3D(Basis(), at + Vector3(rng.randi_range(-5, 5) * size.x / 12.0, rng.randi_range(-20, 20) * size.y / 42.0, size.z / 2 + 0.05)))

func tube(at: Vector3, length: float, c: Color, e: float, rot := Vector3.ZERO, flick := false, parent: Node3D = self) -> void:
	var cy := CylinderMesh.new(); cy.top_radius = 0.022; cy.bottom_radius = 0.022; cy.height = length; var m := glow(c, 7.0); var pivot := Node3D.new(); pivot.position = at; pivot.rotation = rot; parent.add_child(pivot); mesh(cy, m, Vector3.ZERO, pivot, Vector3(0, 0, PI / 2), false)
	box(Vector3(length + 0.1, 0.05, 0.1), grime("rust", Color(0.6, 0.6, 0.6), 0.5), Vector3(0, 0.05, 0), pivot)
	var l := AreaLight3D.new(); l.area_size = Vector2(length, 0.12); l.area_range = 6.0; l.light_color = c; l.light_energy = e; l.light_volumetric_fog_energy = 0.6; l.rotation = Vector3(-PI / 2, 0, 0); pivot.add_child(l); lights.append(l)
	if flick: flickers.append([l, m, e, rng.randf() * 50.0])

func _stalls() -> void:
	var tarp := StandardMaterial3D.new(); tarp.albedo_texture = tex("tarp.jpg"); tarp.albedo_color = Color(0.72, 0.85, 0.88, 0.86); tarp.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS; tarp.cull_mode = BaseMaterial3D.CULL_DISABLED; tarp.roughness = 0.22; tarp.backlight_enabled = true; tarp.backlight = Color(0.55, 0.5, 0.4); tarp.normal_enabled = true; tarp.normal_texture = tex("tarp_n.png"); tarp.normal_scale = 2.0
	var wood := grime("rust", Color(0.75, 0.6, 0.5), 0.1, 0.5, 0.8); var metal := grime("rust", Color(0.8, 0.85, 0.85), 0.7, 0.9, 0.8); var i := 0
	for s: Array in [[-1, 2.5], [1, 0.5], [-1, -4.5], [1, -7.0], [-1, -12.0], [1, -14.5], [1, -20.5], [-1, -40.0], [1, -43.0], [-1, -48.5], [1, -51.0]]:
		var side: float = s[0]; var z: float = s[1]; var x := side * 3.75; var n := Node3D.new(); n.position = Vector3(x, 0, z); add_child(n); blockers.append(Rect2(x - 1.0, z - 1.9, 2.0, 3.8))
		box(Vector3(1.1, 0.9, 3.0), metal, Vector3(-side * 0.25, 0.45, 0), n); box(Vector3(1.3, 0.06, 3.2), metal, Vector3(-side * 0.25, 0.93, 0), n); solid(Vector3(1.3, 2, 3.2), Vector3(x - side * 0.25, 1, z))
		for pz: float in [-1.7, 1.7]:
			for px: float in [-0.95, 0.95]: box(Vector3(0.05, 2.7, 0.05), metal, Vector3(px, 1.35, pz), n)
		var pm := PlaneMesh.new(); pm.size = Vector2(2.9, 4.0); pm.subdivide_width = 1; mesh(pm, tarp, Vector3(-side * 0.25, 2.68, 0), n, Vector3(rng.randf_range(-0.05, 0.05), 0, side * 0.2))
		quad(Vector2(3.9, 0.45), tarp, Vector3(-side * 1.66, 2.2, 0), -side * PI / 2, n)
		var amber := Color(1.0, 0.58, 0.22)
		if i % 2 == 0: tube(Vector3(x - side * 0.2, 2.32, z), 1.5, Color(1.0, 0.86, 0.6), 9.0, Vector3(0, PI / 2, 0), i % 4 == 2)
		for b: int in 3:
			var at := Vector3(x - side * 0.85, 2.05 - 0.05 * (b % 2), z - 1.2 + b * 1.2); var sm := SphereMesh.new(); sm.radius = 0.05; sm.height = 0.11; mesh(sm, glow(Color(1.0, 0.66, 0.3), 14.0), at, self, Vector3.ZERO, false); box(Vector3(0.012, 0.5, 0.012), metal, at + Vector3(0, 0.3, 0))
		omni(amber, 3.4, 6.5, Vector3(x - side * 0.8, 1.95, z), i < 4, 1.3)
		_goods(n, side, i); if i % 2 == 1: steam(Vector3(x - side * 0.3, 1.1, z + 0.6), 0.5, 14)
		i += 1

func _goods(n: Node3D, side: float, i: int) -> void:
	var crate := grime("rust", Color(0.9, 0.7, 0.45), 0.0, 0.3, 1.5); var cols := [Color(0.75, 0.3, 0.08), Color(0.7, 0.62, 0.45), Color(0.35, 0.42, 0.12), Color(0.55, 0.12, 0.08)]
	var pot := CylinderMesh.new(); pot.top_radius = 0.24; pot.bottom_radius = 0.2; pot.height = 0.34; mesh(pot, grime("rust", Color(1, 1, 1), 0.9, 1.0, 1.5), Vector3(-side * 0.25, 1.13, 0.6), n)
	for t: int in 3:
		var tz := -1.25 + t * 0.62; var tray := BoxMesh.new(); tray.size = Vector3(0.8, 0.1, 0.52); mesh(tray, crate, Vector3(-side * 0.3, 1.0, tz), n); var m := StandardMaterial3D.new(); m.albedo_color = cols[(i + t) % 4]; m.roughness = 0.35; var sm := SphereMesh.new(); sm.radius = 0.045; sm.height = 0.08; sm.radial_segments = 8; sm.rings = 5
		for k: int in 46: var a := rng.randf() * TAU; var r := sqrt(rng.randf()); many("food%d" % ((i + t) % 4), sm, m, Transform3D(Basis.from_euler(Vector3(a, r, a)), n.position + Vector3(-side * 0.3 + cos(a) * r * 0.34, 1.06 + (1.0 - r) * 0.1, tz + sin(a) * r * 0.2)))
	for k: int in 3: var cs := rng.randf_range(0.4, 0.6); box(Vector3(cs, cs * 0.8, cs), crate, Vector3(side * 0.5, cs * 0.4 + (k / 2) * 0.5, -2.3 + k * 0.5), n, Vector3(0, rng.randf(), 0))

func _signs() -> void:
	for s: Array in [["noodles", -1, -1.0, 4.9, Color(1, .55, .15), 0.95, false], ["repair", 1, -2.5, 6.4, Color(.15, .85, .95), 2.4, false], ["pawn", -1, -8.5, 6.8, Color(1, .2, .5), 3.2, true], ["open", 1, -10.5, 3.9, Color(.25, 1, .55), 1.0, false], ["men", 1, -5.5, 5.2, Color(1, .2, .12), 1.6, false], ["scrap", -1, -16.0, 4.7, Color(1, .2, .12), 1.1, true], ["hotel", 1, -18.5, 9.5, Color(.15, .85, .95), 4.6, true], ["bar", -1, -22.0, 7.0, Color(1, .2, .5), 2.6, false], ["pharmacy", 1, -29.0, 6.0, Color(.25, 1, .55), 2.6, false], ["rooms", -1, -33.0, 5.5, Color(.7, .85, 1), 1.1, false], ["pawn", 1, -38.0, 8.0, Color(1, .2, .5), 3.4, false], ["noodles", 1, -46.0, 5.0, Color(1, .55, .15), 1.3, false]]:
		var t := tex("sign_%s.png" % s[0]); var side: float = s[1]; var h: float = s[5]; var w := h * t.get_width() / t.get_height(); var m := StandardMaterial3D.new(); m.albedo_color = Color(0.01, 0.01, 0.01); m.emission_enabled = true; m.emission_texture = t; m.emission_energy_multiplier = 3.2; m.roughness = 0.2; m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var at := Vector3(side * (HALF - 0.35 - w / 2), float(s[3]), float(s[2])); signs.append([at.z, [quad(Vector2(w, h), m, at, 0.0), box(Vector3(w + 0.06, h + 0.06, 0.14), grime("rust", Color(0.35, 0.35, 0.35), 0.5), at - Vector3(0, 0, 0.09))]]); box(Vector3(0.9, 0.06, 0.06), grime("rust", Color(0.5, 0.5, 0.5), 0.5), Vector3(side * (HALF + 0.1), at.y + h * 0.3, at.z - 0.08))
		var l := AreaLight3D.new(); l.area_size = Vector2(w, h); l.area_range = 9.0; l.light_color = s[4]; l.light_energy = 5.0 + h; l.light_volumetric_fog_energy = 1.2; l.position = at + Vector3(0, 0, 0.1); l.rotation.y = PI; add_child(l); lights.append(l)
		if s[6]: flickers.append([l, m, l.light_energy, rng.randf() * 50.0])

func _cables() -> void:
	var mat := StandardMaterial3D.new(); mat.albedo_color = Color(0.02, 0.02, 0.022); mat.roughness = 0.4
	for i: int in 46:
		var z := rng.randf_range(-56, 6); var y := rng.randf_range(5.0, 17.0); var a := Vector3(-HALF, y, z); var b := Vector3(HALF, y + rng.randf_range(-2, 2), z + rng.randf_range(-5, 5)); _cable(a, b, rng.randf_range(0.4, 1.8), rng.randf_range(0.01, 0.035), mat)
	for i: int in 7: var z := -3.0 - i * 8.0; box(Vector3(10.5, 0.22, 0.3), grime("rust", Color(0.45, 0.45, 0.45), 0.6), Vector3(0, 7.5 + (i % 3) * 2.4, z), overhead); tube(Vector3(-1.5 + (i % 3) * 1.6, 7.3 + (i % 3) * 2.4, z), 2.2, Color(0.62, 0.97, 1.0), 12.0, Vector3.ZERO, i % 3 == 1, overhead)

func _cable(a: Vector3, b: Vector3, sag: float, r: float, mat: Material) -> void:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 14
	for k: int in n:
		var p := a.lerp(b, k / float(n)) - Vector3(0, sag * sin(PI * k / n), 0); var q := a.lerp(b, (k + 1) / float(n)) - Vector3(0, sag * sin(PI * (k + 1) / n), 0)
		for j: int in 4:
			var c0 := Vector3(0, cos(j * PI / 2), sin(j * PI / 2)) * r; var c1 := Vector3(0, cos((j + 1) * PI / 2), sin((j + 1) * PI / 2)) * r
			for v: Vector3 in [p + c0, p + c1, q + c1, p + c0, q + c1, q + c0]: st.add_vertex(v)
	st.generate_normals(); mesh(st.commit(), mat, Vector3.ZERO, overhead)

func _litter() -> void:
	var bag := StandardMaterial3D.new(); bag.albedo_color = Color(0.015, 0.015, 0.018); bag.roughness = 0.22; var sm := _sack(); var paper := QuadMesh.new(); paper.size = Vector2(0.13, 0.18); paper.orientation = PlaneMesh.FACE_Y; var pm := StandardMaterial3D.new(); pm.albedo_color = Color(0.11, 0.105, 0.09); pm.roughness = 0.5
	for i: int in 70: var s := -1.0 if rng.randf() < 0.5 else 1.0; many("bag", sm, bag, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * 6, rng.randf())).scaled(Vector3.ONE * rng.randf_range(0.5, 1.15)), Vector3(s * rng.randf_range(4.1, 4.9), 0.18, rng.randf_range(-56, 6))))
	for i: int in 260: many("paper", paper, pm, Transform3D(Basis(Vector3.UP, rng.randf() * 6), Vector3(rng.randf_range(-4.6, 4.6), 0.012, rng.randf_range(-56, 6))))
	for z: float in [-9.0, -24.0, -35.0, -46.0]: steam(Vector3(rng.randf_range(-2.0, 2.0), 0.05, z), 1.5, 18)

func _sack() -> ArrayMesh:                 # a tied, slumped rubbish bag, not a ball
	var sm := SphereMesh.new(); sm.radius = 0.36; sm.height = 0.6; sm.radial_segments = 28; sm.rings = 16; var arr := sm.get_mesh_arrays(); var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]; var n := FastNoiseLite.new(); n.frequency = 2.6; n.fractal_octaves = 3
	for i: int in v.size():
		var p := v[i]; p *= 1.0 + n.get_noise_3dv(p) * 0.55 + absf(n.get_noise_3dv(p * 3.0)) * 0.25; p.y = maxf(p.y, -0.17)
		if p.y > 0.2: p.x *= 0.45; p.z *= 0.45
		v[i] = p
	arr[Mesh.ARRAY_VERTEX] = v; var a := ArrayMesh.new(); a.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr); var st := SurfaceTool.new(); st.create_from(a, 0); st.generate_normals(); return st.commit()

func steam(at: Vector3, size: float, n: int) -> void:
	var p := GPUParticles3D.new(); p.amount = n; p.lifetime = 4.5; p.preprocess = 5.0; p.position = at; var pm := ParticleProcessMaterial.new(); pm.direction = Vector3(0.15, 1, 0); pm.spread = 14; pm.initial_velocity_min = 0.35 + size * 0.2; pm.initial_velocity_max = 0.7 + size * 0.4; pm.gravity = Vector3(0.12, 0.05, 0.03); pm.scale_min = size * 0.8; pm.scale_max = size * 1.7
	var cv := CurveTexture.new(); var c := Curve.new(); c.add_point(Vector2(0, 0.35)); c.add_point(Vector2(1, 1.6)); c.max_value = 2.0; cv.curve = c; pm.scale_curve = cv; var gt := GradientTexture1D.new(); var gr := Gradient.new(); gr.offsets = [0.0, 0.2, 1.0]; gr.colors = [Color(1, 1, 1, 0), Color(1, 1, 1, 1), Color(1, 1, 1, 0)]; gt.gradient = gr; pm.color_ramp = gt; p.process_material = pm
	var q := QuadMesh.new(); q.size = Vector2.ONE; var m := ShaderMaterial.new(); m.shader = load("res://street/smoke.gdshader"); m.set_shader_parameter("density", 0.3); q.material = m; p.draw_pass_1 = q; p.visibility_aabb = AABB(Vector3(-4, -1, -4), Vector3(8, 9, 8)); add_child(p)

func steam_puff(at: Vector3) -> void:      # rain boiling off where the fire lands
	steam(at, 1.1, 14); var p := get_child(get_child_count() - 1) as GPUParticles3D; p.preprocess = 0.0; p.one_shot = true; p.explosiveness = 0.85; p.lifetime = 2.2; p.restart(); p.finished.connect(p.queue_free)

func _process(dt: float) -> void:
	_t += dt; var k := fposmod(_t, 24.0); var m := smoothstep(11.0, 12.0, k) - smoothstep(23.0, 24.0, k); screen.set_shader_parameter("mixab", m)
	for f: Array in flickers:
		var n := sin(_t * 31.0 + f[3]) + sin(_t * 47.0 + f[3] * 2.0) + sin(_t * 1.3 + f[3]); var on := 0.12 if n > 1.55 else 1.0; (f[0] as Light3D).light_energy = f[2] * on; (f[1] as StandardMaterial3D).emission_energy_multiplier = (3.2 if (f[1] as StandardMaterial3D).emission_texture != null else 7.0) * on
