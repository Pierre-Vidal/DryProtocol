class_name Portrait
extends SubViewportContainer
## Un modèle du jeu montré tout seul, qui tourne sur lui-même (cartes) ou figé (icônes du convoi).

var vue := SubViewport.new()
var pied := Node3D.new()
var tourne := true
var t := 0.0
var face := false             # un personnage : il nous regarde en se balançant
var lames: Array[Node3D] = []


static func neuf(id: String, lv: int, taille: Vector2i, vivant := true) -> Portrait:
	var p := Portrait.new()
	p.custom_minimum_size = taille
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.tourne = vivant
	p._monte(id, lv, taille)
	return p


func _monte(id: String, lv: int, taille: Vector2i) -> void:
	vue.size = taille
	vue.own_world_3d = true
	vue.transparent_bg = true
	vue.msaa_3d = Viewport.MSAA_4X
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS if tourne else SubViewport.UPDATE_ONCE
	add_child(vue)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0, 0, 0, 0)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d9cfe0")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.0
	var c := Camera3D.new()
	c.environment = e
	c.fov = 24
	vue.add_child(c)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-48, -35, 0)
	s.light_color = Color("fff0d6")
	s.light_energy = 1.5
	s.shadow_enabled = true
	s.directional_shadow_max_distance = 60
	vue.add_child(s)
	vue.add_child(pied)
	var boite: AABB
	if Reglages.REM.has(id):
		var n := Figurine.etage(maxi(1, lv))
		boite = _piece(id + n, Vector3.ZERO)
		if Reglages.REM[id].has("tour"):
			boite = boite.merge(_piece("t" + id + n, Vector3(0, 17, -4) * 0.1))
		if id == "sci":
			for k in [-1.0, 1.0]:
				_piece("lame", Vector3(17 * k, 7, 0) * 0.1)
				lames.append(pied.get_child(-1))
	else:
		boite = _piece(id, Vector3.ZERO)
	var m := boite.get_center()
	for q: Node3D in pied.get_children():
		q.position -= m
	var r := boite.size.length() * 0.5
	var d := r / tan(deg_to_rad(12)) * (0.86 if tourne else 0.80)
	c.position = Vector3(0, sin(0.5), cos(0.5)) * d
	c.look_at_from_position(c.position, Vector3.ZERO)
	face = ResourceLoader.exists("res://modeles/gens/%s.vox" % id)
	pied.rotation.y = PI - 0.4 if face else 0.75


func _piece(id: String, p: Vector3) -> AABB:
	var m := MeshInstance3D.new()
	m.mesh = Figurine.modele(id)
	m.position = p
	pied.add_child(m)
	var b := m.mesh.get_aabb()
	b.position += p
	return b


func _process(dt: float) -> void:
	if not tourne: return
	t += dt
	pied.rotation.y = PI + 0.4 * sin(t * 0.9 - 1.57) if face else 0.75 + t * 0.8
	for i in lames.size():
		lames[i].rotation.y += dt * 9 * (1 if i else -1)
