## What hangs in the air of a room, and the film it's all seen through: the cone of light under a
## lamp, moonlight coming in at a window, dust drifting through both, and the last pass over the
## finished picture (colour for each part of the compound, darker edges, and the PlayStation's
## 15-bit colour with its dither pattern).
##
## Cones, shafts and dust are ordinary meshes with a colour on every corner, so a room's all
## merge into a draw call each. None of them casts or takes a shadow.
extends RefCounted

const D := preload("res://scripts/dressing.gd")

const BEAM := preload("res://scripts/shaders/beam.gdshader")
const DUST := preload("res://scripts/shaders/dust.gdshader")
const FILM := preload("res://scripts/shaders/film.gdshader")

static var _beam_mat: ShaderMaterial
static var _dust_mat: ShaderMaterial


static func _beams() -> ShaderMaterial:
	if _beam_mat == null:
		_beam_mat = ShaderMaterial.new()
		_beam_mat.shader = BEAM
	return _beam_mat


## The one morning in the game (last_walk.gd): what falls through the windows is the sun.
static func dawn(on: bool) -> void:
	_beams().set_shader_parameter("dawn", 1.0 if on else 0.0)


static func _add(parent: Node3D, mesh: Mesh, m: Material, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## A cone of lit air, from a lamp at `top` down.
static func cone(parent: Node3D, top: Vector3, r_top: float, r_foot: float, height: float, color: Color, strength := 0.2) -> MeshInstance3D:
	const SIDES := 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slope := (r_foot - r_top) / height
	for i in SIDES:
		var ring: Array[Vector3] = []
		for k in 2:
			var a := TAU * (i + k) / SIDES
			ring.append(Vector3(cos(a), 0, sin(a)))
		var p := [ring[0] * r_top, ring[1] * r_top, ring[1] * r_foot + Vector3.DOWN * height, ring[0] * r_foot + Vector3.DOWN * height]
		var n := [(ring[0] + Vector3.UP * slope).normalized(), (ring[1] + Vector3.UP * slope).normalized()]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n[1] if j == 1 or j == 2 else n[0])
			st.set_color(Color(color.r, color.g, color.b, strength if j < 2 else 0.0))
			st.set_uv(Vector2(0.5, 0.0 if j < 2 else 1.0))
			st.add_vertex(p[j])
	return _add(parent, D.commit(st), _beams(), top)


## Light falling in through an opening `size` big at `at`, along `way`, for `length` metres.
## `right` is which way the opening runs. Three panes across it stand in for a solid shaft.
static func shaft(parent: Node3D, at: Vector3, right: Vector3, size: Vector2, way: Vector3, length: float, color: Color, strength := 0.12) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var w := way.normalized() * length
	var up := Vector3.UP * size.y
	var r := right.normalized() * size.x
	var panes := [
		[at - r * 0.5 + up * 0.5, r],   # the top of the shaft
		[at - r * 0.5, r],
		[at - r * 0.5 - up * 0.5, r],
		[at - r * 0.25 + up * 0.5, -up],
		[at + r * 0.25 + up * 0.5, -up]]
	for pane: Array in panes:
		var a: Vector3 = pane[0]
		var across: Vector3 = pane[1]
		var n := across.cross(w).normalized()
		var p := [a, a + across, a + across * 1.15 + w, a - across * 0.15 + w]
		for j in [0, 1, 2, 0, 2, 3]:
			st.set_normal(n)
			st.set_color(Color(color.r, color.g, color.b, strength if j < 2 else 0.0))
			st.set_uv(Vector2(0.0 if j == 0 or j == 3 else 1.0, 0.0 if j < 2 else 1.0))
			st.add_vertex(p[j])
	_add(parent, D.commit(st), _beams(), Vector3.ZERO)


## Moonlight through a window `size` big whose sill is at `sill`, on the wall `wall` (x along it, z
## into the room): the shaft, and its panes lying on the floor. `slant` leans it along the wall.
static func moonlight(wall: Node3D, x: float, size: Vector2, sill: float, slant: float) -> void:
	const FALL := 0.95     # how far in the light goes for every metre it comes down
	var c := Color(0.50, 0.64, 1.0)
	var way := Vector3(slant, -1.0, FALL)
	shaft(wall, Vector3(x, sill + size.y / 2.0, 0.1), Vector3.RIGHT, size, way, (sill + size.y * 0.5) * way.length(), c, 0.13)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 2:
		for j in 4:
			var cell := Rect2(x - size.x / 2.0 + size.x * (i + 0.07) / 2.0, sill + size.y * (j + 0.05) / 4.0, size.x * 0.43, size.y * 0.225)
			var p: Array[Vector3] = []
			for k: Vector2 in [cell.position, Vector2(cell.end.x, cell.position.y), cell.end, Vector2(cell.position.x, cell.end.y)]:
				p.append(Vector3(k.x + slant * k.y, 0.03, FALL * k.y + 0.1))
			for k in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3.UP)
				st.set_uv(Vector2(0.5, 0.5))
				st.set_color(Color(c.r, c.g, c.b, 0.34 - 0.03 * j))
				st.add_vertex(p[k])
	_add(wall, D.commit(st), _beams(), Vector3.ZERO)


static func _dusts() -> ShaderMaterial:
	if _dust_mat == null:
		_dust_mat = ShaderMaterial.new()
		_dust_mat.shader = DUST
	return _dust_mat


## In the compound turned over the dust falls, and down is up there (scripts/overturned.gd).
static func dust_rises(on: bool) -> void:
	_dusts().set_shader_parameter("rise", 1.0 if on else 0.0)


## Dust, drifting. `half` is half the room's floor, `count` how many specks.
static func dust(parent: Node3D, half: Vector2, count: int, color: Color, r: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var p := Vector3(r.randf_range(-half.x, half.x) * 0.92, r.randf_range(0.4, 3.3), r.randf_range(-half.y, half.y) * 0.92)
		var phase := r.randf()
		for c: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			st.set_normal(Vector3(phase, 0, 1).normalized())
			st.set_color(Color(color.r, color.g, color.b, r.randf_range(0.25, 0.7) if c.x < 0 else 0.45))
			st.set_uv(c)
			st.add_vertex(p)
	_add(parent, D.commit(st), _dusts(), Vector3.ZERO)


## The film over the finished picture. Returns its material, for `grade`.
static func film(parent: Node) -> ShaderMaterial:
	var layer := CanvasLayer.new()
	layer.name = "Film"
	layer.layer = 0
	parent.add_child(layer)
	var rect := ColorRect.new()
	rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = FILM
	rect.material = m
	layer.add_child(rect)
	return m


## The colour each part of the compound is printed in: [shadows, lights].
const GRADES := {
	"residence": [Color(0.030, 0.014, 0.022), Color(1.06, 1.00, 0.90)],
	"lab": [Color(0.006, 0.024, 0.026), Color(0.95, 1.04, 1.01)],
	"crypt": [Color(0.012, 0.018, 0.034), Color(1.05, 0.99, 0.90)],
	"grounds": [Color(0.008, 0.018, 0.044), Color(0.94, 0.99, 1.09)],
}


## And turned over (scripts/overturned.gd), each part is printed through the tonic's green as well.
const INVERTED := [Color(0.010, 0.040, 0.012), Color(0.86, 1.08, 0.74)]


static func grade(m: ShaderMaterial, region: String, inverted := false) -> void:
	var g: Array = GRADES.get(region, GRADES.residence)
	if inverted:
		g = [(g[0] as Color).lerp(INVERTED[0], 0.75), (g[1] as Color) * INVERTED[1]]
	m.set_shader_parameter("lift", g[0])
	m.set_shader_parameter("gain", g[1])
