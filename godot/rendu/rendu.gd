class_name Rendu
extends Node3D
## Affiche une Partie en 3D. Ne modifie jamais la simulation, à part vider les traces de pneus une fois posées.

const FOV := 30.0
const V := 0.1
const RAYON := 1130.0         # jusqu'où le sol est fabriqué autour de la caméra
const SABLE := ["d99a58", "cf8b49", "e2a868", "c47f42"]
const FEU := ["fff6cf", "ffd45a", "ff9a2e", "f0561a", "a8280f"]
const FUMEE := ["6b574b", "57463d", "806a5b"]
const GIVRE := ["e4faff", "b4ecff", "84d4f4"]
const VIOLET := ["b06ad8", "8a4cb4", "6d5479"]
const ACIDE := ["d8ff5a", "a6e02e", "7cb81f"]

var P: Partie
var cam := Camera3D.new()
var soleil := DirectionalLight3D.new()
var env := Environment.new()
var phares: Array[SpotLight3D] = []
var flashs: Array[OmniLight3D] = []
var zoom := 1.0
var incline := 58.0
var lacet := 0.0
var inst := 0
var jour := 0.0

var figs := {}                # Engin -> Figurine
var decor := {}               # Objet -> MeshInstance3D
var lots := {}
var marques: Lot              # au sol
var traces: Lot
var brulures: Lot
var sang: Lot                 # taches de sang
var i_sa := 0
var bouffees: Lot             # poussière, feu, fumée…
var i_bo := 0
var cubes: Lot                # particules
var voiles: Lot               # gaz, bouclier
var traits: Lot               # éclairs, attelages
var i_tr := 0
var i_br := 0
var sol := Sol.new()
var cam_h := 0.0
var c_sable: Array[Color] = []
var c_feu: Array[Color] = []
var c_fum: Array[Color] = []
var c_givre: Array[Color] = []
var c_acide: Array[Color] = []
var c_vio: Array[Color] = []
var gens := {}                # id du lieu -> MeshInstance3D du personnage


func _ready() -> void:
	for q in [[SABLE, c_sable], [FEU, c_feu], [FUMEE, c_fum], [GIVRE, c_givre], [ACIDE, c_acide], [VIOLET, c_vio]]:
		for h in q[0]:
			q[1].append(Color(h))
	cam.fov = FOV
	cam.near = 5.0
	cam.far = 420.0
	add_child(cam)
	cam.make_current()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("c98a55")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 1.6
	env.ssao_power = 1.5
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.15
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil.shadow_enabled = true
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	soleil.directional_shadow_split_1 = 0.55
	soleil.directional_shadow_blend_splits = false
	soleil.shadow_blur = 0.7
	soleil.shadow_normal_bias = 1.0
	add_child(soleil)
	for i in 6:
		var o := OmniLight3D.new()
		o.light_color = Color("ff9c45")
		o.visible = false
		o.omni_attenuation = 1.4
		add_child(o)
		flashs.append(o)
	for i in 2:
		var s := SpotLight3D.new()
		s.light_color = Color("ffe2ac")
		s.spot_range = 48.0
		s.spot_angle = 24.0
		s.spot_attenuation = 0.8
		add_child(s)
		phares.append(s)
	sol.matiere = _shader("sol")
	add_child(sol)
	var cube := BoxMesh.new()
	traces = Lot.neuf(self, cube, 3000, _shader("marques", -3), true)
	traces.material_override.set_shader_parameter("duree", 11.0)
	brulures = Lot.neuf(self, cube, 80, _shader("marques", -2), true)
	brulures.material_override.set_shader_parameter("duree", 40.0)
	sang = Lot.neuf(self, cube, 260, _shader("marques", -2), true)
	sang.material_override.set_shader_parameter("duree", 70.0)
	marques = Lot.neuf(self, cube, 2600, _shader("marques", -1), true)
	for m: ShaderMaterial in [sol.matiere, traces.material_override, brulures.material_override, sang.material_override, marques.material_override]:
		m.set_shader_parameter("relief", sol.texture)
	cubes = Lot.neuf(self, cube, 1400, _shader("cubes"), true)
	bouffees = Lot.neuf(self, cube, 3600, _shader("bouffees"), true)
	bouffees.material_override.set_shader_parameter("vent", Partie.VENT.x * 0.6)
	voiles = Lot.neuf(self, cube, 700, _shader("voile", 2), true)
	traits = Lot.neuf(self, cube, 900, _shader("cubes"), true)
	for q in [["balle", 420], ["balle_e", 420], ["obus", 60], ["roquette", 90], ["lame", 40], ["glacon", 120], ["xp1", 300], ["xp5", 300], ["caisse", 12], ["bidon", 30], ["drone", 48], ["mine", 100], ["fut", 40], ["bonbonne", 8], ["helice", 12], ["fanion", 24], ["battant", 2]]\
		+ (Vie.SORTES.keys() + ["virevoltant", "pales"]).map(func(n): return [n, 48]):
		lots[q[0]] = Lot.neuf(self, Figurine.modele(q[0]), q[1], null, false, q[0] in ["caisse", "bidon", "drone", "fut", "obus", "bonbonne", "helice", "fanion", "battant"] or Vie.SORTES.has(q[0]) or q[0] in ["virevoltant", "pales"])


func _shader(nom: String, ordre := 0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://rendu/%s.gdshader" % nom)
	m.render_priority = ordre
	return m


## Change de partie : on oublie tout ce qui était affiché.
func branche(partie: Partie) -> void:
	P = partie
	for f in figs.values(): f.queue_free()
	for m in decor.values(): m.queue_free()
	for m in gens.values(): m.queue_free()
	figs.clear()
	decor.clear()
	gens.clear()
	for l: Lot in [traces, brulures, sang, bouffees]:
		for i in l.cap:
			l.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	i_tr = 0
	i_br = 0
	i_sa = 0
	zoom = _zoom_voulu()
	sol.matiere.set_shader_parameter("grande_route", not P.aventure and P.hub == null)
	sol.change(P.terrain, P.cam, RAYON)
	cam_h = Figurine.sol(P.cam) * V


func _zoom_voulu() -> float:
	if P.mode == "menu":
		return 1.5
	if P.film: return 0.98
	if P.hub: return 0.92 - 0.16 * P.regard if P.boost else 1.12 - 0.34 * P.regard
	return 0.84 if not P.boss.is_empty() else 1.0 - (P.rem.size() + 2.0 * int(P.aventure)) * 0.016


# ---------------- image ----------------
func maj(dt: float) -> void:
	inst += 1
	_camera(dt)
	_lumiere()
	_vehicules()
	_decor()
	if P.missions: _missions()
	if P.hub: _hub()
	if not P.portail.is_empty() and P.portail.p.distance_to(P.cam) < P.vue_r + 260.0: _portail()
	_au_sol()
	_tirs()
	_particules()
	_eclairs()
	var o := Figurine.m3(P.cam)
	for l: Lot in [marques, cubes, voiles, traits] + lots.values():
		l.montre(o)
	for l: Lot in [traces, brulures, sang, bouffees]:
		l.multimesh.visible_instance_count = l.cap
		l.custom_aabb = marques.custom_aabb
		if l != bouffees: l.material_override.set_shader_parameter("temps", P.rt)


func _camera(dt: float) -> void:
	var menu := P.mode == "menu"
	zoom += (_zoom_voulu() - zoom) * minf(1.0, 1.6 * dt)
	incline = 40.0 if menu else 58.0
	lacet = deg_to_rad(22.0) if menu else 0.0
	var ratio := get_viewport().get_visible_rect().size.aspect()
	var d := 123.0 / zoom * maxf(1.0, 1.35 / ratio)
	var i := deg_to_rad(incline)
	var s := P.shake * V * 0.9
	cam_h += (Figurine.sol(P.cam) * V - cam_h) * minf(1.0, 2.0 * dt)
	var but := Vector3(P.cam.x * V, cam_h, P.cam.y * V) + Vector3(randf_range(-s, s), 0, randf_range(-s, s)) + (Vector3(-1, 0, -5.5) if menu else Vector3.ZERO)
	cam.position = but + Vector3(sin(lacet) * cos(i), sin(i), cos(lacet) * cos(i)) * d
	cam.look_at(but, Vector3.UP)
	soleil.directional_shadow_max_distance = d * 1.75
	sol.suit(P.cam, RAYON)
	# rayon de sol visible autour du camion : c'est au-delà que les ennemis arrivent
	var t := get_viewport().get_visible_rect().size
	var loin := 0.0
	for c: Vector2 in [Vector2.ZERO, Vector2(t.x, 0), Vector2(0, t.y), t]:
		var q := au_sol(c)
		if q != Vector2.INF:
			loin = maxf(loin, q.distance_to(P.cam))
	P.vue_r = clampf(loin, 500, 1050) if not menu else 900.0


## Point du sol (unités de jeu) sous un pixel de l'écran.
func au_sol(ecran: Vector2) -> Vector2:
	var o := cam.project_ray_origin(ecran)
	var n := cam.project_ray_normal(ecran)
	if n.y > -0.01:
		return Vector2.INF
	var q := o - n * ((o.y - cam_h) / n.y)
	for i in 3:                # on corrige avec la hauteur du sol trouvé
		q = o - n * ((o.y - Figurine.sol(Vector2(q.x, q.z) / V) * V) / n.y)
	return Vector2(q.x, q.z) / V


func a_l_ecran(p: Vector2, z := 0.0) -> Vector2:
	return cam.unproject_position(Figurine.m3(p, z))


func _lumiere() -> void:
	jour = 0.42 if P.mode == "menu" else clampf((P.t - P.cyc0) / Reglages.TBOSS, 0, 1)
	if P.cycle > 0: jour = 1.0
	if P.hub: jour = 0.34
	if P.aventure: jour = 0.5 - 0.5 * cos(P.t / 130.0)      # le jour et la nuit se suivent
	var a := clampf(jour / 0.55, 0, 1)
	var b := clampf((jour - 0.55) / 0.45, 0, 1)
	soleil.light_color = Color("fff1d8").lerp(Color("ffc98a"), a).lerp(Color("ff9d6e"), b)
	soleil.light_energy = lerpf(lerpf(1.12, 1.22, a), 1.0, b)
	soleil.rotation = Vector3(-deg_to_rad(lerpf(lerpf(56, 42, a), 26, b)), deg_to_rad(lerpf(-32, -58, jour)), 0)
	env.ambient_light_color = Color("cfd2ea").lerp(Color("d3b4c0"), a).lerp(Color("9088ae"), b)
	env.ambient_light_energy = lerpf(lerpf(0.42, 0.46, a), 0.6, b)
	var nuit := smoothstep(0.15, 0.8, b)
	for i in 2:
		var s := phares[i]
		s.visible = nuit > 0.02 and not P.cab.mort
		s.light_energy = 9.0 * nuit
		var k := i * 2.0 - 1.0
		s.position = Figurine.m3(P.cab.p + P.cab.dir() * 36.0 + P.cab.cote_droit() * 11.0 * k, 14.0 + P.cab.lift)
		s.rotation = Vector3(-0.12, -P.cab.a - PI / 2 - 0.05 * k, 0)
	# les explosions éclairent autour d'elles
	var j := 0
	for q in P.ring:
		if q.lum and j < flashs.size():
			var o := flashs[j]
			j += 1
			o.visible = true
			o.position = Figurine.m3(q.p, 22)
			o.omni_range = q.R * V * 3.2
			o.light_energy = 3.5 * (1.0 - q.t / q.m)
	for i in range(j, flashs.size()):
		flashs[i].visible = false


func _fig(e: Engin) -> Figurine:
	var f: Figurine = figs.get(e)
	if f == null:
		f = Figurine.new()
		add_child(f)
		figs[e] = f
	f.vu = inst
	return f


func _vehicules() -> void:
	var c := P.cab
	var menu := P.mode == "menu"
	if not c.mort:
		var f := _fig(c)
		if P.boost: f.habille("cab", "cab", "tgun", -9, 34)
		else: f.habille("cab0", "cab0")
		f.place(c.p, c.lift + absf(sin(P.rt * (17.0 if P.boost else 23.0))) * (0.7 if P.boost else 1.8), c.a, c.a if menu else c.ta)
		f.rotation.z += -c.vr * 0.018
		f.etat(Color(0, 0, 0, 0), 1.0 if c.fl > 0 else 0.0)
		f.rougit(c.sang)
	var av := null if c.mort else c
	for s in P.gares:              # garés près de la grande porte du hub
		if s.p.distance_to(P.cam) < P.vue_r + 200.0: _wagon(s)
	for s in P.rem:
		if s.explose:
			av = null
			continue
		var f := _wagon(s)
		if s.id == "sci":
			var r: float = s.st.r / 44.0
			for i in 2:
				var k := i * 2.0 - 1.0
				f.lames[i].visible = s.ko <= 0
				f.lames[i].position = Vector3(17 * r * k, 7, 0) * V
				f.lames[i].rotation.y = -s.rot * k
				f.lames[i].scale = Vector3(r * 1.15, 1.0, r * 1.15)
				f.lames[i].set_instance_shader_parameter("teinte", Color(1.0, 0.35, 0.1, 0.55 if s.chaud > 0 else 0.0))
		if av:
			_trait(Figurine.m3(av.p - av.dir() * 24.0, 8 + av.lift), Figurine.m3(s.p + s.dir() * 28.0, 8), 4, Color("2a1a13"))
		av = s
		if s.ko <= 0.0:
			for d in s.drones:
				lots.drone.pose(Transform3D(Figurine.cap3(d.a), Figurine.m3(d.p, 34 + sin(P.rt * 5 + d.ph) * 3)))
	for e in P.ens:
		if e.mort: continue
		var f := _fig(e)
		match e.id:
			"jeep": f.habille("jeep", "jeep", "tjeep", -11, 14)
			"artil": f.habille("artil", "artil", "tartil", -17, 14)
			"bossw": f.habille(e.kd, "bossw" + e.kd, "tboss" if e.kd in ["g", "f"] else "", 0, 34 if e.kd == "g" else 40)
			_: f.habille(e.id, e.id)
		f.place(e.p, absf(sin(P.rt * 16.0 + e.ph)) * 0.6 if e.v > 20 else 0.0, e.a, e.ta)
		var t := Color(0, 0, 0, 0)
		if e.glace > 0: t = Color(0.62, 0.90, 1.0, 0.78)
		elif e.acide > 0: t = Color(0.55, 0.85, 0.12, 0.42)
		elif e.pet > 0: t = Color(0.03, 0.02, 0.02, 0.55)
		elif e.gel > 0.1: t = Color(0.62, 0.90, 1.0, 0.5 * e.gel)
		f.etat(t, 1.0 if e.fl > 0 else 0.0)
	for e in figs.keys():
		if figs[e].vu != inst:
			figs[e].queue_free()
			figs.erase(e)
	if not P.boss.is_empty():
		var q: Engin = P.boss.head
		for s: Engin in P.boss.segs:
			if not s.mort:
				_trait(Figurine.m3(q.p, 12), Figurine.m3(s.p, 12), 8, Color("2a1a13"))
				q = s


func _decor() -> void:
	var la := {}
	for o in P.objets(P.cam, P.vue_r + 160 * (P.hub.tmax if P.hub else 3.0 if P.aventure else 1.0)):
		if o.id == "" or o.p.distance_to(P.cam) > P.vue_r + 160 * maxf(1.0, o.t): continue
		la[o] = true
		var m: MeshInstance3D = decor.get(o)
		if m == null:
			m = MeshInstance3D.new()
			m.mesh = Figurine.modele(o.id)
			var h := P.terrain.marche(o.p)
			if o.r > 0:                # on pose au plus bas, pour que rien ne flotte
				for k in 4: h = minf(h, P.terrain.marche(o.p + Outil.cap(k * PI / 2.0) * o.r * 0.8))
			m.position = Vector3(o.p.x, h, o.p.y) * V
			m.rotation.y = -o.a - PI / 2.0 if o.a != 0.0 else 0.0
			m.scale = Vector3.ONE * o.t
			add_child(m)
			decor[o] = m
		if o.meche > 0.0:
			m.set_instance_shader_parameter("eclat", 1.0 if sin(P.rt * 60) > 0 else 0.0)
	for o in decor.keys():
		if not la.has(o):
			decor[o].queue_free()
			decor.erase(o)


func _wagon(s: Engin) -> Figurine:
	var f := _fig(s)
	var n := "" if s.special else Figurine.etage(s.lv)
	f.habille(s.id + n, s.id + n, ("t" + s.id + n) if not s.special and Reglages.REM[s.id].has("tour") else "", 4, 17, s.id == "sci")
	f.place(s.p, absf(sin(P.rt * 15.0 + s.em * 0.02 + s.d * 0.01)) * 0.6 if s.v > 5.0 else 0.0, s.a, s.ta)
	f.etat(Color(0.05, 0.04, 0.035, 0.6 if s.ko > 0 else 0.0), 1.0 if s.fl > 0 else 0.0, 0.0 if s.ko > 0 else 1.0)
	f.rougit(s.sang)
	return f


## Une personne debout : elle se tourne vers le camion, et saute sur place pour faire signe.
func _personne(cle: String, modele: String, p: Vector2, cap: float, signe: bool) -> void:
	var la := p.distance_to(P.cam) < P.vue_r + 120.0
	if la and not gens.has(cle):
		var m := MeshInstance3D.new()
		m.mesh = Figurine.modele(modele)
		add_child(m)
		gens[cle] = m
	elif not la and gens.has(cle):
		gens[cle].queue_free()
		gens.erase(cle)
	if not la: return
	var d := p.distance_to(P.cab.p)
	gens[cle].position = Figurine.m3(p, absf(sin(P.rt * 6.0)) * 7.0 if signe and d < 520.0 else 0.0)
	gens[cle].rotation.y = -((P.cab.p - p).angle() if d < 520.0 else cap) - PI / 2.0
	if signe: _rond(p, 34 + 3 * sin(P.rt * 4.0), Color(0.31, 0.88, 0.83, 0.8), 1, 0.14, 1.3)


## Le hub : ses habitants, les abeilles de la Ruche, et la porte de sortie.
func _hub() -> void:
	for id in P.hub.gens:
		var q: Dictionary = P.hub.gens[id]
		_personne(id, q.gens, q.p, q.a, P.proche == id or (not P.boost if id == Hub.MECANO else not P.acquis.has(id) and P.mission != id))
	for q in P.hub.objets:
		if q.id == "ruche": _abeilles(Vector2(q.x, q.y), q.get("t", 1.0))
		elif q.id == "moulin": _pales(q)
	_vie()
	if P.essaim: _essaim()
	if not P.film and P.hub.sortie != Vector2.INF and P.hub.sortie.distance_to(P.cam) < P.vue_r + 200.0:
		for i in 3: _rond(P.hub.sortie, Hub.RSORTIE * (0.4 + 0.6 * fposmod(P.rt * 0.5 + i / 3.0, 1.0)), Color(1.0, 0.72, 0.2, 0.85), 1, 0.06, 1.4)


## Les deux battants de la grande porte.
func _portail() -> void:
	var p: Vector2 = P.portail.p
	var t: float = P.portail.t
	var h := P.terrain.marche(p)
	for k in [-1.0, 1.0]: lots.battant.pose(Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * t), Vector3(p.x + k * (15.5 + 31.0 * P.ouvre) * t, h, p.y) * V))


## Les drones qui gardent la route de la Reine, et leurs rayons.
func _essaim() -> void:
	var E := P.essaim
	if E.c.distance_to(P.cam) > P.vue_r + 1700.0: return
	for q in E.drones: lots.drone.pose(Transform3D(Figurine.cap3(q.a) * Basis.from_scale(Vector3.ONE * 1.25), Figurine.m3(q.p, q.z)))
	for q in E.rayons: _trait(Figurine.m3(Vector2(q.a.x, q.a.y), q.a.z), Figurine.m3(Vector2(q.b.x, q.b.y), q.b.z), q.w, q.c, 2.2)
	if E.etat == Essaim.ALERTE: _rond(P.cab.p, 74 + 8 * sin(P.rt * 9.0), Color(1.0, 0.25, 0.12, 0.85), 1, 0.1, 1.8)
	elif E.etat == Essaim.ANALYSE: _rond(P.cab.p, 20 + 60 * fposmod(P.rt * 1.2, 1.0), Color(0.35, 0.94, 0.89, 0.8), 1, 0.1, 1.8)


## Les pales de l'éolienne tournent.
func _pales(q: Dictionary) -> void:
	var p := Vector2(q.x, q.y)
	var t: float = q.get("t", 1.0)
	if p.distance_to(P.cam) > P.vue_r + 160.0 * t: return
	var a := deg_to_rad(q.a)
	var b := Basis(Vector3.UP, -a - PI) * Basis(Vector3.BACK, P.rt * 1.7 + q.x)
	var o := Vector3(p.x, P.terrain.marche(p) + 93.0 * t, p.y) * V + Basis(Vector3.UP, -a - PI) * Vector3(0, 0, -0.85 * t)
	# le modèle est posé sur son bord : on le recentre sur le moyeu
	lots.pales.pose(Transform3D(b * Basis.from_scale(Vector3.ONE * t), o) * Transform3D(Basis(), Vector3(0, -3.15, 0)))


## Les passants et les bêtes.
func _vie() -> void:
	for e in P.hub.vie.etres:
		if e.p.distance_to(P.cam) > P.vue_r + 120.0: continue
		var b := Figurine.cap3(e.a) * Basis(Vector3.BACK, e.roulis)
		lots[e.id].pose(Transform3D(b * Basis.from_scale(Vector3.ONE * (1.0 if e.id == "motard" else e.t)), Figurine.m3(e.p, e.z)))
	for q in P.hub.vie.roules:
		var r: float = 11.5 * q.t
		lots.virevoltant.pose(Transform3D(Basis(Vector3.BACK, -q.rot) * Basis.from_scale(Vector3.ONE * q.t), Figurine.m3(q.p, q.z + r)) * Transform3D(Basis(), Vector3(0, -1.15, 0)))


func _abeilles(r: Vector2, t := 1.0) -> void:
	if r.distance_to(P.cam) > P.vue_r + 260.0 * t: return
	for i in 5:
		var a := P.rt * (0.7 + 0.12 * i) + i * 1.9
		var p := r + Vector2(cos(a) * (110 + 16 * i), sin(a) * (80 + 14 * i)) * t
		lots.drone.pose(Transform3D(Figurine.cap3(a + PI / 2.0), Figurine.m3(p, 78 * t + i * 9 + sin(P.rt * 3 + i) * 5)))


## Ce que demande la mission en cours, et ce qui bouge sur la grande carte.
func _missions() -> void:
	var M := P.missions
	for q in M.batis:
		if q.id == "moulin": _pales(q)
	for q in M.petites.liste:           # les petites choses à découvrir : un cercle, qui se remplit quand on est dedans
		if q.p.distance_to(P.cam) > P.vue_r + 200.0: continue
		if q.id in ["tresor", "cache"] and not q.fait: lots.caisse.pose(Transform3D(Figurine.cap3(0.5), Figurine.m3(q.p, -7.0 if q.id == "tresor" else 0.0)))
		if q.fait: continue
		var c := Color(1.0, 0.25, 0.15) if q.id == "autel" else Color(0.31, 0.88, 0.83)
		_rond(q.p, Trouvailles.RAYON + 3 * sin(P.rt * 4), Color(c, 0.85), 1, 0.05, 1.2)
		if q.t > 0.0: _rond(q.p, Trouvailles.RAYON * minf(1.0, q.t / Trouvailles.SORTES[q.id].temps), Color(c, 0.3), 0, 0, 0.6)
	var z := M.zone()
	if z.z > 0.0:
		var ok := M.en_zone()
		_rond(Vector2(z.x, z.y), z.z, Color(1.0, 0.85, 0.3, 0.9 if ok else 0.5), 1, 0.012, 0.25)
		if ok: _rond(Vector2(z.x, z.y), z.z, Color(1.0, 0.85, 0.3, 0.05), 0, 0, 0.3)
	var n := 0
	for q in M.points:
		if q.fait: continue
		n += 1
		if q.p.distance_to(P.cam) > P.vue_r + 200.0 and not q.get("e"): continue
		match q.k:
			"objet":
				var mod := "bonbonne" if M.active == "azo" else "helice"
				lots[mod].pose(Transform3D(Basis(Vector3.UP, P.rt * 1.6) * Basis.from_scale(Vector3.ONE * (1.5 if M.active == "azo" else 1.1)), Figurine.m3(q.p, 8 + sin(P.rt * 4) * 3)))
				_rond(q.p, 40 + 4 * sin(P.rt * 5), Color(1.0, 0.86, 0.45, 0.8), 1, 0.12, 1.6)
			"garde":
				if q.get("e") and M.active == "azo":       # le voleur porte la bonbonne sur son dos
					lots.bonbonne.pose(Transform3D(Figurine.cap3(q.e.a), Figurine.m3(q.e.p - q.e.dir() * 8.0, 20)))
			"porte":
				var c := Lieux.centre(Lieux.TOUS[M.active].ou)
				var t: Vector2 = (q.p - c).normalized() * 74.0
				for k in [-1.0, 1.0]: lots.fanion.pose(Transform3D(Basis(Vector3.UP, PI) * Basis.from_scale(Vector3.ONE * (2.3 if n == 1 else 1.5)), Figurine.m3(q.p + t * k)))
				if n == 1: _ligne(q.p - t, q.p + t, 22, Color(1.0, 0.85, 0.3, 0.55 + 0.25 * sin(P.rt * 8)), 1.4)


# ---------------- au sol ----------------
func _rond(p: Vector2, r: float, c: Color, forme := 0, regl := 0.0, lum := 0.0) -> void:
	marques.peint(_boite_ronde(p, r), c, Color(forme, regl, lum, 0))


## Boîte assez haute pour attraper le sol, même en pente.
func _boite_ronde(p: Vector2, r: float) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3(r * 2, 12 + r * 0.7, r * 2) * V), Figurine.m3(p))


func _bande(l: Lot, i: int, a: Vector2, b: Vector2, w: float, c: Color, lum := 0.0) -> void:
	var d := b - a
	if d.length_squared() < 0.01: return
	var n := Vector2(-d.y, d.x).normalized() * w
	var t := Transform3D(Basis(Vector3(d.x * V, 0, d.y * V), Vector3.UP * (12 + d.length() * 0.35) * V, Vector3(n.x * V, 0, n.y * V)), Figurine.m3((a + b) / 2.0))
	if i < 0:
		l.peint(t, c, Color(2, 0, lum, 0))
	else:
		l.multimesh.set_instance_transform(i, t)
		l.multimesh.set_instance_color(i, c)
		l.multimesh.set_instance_custom_data(i, Color(2, 0, lum, P.rt))


func _ligne(a: Vector2, b: Vector2, w: float, c: Color, lum := 0.0) -> void:
	_bande(marques, -1, a, b, w, c, lum)


func _au_sol() -> void:
	var c := P.cab
	var menu := P.mode == "menu"
	for q in P.trk:
		for k in [-1.0, 1.0]:
			_bande(traces, i_tr, q.a + q.na * k, q.b + q.nb * k, 5, Color(0.36, 0.17, 0.06, 0.42).lerp(Color(0.34, 0.015, 0.01, 0.85), q.s))
			i_tr = (i_tr + 1) % traces.cap
	P.trk.clear()
	for q in P.scor:
		brulures.multimesh.set_instance_transform(i_br, _boite_ronde(q.p, q.r * 1.1))
		brulures.multimesh.set_instance_color(i_br, Color(0.13, 0.07, 0.04, 0.62))
		brulures.multimesh.set_instance_custom_data(i_br, Color(3, q.a, 0, P.rt))
		i_br = (i_br + 1) % brulures.cap
	P.scor.clear()
	for q in P.taches:
		sang.multimesh.set_instance_transform(i_sa, _boite_ronde(q.p, q.r))
		sang.multimesh.set_instance_color(i_sa, Color(0.30, 0.012, 0.008, 0.88))
		sang.multimesh.set_instance_custom_data(i_sa, Color(3, fposmod(q.p.x, TAU), 0, P.rt) if q.r > 8.0 else Color(0, 0, 0, P.rt))
		i_sa = (i_sa + 1) % sang.cap
	P.taches.clear()
	# la trace qu'on peut encore boucler
	if not menu and not c.mort and P.bcd <= 0:
		var n := P.path.size()
		var a := int(P.longueur() / P.PAS)
		var m := P.portee()
		var k := a
		while k < m:
			_rond(P.path[n - 1 - k], 4.5, Color(1.0, 0.94, 0.80, 0.6 * (1.0 - (k - a) / (m - a + 1.0))), 0, 0, 0.4)
			k += 5
	for q in P.polys:
		var f: float = 1.0 - q.t / 0.7
		_surface(q.pts, Color(1.0, 0.70, 0.22, 0.5 * f))
		for i in range(1, q.pts.size()):
			_ligne(q.pts[i - 1], q.pts[i], 10 * f + 3, Color(1, 0.96, 0.84, f), 1.0)
	for f in P.filets:
		var w: float = 6.0 * f.k * minf(1.0, f.t * 0.5) + 1.5
		var u: Vector2 = Outil.cap(f.a0 + PI / 2) * f.e
		var v: Vector2 = Outil.cap(f.a + PI / 2) * f.e
		var br: bool = f.feu > 0
		for k in [-1.0, 1.0]:
			_ligne(f.q + u * k, f.p + v * k, w, Color(1, 0.55, 0.15) if br else Color(0.07, 0.05, 0.045, 0.92), 2.0 if br else 0.0)
	for n in P.nappes:
		var r: float = n.r * 1.18 * minf(1.0, n.t * 1.3)
		if n.gl > 0: _rond(n.p, r, Color(0.68, 0.92, 1.0, 0.9), 3, n.a, 0.25)
		elif n.k == "a": _rond(n.p, r, Color(0.44, 0.64, 0.10, 0.72), 3, n.a, 0.08)
		else: _rond(n.p, r, Color(0.055, 0.038, 0.035, 0.95), 3, n.a, 0)
		if n.el > 0:
			_rond(n.p, n.r * 0.95, Color(0.35, 0.9, 1.0, 0.2 + 0.1 * sin(P.rt * 40 + n.a)), 0, 0, 1.2)
			for i in 2:
				var x: Vector2 = n.p + Outil.cap(randf() * TAU) * n.r * randf_range(0.3, 0.9)
				for k in 3:
					var y: Vector2 = x.lerp(n.p + Outil.cap(randf() * TAU) * n.r * randf_range(0.2, 0.85), 0.55)
					_trait(Figurine.m3(x, 3), Figurine.m3(y, 3), 2.6, Color("e8fdff"), 3.0)
					x = y
	for q in P.pools:
		_rond(q.p, q.r * 1.15, Color(1.0, 0.42, 0.10, minf(1.0, q.t) * 0.5), 0, 0.8, 0.55)
	for q in P.tele:
		var rg := Color(0.90, 0.10, 0.04)
		_rond(q.p, q.r, Color(rg, 0.25), 0, 0, 0.5)
		_rond(q.p, q.r * q.t / q.m, Color(rg, 0.45), 0, 0, 0.6)
		_rond(q.p, q.r, Color(rg, 0.95), 1, 0.09, 1.2)
		if q.get("de", Vector2.INF) != Vector2.INF:      # l'obus vole en cloche
			var f: float = q.t / q.m
			var la: Vector2 = q.de.lerp(q.p, f)
			var vz := 1000.0 * (1.0 - 2.0 * f) - 40.0
			lots.obus.pose(Transform3D(Figurine.cap3((q.p - q.de).angle()) * Basis(Vector3.RIGHT, atan2(vz, q.de.distance_to(q.p))) * Basis.from_scale(Vector3.ONE * 1.7), Figurine.m3(la, 40.0 * (1.0 - f) + 1000.0 * f * (1.0 - f))))
	for e in P.ens:
		if e.pre > 0:
			var d := (c.p - e.p).normalized()
			_ligne(e.p, e.p + d * 420.0, e.r * 2, Color(0.9, 0.12, 0.05, 0.2 + 0.24 * (sin(P.rt * 30) * 0.5 + 0.5)), 0.4)
	if not P.boss.is_empty() and P.boss.et == "vise":
		var h: Engin = P.boss.head
		_ligne(h.p + h.dir() * 40.0, h.p + h.dir() * 800.0, 100, Color(0.9, 0.12, 0.05, 0.22 + 0.26 * (sin(P.rt * 34) * 0.5 + 0.5)), 0.4)
	for q in P.ring:
		var f: float = q.t / q.m
		_rond(q.p, maxf(1.0, lerpf(q.r, q.R, sqrt(f))), Color(q.c, 1.0 - f), 1, 0.10, 1.4)
	if P.sh > 0 and not c.mort and not menu:
		var al := P.sh / P.sh_max
		for s in P.segments():
			if s.ko <= 0:
				var r := 46.0 if s.cab else 38.0
				_rond(s.p, r, Color(0.45, 0.95, 0.90, 0.10 + 0.10 * al), 0, 0, 0.5)
				_rond(s.p, r, Color(0.50, 0.98, 0.93, 0.35 + 0.5 * al), 1, 0.08, 1.2)
	for q in P.gems:
		if q.k != "xp":
			_rond(q.p, 30 + 4 * sin(P.rt * 5), Color(1.0, 0.86, 0.45, 0.8), 1, 0.12, 1.6)


## Remplit un contour par bandes, comme des rangées de blocs.
func _surface(pts: PackedVector2Array, c: Color) -> void:
	var b0 := INF
	var b1 := -INF
	for q in pts:
		b0 = minf(b0, q.y)
		b1 = maxf(b1, q.y)
	var y := snappedf(b0, 10.0) + 5.0
	while y < b1:
		var xs := []
		var j := pts.size() - 1
		for i in pts.size():
			if (pts[i].y > y) != (pts[j].y > y):
				xs.append(pts[i].x + (y - pts[i].y) / (pts[j].y - pts[i].y) * (pts[j].x - pts[i].x))
			j = i
		xs.sort()
		for i in range(0, xs.size() - 1, 2):
			_ligne(Vector2(xs[i], y), Vector2(xs[i + 1], y), 10, c, 0.8)
		y += 10.0


# ---------------- projectiles et butin ----------------
func _tirs() -> void:
	for b in P.bal:
		var a := b.v.angle()
		match b.k:
			"b": lots.balle.pose(Transform3D(Figurine.cap3(a) * Basis.from_scale(Vector3(1.7, 1.7, 1.9)), Figurine.m3(b.p, 19)))
			"obus": lots.obus.pose(Transform3D(Figurine.cap3(a), Figurine.m3(b.p, 16)))
			"roq": lots.roquette.pose(Transform3D(Figurine.cap3(a), Figurine.m3(b.p, 16)))
			"glacon": lots.glacon.pose(Transform3D(Figurine.cap3(a), Figurine.m3(b.p, 10)))
			"lame": lots.lame.pose(Transform3D(Basis(Vector3.UP, P.rt * 25), Figurine.m3(b.p, 9)))
			_:
				var f := 1.0 - b.vie / b.maxi
				var g := b.k == "azo"
				var pal := c_givre if g else c_feu
				var c := pal[mini(pal.size() - 1, int(f * pal.size()))]
				var t := (4.0 + 15.0 * f) * (1.0 if f < 0.75 else (1.0 - f) * 4.0)
				_cube(b.p, 15 + 7 * f, t, c, 0.35 if g else 1.1 * (1.0 - f * 0.6), b.v.x * 0.1 + f * 3.0)
	for b in P.eb:
		if b.feu:
			var f: float = 1.0 - b.vie / 0.8
			_cube(b.p, 14, (7.0 + 14.0 * f) * minf(1.0, b.vie * 4.0), c_feu[clampi(int(f * 5), 0, 4)], 1.0, b.p.x)
			continue
		var s: float = (b.r + 2.0) / 5.5
		lots.balle_e.pose(Transform3D(Basis(Vector3.UP, P.rt * 6).scaled(Vector3.ONE * s), Figurine.m3(b.p, 9)))
		_rond(b.p, b.r + 1.5, Color(0.2, 0.05, 0.02, 0.45))
	for q in P.mines:
		lots.mine.pose(Transform3D(Basis.IDENTITY, Figurine.m3(q.p)))
	for q in P.gems:
		if q.k == "xp":
			if q.t > 63 and sin(q.t * 20) > 0: continue
			lots["xp5" if q.val >= 5 else "xp1"].pose(Transform3D(Basis(Vector3.UP, q.t) * Basis(Vector3.RIGHT, 0.45) * Basis.from_scale(Vector3.ONE * 1.15), Figurine.m3(q.p, 6 + sin(q.t * 5) * 1.5)))
		else:
			lots[q.k].pose(Transform3D(Basis(Vector3.UP, q.t * 1.6) * Basis.from_scale(Vector3.ONE * 1.3), Figurine.m3(q.p, 7 + sin(q.t * 4) * 3)))
	for b in P.lobs:
		match b.k:
			"bar", "gaz": lots.fut.pose(Transform3D(Basis(Vector3.UP, b.rot) * Basis(Vector3.RIGHT, b.t * 9), Figurine.m3(b.p, b.z + 6)))
			_:
				_cube(b.p, b.z + 5, 12, c_acide[0], 1.0, b.t * 8)
				_cube(b.p + Vector2(4, 3), b.z + 9, 7, c_acide[1], 1.0, b.t * 5)
		_rond(b.p, 8, Color(0.2, 0.08, 0.03, 0.35))


func _cube(p: Vector2, z: float, t: float, c: Color, lum: float, rot: float) -> void:
	if t > 0.3:
		cubes.peint(Transform3D(Basis(Vector3.UP, rot).scaled(Vector3.ONE * t * V), Figurine.m3(p, maxf(z, t * 0.5))), c, Color(lum, 0, 0, 0))


const SORTE := {"sab": 0.0, "feu": 1.0, "fum": 2.0, "eti": 3.0, "givre": 4.0, "acide": 5.0, "vio": 6.0, "gaz": 7.0, "tox": 7.0}


## Une bouffée naît : on l'écrit une fois, la carte graphique s'occupe du reste (voir bouffees.gdshader).
func _bouffee(q: Dictionary) -> void:
	var o := Vector3(q.p.x, Figurine.sol(q.p), q.p.y) * V
	var b := Basis(Vector3(q.v.x, q.v.y, q.vz), Vector3(q.r, q.gr, q.vie), Vector3(q.rot, q.ne, SORTE.get(q.s, 8.0)))
	var gros: bool = q.s != "sab" and q.r + q.gr * q.vie >= 15.0
	for i in (3 if gros else 1):
		bouffees.multimesh.set_instance_transform(i_bo, Transform3D(b, o))
		bouffees.multimesh.set_instance_custom_data(i_bo, Color(i if gros else -1, q.a, q.z, 0))
		i_bo = (i_bo + 1) % bouffees.cap


func _particules() -> void:
	for q in P.part: _bouffee(q)
	P.part.clear()
	bouffees.material_override.set_shader_parameter("temps", P.tp)
	for d in P.deb:
		cubes.peint(Transform3D(Basis(Vector3(0.4, 0.8, 0.45).normalized(), d.a) * Basis.from_scale(Vector3(d.get("long", 1.0), 1.0 if not d.has("long") else 0.45, 1.0) * d.w * minf(1.0, d.vie * 2.5) * V), Figurine.m3(d.p, d.z + d.w * 0.5)), d.c, Color(0, 0, 0, 0))
	for n in P.nuages:
		var o: bool = n.orage > 0
		var ec: bool = o and n.ec < 0.06
		var c := Color("4a5f66") if o else Color("a9c83c")
		for i in 14:
			var a: float = n.a * (1.0 if i % 2 else -0.8) + i * 2.4
			var q: float = n.r * 0.82 * sqrt(i / 14.0)
			var t: float = n.r * (0.46 + 0.05 * sin(P.rt * 1.7 + i))
			voiles.peint(Transform3D(Basis(Vector3.UP, i * 0.7).scaled(Vector3(t, t * 0.6, t) * V), Figurine.m3(n.p + Outil.cap(a) * q, (34 if o else 16) + (i * 7) % 17)), Color(c.lightened(0.1 * (i % 3)), minf(1.0, n.t) * (0.42 if o else 0.30)), Color(1.6 if ec else 0.15, 0, 0, 0))


# ---------------- éclairs ----------------
func _trait(a: Vector3, b: Vector3, w: float, c: Color, lum := 0.0) -> void:
	var d := b - a
	var l := d.length()
	if l < 0.01: return
	var z := d / l
	var x := (Vector3.UP.cross(z) if absf(z.y) < 0.98 else Vector3.RIGHT).normalized()
	traits.peint(Transform3D(Basis(x * w * V, z.cross(x) * w * V, d), (a + b) * 0.5), c, Color(lum, 0, 0, 0))


func _zigzag(a: Vector3, b: Vector3, n := 5, w := 4.5) -> void:
	var p := a
	for k in range(1, n + 1):
		var q := a.lerp(b, k / float(n))
		if k < n:
			q += Vector3(randf_range(-1, 1), randf_range(-0.6, 0.6), randf_range(-1, 1)) * 1.1
		_trait(p, q, w, Color("c9fbff"), 3.4)
		p = q


func _eclairs() -> void:
	for a in P.arcs:
		for i in range(1, a.pts.size()):
			var u: Vector3 = a.pts[i - 1]
			var v: Vector3 = a.pts[i]
			if a.has("rouge"): _trait(Figurine.m3(Vector2(u.x, u.y), u.z), Figurine.m3(Vector2(v.x, v.y), v.z), 3.0, Color(1.0, 0.22, 0.1), 3.6)
			else: _zigzag(Figurine.m3(Vector2(u.x, u.y), u.z), Figurine.m3(Vector2(v.x, v.y), v.z))
	for s in P.rem:
		if s.id == "dro":
			for f in P.elem.filets_drones(s):
				_zigzag(Figurine.m3(f[0], 34), Figurine.m3(f[1], 34), 6, 3.5)
	if P.eff.volt > 0:
		for n in P.mines:
			var a := randf() * TAU
			_trait(Figurine.m3(n.p + Outil.cap(a) * 13.0, 7), Figurine.m3(n.p + Outil.cap(a + 1.6) * 13.0, 7), 2.4, Color("c9fbff"), 3.0)
