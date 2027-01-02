class_name Orb
extends Node3D
## The syntactor: a broken ball that floats at your shoulder. His face is 21 x 15 dots, redrawn every frame.
const W := 21
const H := 21
## close = upper lid, low = lower lid, tilt = brow, x/y = where he looks, r = pupil, on = brightness, noise = static
const MOODS := {
	"bored": {"close": 0.52, "low": 0.05, "tilt": 0.0, "x": 0.0, "y": 0.1, "r": 0.34, "on": 1.0, "noise": 0.0},
	"contempt": {"close": 0.42, "low": 0.3, "tilt": 0.28, "x": 0.22, "y": 0.1, "r": 0.3, "on": 1.0, "noise": 0.0},
	"angry": {"close": 0.34, "low": 0.16, "tilt": 0.75, "x": 0.0, "y": 0.1, "r": 0.24, "on": 1.3, "noise": 0.02},
	"startled": {"close": -0.1, "low": -0.1, "tilt": 0.0, "x": 0.0, "y": 0.0, "r": 0.2, "on": 1.2, "noise": 0.0},
	"roll": {"close": 0.2, "low": 0.0, "tilt": 0.0, "x": 0.0, "y": 0.0, "r": 0.3, "on": 1.0, "noise": 0.0},
	"flat": {"close": 0.9, "low": 0.86, "tilt": 0.0, "x": 0.0, "y": 0.0, "r": 0.0, "on": 0.8, "noise": 0.0},
	"static": {"close": 0.3, "low": 0.1, "tilt": 0.2, "x": 0.0, "y": 0.0, "r": 0.3, "on": 0.9, "noise": 0.45},
	"dark": {"close": 1.0, "low": 1.0, "tilt": 0.0, "x": 0.0, "y": 0.0, "r": 0.0, "on": 0.0, "noise": 0.0}}
var mood := "contempt"
var follow: Node3D
var look_at_point := Vector3.ZERO
var hold := false                       # conversation: stay put and face `look_at_point`
var spot := Vector3.ZERO
var flash := 0.0
var lamp := 0.6                         # brighter in the view from above, so you can find yourself
var _now: Dictionary = MOODS["contempt"].duplicate()
var _img := Image.create(W, H, false, Image.FORMAT_L8)
var _tex: ImageTexture
var _shell: ShaderMaterial
var _light: OmniLight3D
var _bits: Array[Node3D] = []
var _t := 0.0
var _blink := 2.0

func _ready() -> void:
	_tex = ImageTexture.create_from_image(_img)
	_shell = ShaderMaterial.new(); _shell.shader = load("res://street/shell.gdshader")
	_shell.set_shader_parameter("tex", load("res://street/tex/rust.jpg")); _shell.set_shader_parameter("face", _tex)
	var ball := MeshInstance3D.new(); var sm := SphereMesh.new(); sm.radius = 0.115; sm.height = 0.23; sm.radial_segments = 128; sm.rings = 80; ball.mesh = sm; ball.material_override = _shell; add_child(ball)
	var core := MeshInstance3D.new(); var cm := SphereMesh.new(); cm.radius = 0.075; cm.height = 0.15; core.mesh = cm; var im := ShaderMaterial.new(); im.shader = load("res://street/inner.gdshader"); core.material_override = im; add_child(core)
	var metal := StandardMaterial3D.new(); metal.albedo_color = Color(0.09, 0.085, 0.08); metal.metallic = 0.8; metal.roughness = 0.35
	for i: int in 22:                      # torn cables underneath and at the hole
		var a := i * 2.4; var root := Vector3(cos(a) * 0.05, -0.095, sin(a) * 0.05) if i < 15 else Vector3(0.10, 0.03 - (i - 15) * 0.014, 0.02 * (i % 3))
		add_child(_wire(root, Vector3(cos(a) * 0.04, -0.06 - 0.022 * (i % 5), sin(a) * 0.04), metal))
	for s: float in [-1.0, 1.0]:          # what is left of the clamps that held him
		var cl := MeshInstance3D.new(); var cy := CylinderMesh.new(); cy.top_radius = 0.026; cy.bottom_radius = 0.034; cy.height = 0.03; cl.mesh = cy; cl.material_override = metal; cl.position.x = s * 0.118; cl.rotation.z = s * PI / 2; add_child(cl)
	for i: int in 7:                      # bits of his own shell that never quite left
		var b := MeshInstance3D.new(); var pm := PrismMesh.new(); pm.size = Vector3(0.022, 0.026, 0.005) * (0.35 + 0.15 * (i % 4)); b.mesh = pm; b.material_override = metal; b.set_meta("at", Vector3(0.080 + 0.006 * i, 0.072 + 0.014 * sin(i * 2.0), -0.055 + 0.025 * cos(i * 3.0))); add_child(b); _bits.append(b)
	_light = OmniLight3D.new(); _light.light_color = Color(0.7, 0.95, 1.0); _light.omni_range = 4.0; _light.light_energy = 0.5; _light.position = Vector3(0, 0, -0.2); add_child(_light)

func _wire(from: Vector3, drop: Vector3, mat: Material) -> MeshInstance3D:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var pts: Array[Vector3] = []
	for k: int in 7: var u := k / 6.0; pts.append(from + Vector3(drop.x * u * u, drop.y * u, drop.z * sin(u * 3.0)))
	for k: int in 6:
		for j: int in 5:
			var a0 := j * TAU / 5; var a1 := (j + 1) * TAU / 5; var r := 0.0019
			var q := [pts[k] + Vector3(cos(a0), 0, sin(a0)) * r, pts[k] + Vector3(cos(a1), 0, sin(a1)) * r, pts[k + 1] + Vector3(cos(a1), 0, sin(a1)) * r, pts[k + 1] + Vector3(cos(a0), 0, sin(a0)) * r]
			for v: int in [0, 1, 2, 0, 2, 3]: st.add_vertex(q[v])
	st.generate_normals(); var m := MeshInstance3D.new(); m.mesh = st.commit(); m.material_override = mat; return m

func _process(dt: float) -> void:
	_t += dt; flash = maxf(0.0, flash - dt * 2.5)
	if follow != null:
		var want: Vector3 = spot if hold else follow.global_position + follow.global_basis * Vector3(-0.44, 1.72, 0.18)
		want.y += sin(_t * 1.7) * 0.025; global_position = global_position.lerp(want, 1.0 - exp(-dt * (5.0 if hold else 7.0)))
	if global_position.distance_to(look_at_point) > 0.2:
		var b := Basis.looking_at(look_at_point - global_position); global_basis = Basis(global_basis.get_rotation_quaternion().slerp(b.get_rotation_quaternion(), 1.0 - exp(-dt * 6.0)))
	for i: int in _bits.size(): _bits[i].position = (_bits[i].get_meta("at") as Vector3) + Vector3(sin(_t + i), cos(_t * 0.8 + i * 2.0), sin(_t * 0.6 + i)) * 0.006; _bits[i].rotation += Vector3(0.3, 0.5, 0.2) * dt * (0.3 + 0.1 * i)
	_draw_face(dt)

func _draw_face(dt: float) -> void:
	var m: Dictionary = MOODS[mood]
	for k: String in m: _now[k] = lerpf(float(_now[k]), float(m[k]), 1.0 - exp(-dt * 14.0))
	_blink -= dt
	if _blink < -0.13: _blink = randf_range(1.8, 5.0)
	var close: float = lerpf(float(_now["close"]), 1.0, 1.0 if _blink < 0.0 and mood != "startled" else 0.0)
	var px: float = float(_now["x"]); var py: float = float(_now["y"])
	if mood == "roll": var a := minf(fposmod(_t, 2.2) / 1.1, 1.0) * TAU; px = sin(a) * 0.42; py = -cos(a) * 0.36
	for j: int in H:
		for i: int in W:
			var u := (i + 0.5) / W * 2.0 - 1.0; var v := (j + 0.5) / H * 2.0 - 1.0
			var lit := 1.0 if u * u / 0.74 + v * v / 0.62 < 1.0 else 0.0
			if v < -0.82 + 1.64 * close * 0.5 * (1.0 + float(_now["close"])) + float(_now["tilt"]) * u * 0.55 and close > -0.05: lit = 0.0
			if v > 0.82 - 0.82 * float(_now["low"]): lit = 0.0
			if close > 0.85: lit = 1.0 if j == H / 2 and absf(u) < 0.72 else 0.0
			elif Vector2(u - px, (v - py) * 0.9).length() < float(_now["r"]): lit = 0.0
			if randf() < float(_now["noise"]): lit = randf()
			if (i * 7 + j * 13) % 61 == 0: lit = 0.0        # dead pixels
			if j == int(fposmod(_t * 6.0, 60.0)): lit *= 0.35  # a slow roll of the picture
			_img.set_pixel(i, j, Color(lit * float(_now["on"]), 0, 0))
	_tex.update(_img); _light.light_energy = lamp * float(_now["on"]) + flash * 5.0
	_light.light_color = Color(0.7, 0.95, 1.0).lerp(Color(1.0, 0.5, 0.15), clampf(flash, 0.0, 1.0))
