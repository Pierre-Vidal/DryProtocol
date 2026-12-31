@tool
extends SubViewportContainer
## La vue 3D de l'éditeur du hub : le sol, les objets, la caméra, et ce qu'il y a sous la souris.
## Un point du hub est un Vector2 en unités de jeu (1 unité = 1 voxel), x vers la droite et y vers le bas.

signal presse(p: Vector2, e: InputEventMouseButton)      # clic gauche
signal bouge(p: Vector2, e: InputEventMouseMotion)
signal relache(p: Vector2)
signal clic_droit
signal grandit(plus: bool)                                # Ctrl + molette
signal touche(e: InputEventKey)

const V := 0.1

var hub: Hub
var vue := SubViewport.new()
var cam := Camera3D.new()
var sol := Sol.new(512)
var noeuds := {}                         # clé d'objet -> Node3D
var fantome := Node3D.new()              # l'objet qu'on va poser
var rond := MeshInstance3D.new()         # le pinceau
var lasso := Panel.new()                 # le rectangle de choix
var cible := Vector2.ZERO
var dist := 2600.0
var incline := 58.0
var _bouton := 0
var _depart := Vector2.ZERO
var _tire := false


func _init() -> void:
	stretch = true
	focus_mode = Control.FOCUS_ALL
	clip_contents = true
	vue.own_world_3d = true
	vue.msaa_3d = Viewport.MSAA_4X
	vue.handle_input_locally = false
	add_child(vue)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color("2a1a13")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("cfd0e4")
	e.ambient_light_energy = 0.5
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.0
	cam.environment = e
	cam.fov = 30
	cam.near = 5
	cam.far = 2500
	vue.add_child(cam)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-50, -45, 0)
	s.light_color = Color("fff1d8")
	s.light_energy = 1.2
	s.shadow_enabled = true
	s.directional_shadow_max_distance = 700
	vue.add_child(s)
	var m := ShaderMaterial.new()
	m.shader = load("res://rendu/sol.gdshader")
	m.set_shader_parameter("relief", sol.texture)
	m.set_shader_parameter("blocs", 512.0)
	m.set_shader_parameter("grande_route", false)
	sol.matiere = m
	vue.add_child(sol)
	vue.add_child(fantome)
	var t := TorusMesh.new()
	t.inner_radius = 0.94
	t.outer_radius = 1.0
	t.rings = 48
	t.ring_segments = 6
	rond.mesh = t
	rond.material_override = _uni(Color("ffd23c"))
	rond.hide()
	vue.add_child(rond)
	var b := StyleBoxFlat.new()
	b.bg_color = Color(1, 0.82, 0.24, 0.12)
	b.border_color = Color("ffd23c")
	b.set_border_width_all(2)
	lasso.add_theme_stylebox_override("panel", b)
	lasso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lasso.hide()


static func _uni(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	m.no_depth_test = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.render_priority = 5
	return m


# ---------------- la carte ----------------
func montre(h: Hub) -> void:
	hub = h
	terrain_entier()
	objets()


func terrain_entier() -> void:
	var t := hub.taille()
	sol.change(hub, t / 2.0, 0.0, t / 2.0 - Vector2.ONE)


func objets() -> void:
	for n in noeuds.values(): n.queue_free()
	noeuds.clear()
	for q in hub.objets: ajoute(q)


func ajoute(q: Dictionary) -> void:
	var n := Node3D.new()
	habille(n, q.id)
	vue.add_child(n)
	noeuds[q.k] = n
	place(q)


func enleve(k: int) -> void:
	if noeuds.has(k):
		noeuds[k].queue_free()
		noeuds.erase(k)


## Met l'objet à sa place, posé sur le sol.
func place(q: Dictionary) -> void:
	_met(noeuds[q.k], q)


func _met(n: Node3D, q: Dictionary) -> void:
	n.position = Vector3(q.x, hub.marche(Vector2(q.x, q.y)), q.y) * V
	n.rotation.y = -deg_to_rad(q.a) - PI
	n.scale = Vector3.ONE * q.get("t", 1.0)


## Le modèle, plus un nom au-dessus des personnages, du départ et de la sortie.
func habille(n: Node3D, id: String) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()
	var m := MeshInstance3D.new()
	m.name = "corps"
	n.add_child(m)
	var nom := ""
	if id in ["sortie", "controle"]:
		var t := TorusMesh.new()
		t.inner_radius = Hub.RSORTIE * V * 0.9
		t.outer_radius = Hub.RSORTIE * V
		t.ring_segments = 6
		m.mesh = t
		m.material_override = _uni(Color("ffb02e" if id == "sortie" else "ff4a30"))
		nom = "SORTIE" if id == "sortie" else "CONTRÔLE DES DRONES"
	else:
		m.mesh = Figurine.modele("cab0" if id == "depart" else "cab" if id == "reprise" else id)
		if id == "depart": nom = "DÉPART"
		elif id == "reprise": nom = "RETOUR"
		elif Hub.personne(id): nom = Dialogues.de(id).nom
	if nom != "":
		var l := Label3D.new()
		l.text = nom
		l.font_size = 48
		l.outline_size = 14
		l.pixel_size = 0.00042
		l.fixed_size = true
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		l.no_depth_test = true
		l.modulate = Color("ffd84a")
		l.position.y = 8.5
		n.add_child(l)


## Entoure les objets choisis.
func encadre(cles: Array) -> void:
	for k in noeuds:
		var n: Node3D = noeuds[k]
		var c := n.get_node_or_null("cadre")
		if cles.has(k) and c == null: n.add_child(_cadre(n.get_node("corps").mesh))
		elif not cles.has(k) and c:
			n.remove_child(c)
			c.queue_free()


static func _cadre(maille: Mesh) -> MeshInstance3D:
	var b := maille.get_aabb().grow(0.15) if maille else AABB(Vector3(-1, 0, -1), Vector3(2, 2, 2))
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in 8:
		for j in [1, 2, 4]:
			if i & j == 0:
				im.surface_add_vertex(b.get_endpoint(i))
				im.surface_add_vertex(b.get_endpoint(i | j))
	im.surface_end()
	var m := MeshInstance3D.new()
	m.name = "cadre"
	m.mesh = im
	m.material_override = _uni(Color("12e6f5"))
	var t := TorusMesh.new()              # et un anneau par terre
	t.outer_radius = maxf(b.size.x, b.size.z) * 0.5 + 1.2
	t.inner_radius = t.outer_radius - 0.45
	t.ring_segments = 6
	var a := MeshInstance3D.new()
	a.mesh = t
	a.material_override = m.material_override
	a.position = Vector3(b.get_center().x, 0.2, b.get_center().z)
	m.add_child(a)
	return m


# ---------------- caméra ----------------
func cadre_tout() -> void:
	cible = hub.taille() / 2.0
	dist = maxf(hub.taille().y * 2.0, hub.taille().x * 2.0 / maxf(size.aspect(), 0.3))
	camera()


func camera() -> void:
	dist = clampf(dist, 260.0, 16000.0)
	if hub: cible = cible.clamp(Vector2.ZERO, hub.taille())
	var i := deg_to_rad(incline)
	var c := Vector3(cible.x, 0, cible.y) * V
	cam.look_at_from_position(c + Vector3(0, sin(i), cos(i)) * dist * V, c, Vector3.UP if incline < 89.0 else Vector3.FORWARD)


## Le point du sol sous la souris.
func au_sol(ecran: Vector2) -> Vector2:
	var o := cam.project_ray_origin(ecran)
	var n := cam.project_ray_normal(ecran)
	if n.y > -0.01: return cible
	var q := o - n * (o.y / n.y)
	if hub:
		for i in 3: q = o - n * ((o.y - hub.marche(Vector2(q.x, q.z) / V) * V) / n.y)
	return Vector2(q.x, q.z) / V


## L'objet sous la souris (sa clé), ou -1. Le plus proche de la caméra gagne.
func sous(ecran: Vector2) -> int:
	var o := cam.project_ray_origin(ecran)
	var n := cam.project_ray_normal(ecran)
	var bon := -1
	var d := INF
	for k in noeuds:
		var m: MeshInstance3D = noeuds[k].get_node("corps")
		if m.mesh == null: continue
		var t := (noeuds[k] as Node3D).global_transform.affine_inverse()
		var p = m.mesh.get_aabb().grow(0.2).intersects_ray(t * o, t.basis * n)
		if p is Vector3 and (noeuds[k].global_transform * p).distance_to(o) < d:
			d = (noeuds[k].global_transform * p).distance_to(o)
			bon = k
	return bon


func a_l_ecran(p: Vector2) -> Vector2:
	return cam.unproject_position(Vector3(p.x, hub.marche(p), p.y) * V)


func pinceau(p: Vector2, rayon: float) -> void:
	rond.visible = rayon > 0.0
	if rayon <= 0.0: return
	rond.position = Vector3(p.x, hub.marche(p) + 2.0, p.y) * V
	rond.scale = Vector3(rayon * V, 1, rayon * V)


# ---------------- souris et clavier ----------------
func _gui_input(e: InputEvent) -> void:
	if hub == null: return
	if e is InputEventMouseButton:
		if e.pressed: grab_focus()
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed and (e.ctrl_pressed or e.meta_pressed): grandit.emit(e.button_index == MOUSE_BUTTON_WHEEL_UP)
				elif e.pressed:
					var avant := au_sol(e.position)
					dist *= 0.88 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.13
					camera()
					cible += avant - au_sol(e.position)      # on zoome vers la souris
					camera()
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE:
				if e.pressed:
					_bouton = e.button_index
					_depart = e.position
					_tire = false
				elif _bouton == e.button_index:
					_bouton = 0
					if not _tire and e.button_index == MOUSE_BUTTON_RIGHT: clic_droit.emit()
			MOUSE_BUTTON_LEFT:
				if e.pressed: presse.emit(au_sol(e.position), e)
				else: relache.emit(au_sol(e.position))
		accept_event()
	elif e is InputEventMouseMotion:
		if _bouton:
			if e.position.distance_to(_depart) > 4.0: _tire = true
			if _tire:
				cible += au_sol(e.position - e.relative) - au_sol(e.position)
				camera()
		else: bouge.emit(au_sol(e.position), e)
	elif e is InputEventKey and e.pressed: touche.emit(e)
