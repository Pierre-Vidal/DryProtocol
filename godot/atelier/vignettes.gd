@tool
extends SubViewport
## Petites images des briques, faites une par une pour ne pas bloquer l'éditeur.

signal prete(nom: String, image: Texture2D)

const Maillage := preload("res://addons/vox/maillage.gd")
const COTE := 72

var f: RefCounted
var file: Array[String] = []
var _m := MeshInstance3D.new()
var _c := Camera3D.new()
var _occupe := false


func _init() -> void:
	size = Vector2i(COTE, COTE)
	own_world_3d = true
	transparent_bg = true
	msaa_3d = Viewport.MSAA_4X
	render_target_update_mode = SubViewport.UPDATE_DISABLED
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d9cfe0")
	e.ambient_light_energy = 0.9
	_c.environment = e
	_c.projection = Camera3D.PROJECTION_ORTHOGONAL
	_c.far = 1000
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-50, 145, 0)
	s.light_energy = 1.4
	for n: Node3D in [_m, _c, s]:
		add_child(n)


func demande(noms: Array) -> void:
	for n: String in noms:
		if not file.has(n):
			file.append(n)


func _process(_dt: float) -> void:
	if _occupe or file.is_empty() or DisplayServer.get_name() == "headless":
		return
	_occupe = true
	var n: String = file.pop_front()
	var r: Dictionary = f.assemble([{"p": {"id": 0, "brique": n, "pos": [0, 0, 0], "miroir": false}, "origine": ""}], [])
	_m.mesh = Maillage.maille(r, 1.0)
	if _m.mesh:
		var b := _m.mesh.get_aabb()
		var d := Vector3(0.75, 0.75, -1).normalized()
		_c.size = maxf(b.size.length() * 0.92, 3)
		_c.look_at_from_position(b.get_center() + d * 400, b.get_center())
		render_target_update_mode = SubViewport.UPDATE_ONCE
		await RenderingServer.frame_post_draw
		if not is_inside_tree():
			return
		prete.emit(n, ImageTexture.create_from_image(get_texture().get_image()))
	_occupe = false
