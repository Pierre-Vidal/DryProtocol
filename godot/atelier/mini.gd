@tool
extends SubViewport
## Petites images des modèles pour la palette de l'éditeur du hub, faites une par une.

signal prete(id: String, image: Texture2D)

const COTE := 72

var file: Array[String] = []
var _m := MeshInstance3D.new()
var _c := Camera3D.new()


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
	for n: Node3D in [_m, _c, s]: add_child(n)


func _process(_dt: float) -> void:
	if file.is_empty() or DisplayServer.get_name() == "headless" or not (get_parent() as Control).is_visible_in_tree(): return
	var id: String = file.pop_front()
	_m.mesh = Figurine.modele(id)
	if _m.mesh == null: return
	var b := _m.mesh.get_aabb()
	_c.size = maxf(b.size.length() * 0.92, 0.3)
	_c.look_at_from_position(b.get_center() + Vector3(0.6, 0.75, -1).normalized() * 100, b.get_center())
	_c.force_update_transform()
	render_target_update_mode = SubViewport.UPDATE_ONCE
	RenderingServer.force_draw(false)
	prete.emit(id, ImageTexture.create_from_image(get_texture().get_image()))
