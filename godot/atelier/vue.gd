@tool
extends SubViewportContainer
## La vue 3D de l'atelier : montre le modèle, dit quelle pièce est sous la souris, fait glisser celle qu'on tient.
## Repère des pièces : x = côté, y = profondeur (négatif = avant), z = hauteur. Un voxel = une unité.

signal pose(pos: Array)              # clic avec une pièce en main
signal choisie(rang: int, ajoute: bool)      # clic sur une pièce (-1 : dans le vide) ; ajoute : Ctrl ou Maj
signal menu(rang: int)               # clic droit sans bouger
signal survolee(rang: int)
signal fleche(k: int, pas: int, etat: int)   # etat : 0 on la prend, 1 on tire, 2 on lâche ; k >= 3 : un quart de tour
signal saisie(rang: int)             # on commence à tirer une pièce
signal lachee
signal touche(e: InputEventKey)

const Fleches := preload("fleches.gd")
const Maillage := preload("res://addons/vox/maillage.gd")

var vue := SubViewport.new()
var cam := Camera3D.new()
var corps := MeshInstance3D.new()
var ajout := MeshInstance3D.new()                # la tourelle, montrée pour se rendre compte
var tenue: Array[MeshInstance3D] = [MeshInstance3D.new(), MeshInstance3D.new()]
var cadre := MeshInstance3D.new()
var cadre_survol := MeshInstance3D.new()
var fleches := Fleches.new()
var repere := Label.new()
var bulle := Label.new()                         # petit texte à côté de la souris
var cible := Vector3(0, 12, 0)
var lacet := 0.7
var tangage := 0.45
var dist := 130.0

var plan := {}                                   # dernier assemblage montré
var main_ := {}                                  # pièce tenue : {taille, bas, haut, miroir}
var main_pos: Array = []
var _bouton := 0
var _depart := Vector2.ZERO
var _bouge := false
var _sous := -1
var _vu := -1
var _poignee := -1
var _base := 0.0
var _prise := Vector3.ZERO                       # où étaient les flèches quand on en a pris une
var _pas := 0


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
	e.background_color = Color("3b3632")
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color("d9cfe0")
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_white = 4.0
	cam.environment = e
	cam.fov = 35
	cam.near = 1
	cam.far = 2000
	vue.add_child(cam)
	var s := DirectionalLight3D.new()
	s.rotation_degrees = Vector3(-48, 145, 0)
	s.light_color = Color("fff0d6")
	s.light_energy = 1.5
	s.shadow_enabled = true
	s.directional_shadow_max_distance = 500
	vue.add_child(s)
	for m: Node3D in [corps, ajout, tenue[0], tenue[1], cadre, cadre_survol, fleches, _sol()]:
		vue.add_child(m)
	repere.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE, Control.PRESET_MODE_MINSIZE, 10)
	repere.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	repere.grow_vertical = Control.GROW_DIRECTION_BEGIN
	repere.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bulle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bulle.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	bulle.add_theme_constant_override("outline_size", 6)
	bulle.hide()
	mouse_exited.connect(func() -> void: _survole(-1))
	_camera()


func _sol() -> MeshInstance3D:
	var im := ImmediateMesh.new()
	im.surface_begin(Mesh.PRIMITIVE_LINES, _trait())
	for i in range(-8, 9):
		var c := Color("c98b2e") if i == 0 else Color(1, 1, 1, 0.13)
		for l: Array in [[Vector3(i * 8, 0, -64), Vector3(i * 8, 0, 64)], [Vector3(-64, 0, i * 8), Vector3(64, 0, i * 8)]]:
			if i == 0 and l[0].x != 0:
				c = Color(1, 1, 1, 0.13)
			im.surface_set_color(c)
			im.surface_add_vertex(l[0])
			im.surface_set_color(c)
			im.surface_add_vertex(l[1])
	for l: Array in [[0, -76, -5, -69], [0, -76, 5, -69], [0, -76, 0, -64]]:       # flèche : l'avant
		for k in 2:
			im.surface_set_color(Color("ffb02e"))
			im.surface_add_vertex(Vector3(l[k * 2], 0, l[k * 2 + 1]))
	im.surface_end()
	var m := MeshInstance3D.new()
	m.mesh = im
	m.position.y = -0.05
	var t := Label3D.new()
	t.text = "AVANT"
	t.font_size = 64
	t.pixel_size = 0.1
	t.position = Vector3(0, 0, -81)
	t.rotation_degrees = Vector3(-90, 180, 0)
	t.modulate = Color("ffb02e")
	m.add_child(t)
	return m


static func _trait() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m


func _camera() -> void:
	tangage = clampf(tangage, -0.3, 1.55)
	dist = clampf(dist, 12, 700)
	var d := Vector3(sin(lacet) * cos(tangage), sin(tangage), -cos(lacet) * cos(tangage))
	var haut := Vector3.UP if tangage < 1.5 else Vector3(-sin(lacet), 0, cos(lacet))
	cam.size = dist * 0.63
	cam.look_at_from_position(cible + d * (dist if cam.projection == Camera3D.PROJECTION_PERSPECTIVE else 600.0), cible, haut)
	fleches.regle(cam, dist)


## Vue droite (de face, de côté, de dessus) sans perspective, ou vue libre.
func regarde(l: float, t: float, droite: bool) -> void:
	lacet = l
	tangage = t
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL if droite else Camera3D.PROJECTION_PERSPECTIVE
	_camera()


## Se rapproche d'une boîte [coin bas, coin haut].
func approche(b: Array) -> void:
	var m := (Vector3(b[0]) + Vector3(b[1])) * 0.5
	cible = place_godot(m)
	dist = maxf(45, (Vector3(b[1]) - Vector3(b[0])).length() * 3)
	_camera()


func cadre_tout() -> void:
	var t: Vector3i = plan.get("taille", Vector3i(30, 60, 30))
	cible = Vector3(0, t.z * 0.45, 0)
	dist = maxf(40, Vector3(t).length() * 1.75) * clampf(size.y / maxf(size.x, 1) * 1.1, 1, 2)
	_camera()


func montre(r: Dictionary) -> void:
	plan = r
	corps.mesh = Maillage.maille(r, 1.0)
	if _poignee < 0:
		_survole(-1)


# ---------------- pièce tenue, pièce choisie ----------------
func prend(maillage: Mesh, infos: Dictionary) -> void:
	main_ = infos
	for i in 2:
		tenue[i].mesh = maillage
		tenue[i].visible = false
		tenue[i].transform = Transform3D.IDENTITY
	if maillage:
		_suit(get_local_mouse_position())


func montre_tenue(pos: Array) -> void:
	main_pos = pos
	for i in 2:
		tenue[i].visible = i == 0 or main_.get("miroir", true)
		var s := 1.0 if i == 0 else -1.0
		tenue[i].transform = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3(-pos[0] * s, pos[2], pos[1]))


## Pièces qu'on tire avec une flèche : a tel quel, b recopié de l'autre côté.
func tire(a: Mesh, b: Mesh) -> void:
	tenue[0].mesh = a
	tenue[1].mesh = b
	decale(Vector3i.ZERO)


func decale(d: Vector3i) -> void:
	for i in 2:
		var s := 1.0 if i == 0 else -1.0
		tenue[i].visible = true
		tenue[i].transform = Transform3D(Basis.from_scale(Vector3(s, 1, 1)), Vector3(-d.x * s, d.z, d.y))


## Les flèches vont au milieu de cette boîte ; rien : on les cache.
func poignees(b: Array) -> void:
	fleches.visible = not b.is_empty()
	if b.size():
		var m := (Vector3(b[0]) + Vector3(b[1])) * 0.5
		fleches.position = place_godot(m)
		fleches.regle(cam, dist)


## boites : [[coin bas, coin haut]] dans le repère des pièces.
func encadre(boites: Array) -> void:
	cadre.mesh = _cadres(boites, Color("ffd23c"))


func montre_survol(boites: Array) -> void:
	cadre_survol.mesh = _cadres(boites, Color(1, 1, 1, 0.55))


static func _cadres(boites: Array, coul: Color) -> Mesh:
	if boites.is_empty():
		return null
	var im := ImmediateMesh.new()
	var m := _trait()
	m.no_depth_test = true
	im.surface_begin(Mesh.PRIMITIVE_LINES, m)
	for b: Array in boites:
		var a := Vector3(b[0]) - Vector3.ONE * 0.2
		var z := Vector3(b[1]) + Vector3.ONE * 0.2
		for ax in 3:
			for k in 4:
				var p := a
				p[(ax + 1) % 3] = z[(ax + 1) % 3] if k & 1 else a[(ax + 1) % 3]
				p[(ax + 2) % 3] = z[(ax + 2) % 3] if k & 2 else a[(ax + 2) % 3]
				var q := p
				q[ax] = z[ax]
				for v: Vector3 in [p, q]:
					im.surface_set_color(coul)
					im.surface_add_vertex(place_godot(v))
	im.surface_end()
	return im


# ---------------- souris ----------------
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		_clic(e)
		accept_event()
	elif e is InputEventMouseMotion:
		_glisse(e)
	elif e is InputEventKey and e.pressed:
		touche.emit(e)


func _clic(e: InputEventMouseButton) -> void:
	if e.pressed:
		grab_focus()
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				dist *= 0.89 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 1.12
				_camera()
			_:
				_bouton = e.button_index
				_depart = e.position
				_bouge = false
				if _bouton == MOUSE_BUTTON_LEFT and main_.is_empty():
					_poignee = fleches.sous(e.position, _point)
					if _poignee >= 0:
						_sous = -1
						_pas = 0
						_prise = fleches.position
						_base = _le_long(e.position) if _poignee < 3 else 0.0
						if _poignee < 3:
							fleche.emit(_poignee, 0, 0)
						return
					var plus: bool = e.ctrl_pressed or e.shift_pressed or e.meta_pressed
					var t := vise(e.position)
					_sous = -1 if plus else t.qui
					choisie.emit(t.qui, plus)
		return
	if e.button_index != _bouton:
		return
	_bouton = 0
	if _poignee >= 0:
		var k := _poignee
		_poignee = -1
		if k < 3 or fleches.sous(e.position, _point) == k:
			fleche.emit(k, _pas, 2)
		return
	if e.button_index == MOUSE_BUTTON_LEFT:
		if main_.is_empty():
			return
		if main_.get("tiree", false):
			lachee.emit()
		else:
			_suit(e.position)
			pose.emit(main_pos)
	elif e.button_index == MOUSE_BUTTON_RIGHT and not _bouge:
		menu.emit(vise(e.position).qui if main_.is_empty() else -1)


## Échap pendant qu'on tire une flèche.
func abandonne() -> void:
	_poignee = -1
	_bouton = 0


func _le_long(p: Vector2) -> float:
	var ech := Vector2(vue.size) / size
	return fleches.avance(_poignee, _prise, cam.project_ray_origin(p * ech), cam.project_ray_normal(p * ech))


func _survole(rang: int) -> void:
	if rang != _vu:
		_vu = rang
		survolee.emit(rang)


func dit(t: String, p := Vector2.ZERO) -> void:
	bulle.visible = t != ""
	bulle.text = t
	bulle.reset_size()
	bulle.position = (p + Vector2(18, 14)).clamp(Vector2.ZERO, (size - bulle.size).clamp(Vector2.ZERO, size))


func _glisse(e: InputEventMouseMotion) -> void:
	if _poignee >= 0:
		if _poignee < 3:
			var n := roundi(_le_long(e.position) - _base)
			if n != _pas:
				_pas = n
				fleche.emit(_poignee, n, 1)
			dit("%s %+d" % [Fleches.NOMS[_poignee], n], e.position)
		return
	if _bouton == 0 and main_.is_empty():
		var k := fleches.sous(e.position, _point)
		if k != fleches.survol:
			fleches.allume(k)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if k >= 0 else Control.CURSOR_ARROW
		_survole(vise(e.position).qui if k < 0 else -1)
		if k >= 0:
			dit("Tirer : " + Fleches.NOMS[k].to_lower() if k < 3 else "Un quart de tour", e.position)
		elif bulle.visible:
			dit(bulle.text if _vu >= 0 else "", e.position)
	elif _bouton or not main_.is_empty():
		_survole(-1)
		dit("")
	if _bouton and e.position.distance_to(_depart) > 5:
		_bouge = true
	match _bouton:
		MOUSE_BUTTON_RIGHT:
			if _bouge:
				lacet += e.relative.x * 0.008
				tangage += e.relative.y * 0.008
				cam.projection = Camera3D.PROJECTION_PERSPECTIVE
				_camera()
		MOUSE_BUTTON_MIDDLE:
			var k := dist * 0.0009
			cible += (-cam.basis.x * e.relative.x + cam.basis.y * e.relative.y) * k
			_camera()
		MOUSE_BUTTON_LEFT:
			if _bouge and _sous >= 0 and main_.is_empty():
				saisie.emit(_sous)
			if not main_.is_empty():
				_suit(e.position)
		_:
			if not main_.is_empty():
				_suit(e.position)


func _suit(p: Vector2) -> void:
	if not Rect2(Vector2.ZERO, size).has_point(p):
		return
	montre_tenue(place(vise(p)))


## Où va la pièce tenue quand on vise cet endroit : collée contre la face visée.
func place(t: Dictionary) -> Array:
	var h: Vector3 = t.point
	var n: Vector3i = t.normale
	var bas: Vector3i = main_.bas
	var haut: Vector3i = main_.haut
	var o := Vector3i.ZERO
	for k in 3:
		if n[k] > 0:
			o[k] = roundi(h[k]) - bas[k]
		elif n[k] < 0:
			o[k] = roundi(h[k]) - haut[k]
		else:
			o[k] = roundi(h[k] - (bas[k] + haut[k]) * 0.5)
	o.z = maxi(o.z, -bas.z)
	var r := [o.x + main_.taille.x / 2, o.y + main_.taille.y / 2, o.z]
	if n.x == 0 and absi(r[0]) <= 2:                  # aimant : on tombe pile au milieu
		r[0] = 0
	return r


## Repère des pièces -> Godot. Le voxel 0 va de 0 à 1 : son milieu est sur l'axe.
static func place_godot(p: Vector3) -> Vector3:
	return Vector3(0.5 - p.x, p.z, p.y - 0.5)


## Suit le regard dans la grille : première case pleine, sinon le sol.
func vise(p: Vector2) -> Dictionary:
	var ech := Vector2(vue.size) / size if size.x > 0 else Vector2.ONE
	var a := cam.project_ray_origin(p * ech)
	var v := cam.project_ray_normal(p * ech)
	var o := Vector3(0.5 - a.x, a.z + 0.5, a.y)             # l'inverse de place_godot
	var d := Vector3(-v.x, v.z, v.y)
	for k in 3:
		if absf(d[k]) < 0.00001:
			d[k] = 0.00001
	var t: Vector3i = plan.get("taille", Vector3i.ZERO)
	var bas := Vector3(-t.x / 2, -t.y / 2, 0)
	var haut := bas + Vector3(t)
	var t0 := 0.0
	var t1 := INF
	var ax := 2
	for k in 3:
		var u := (bas[k] - o[k]) / d[k]
		var w := (haut[k] - o[k]) / d[k]
		if minf(u, w) > t0:
			t0 = minf(u, w)
			ax = k
		t1 = minf(t1, maxf(u, w))
	if t0 < t1 and t.z > 0:
		var q := o + d * (t0 + 0.0001) - bas
		var c := Vector3i(clampi(floori(q.x), 0, t.x - 1), clampi(floori(q.y), 0, t.y - 1), clampi(floori(q.z), 0, t.z - 1))
		var pas := Vector3i(signi(int(signf(d.x))), signi(int(signf(d.y))), signi(int(signf(d.z))))
		var suiv := Vector3.ZERO
		for k in 3:
			suiv[k] = (bas[k] + c[k] + (1 if pas[k] > 0 else 0) - o[k]) / d[k]
		var ici := t0
		while true:
			var i: int = plan.qui[c.x + c.y * t.x + c.z * t.x * t.y]
			if i:
				var n := Vector3i.ZERO
				n[ax] = -pas[ax]
				return {"qui": i - 1, "point": o + d * ici, "normale": n}
			ax = 0 if suiv.x < suiv.y and suiv.x < suiv.z else (1 if suiv.y < suiv.z else 2)
			ici = suiv[ax]
			c[ax] += pas[ax]
			if c[ax] < 0 or c[ax] >= t[ax]:
				break
			suiv[ax] += absf(1.0 / d[ax])
	var s := -o.z / d.z if d.z < 0 else 0.0           # le sol
	if s <= 0 or s > 1500:
		s = dist if cam.projection == Camera3D.PROJECTION_PERSPECTIVE else 600.0
	var h := o + d * s
	return {"qui": -1, "point": Vector3(clampf(h.x, -100, 100), clampf(h.y, -120, 120), 0), "normale": Vector3i(0, 0, 1)}


## L'inverse de vise : où se trouve ce point à l'écran (sert aux essais).
func ecran(p: Vector3) -> Vector2:
	return _point(place_godot(p))


func _point(p: Vector3) -> Vector2:
	return cam.unproject_position(p) * size / Vector2(vue.size)
