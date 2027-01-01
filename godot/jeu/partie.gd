class_name Partie
extends RefCounted
## Une partie : état, convoi, monde, dégâts et pas de simulation. Rien n'est affiché ici.
## Même unités et mêmes réglages que la version web : 1 unité = 1 voxel, y vers le bas de l'écran.

signal son(nom: String, volume: float)
signal banniere(titre: String, sous: String)
signal choix_a_faire
signal finie
signal combo_trouve(nom: String)
signal sort_du_hub
signal barre_cassee(cle: String)
signal boss_abattu                     # aventure : le Léviathan est détruit, le voyage continue

const PAS := 5.0
const ECART := 60.0
const VENT := Vector2(34, -8)
const TUILE := 540.0
const CARRE := 120.0           # les obstacles et les ennemis sont rangés par carrés, pour ne regarder que les voisins

var mode := "menu"             # menu, jeu, choix, pause, fin
var physique := false
var aventure := false          # la grande carte : le Léviathan y revient, toujours plus fort
var terrain: Terrain
var ici := Vector2i(-1, -1)    # case de la carte (aventure)
var vues := {}                 # cases déjà visitées
var brume := {}                # petits carrés de la carte déjà découverts
var brume_t := 0.0
var argent := 0.0              # gagné pendant cette partie
var paye := true
var mur_t := 0.0
var armes: Armes
var elem: Elements
var hostiles: Ennemis
var missions: Missions         # aventure seulement
var hub: Hub                   # le petit désert où habitent les gens : pas d'ennemis
var proche := ""               # hub : la personne à qui on peut parler
var boost := true              # le camion a-t-il son boost ? (au début du hub : non)
var regard := 0.0              # hub : 1 quand on est près de quelqu'un, la caméra montre alors son bâtiment
var gronde := 0.0
var dehors := false            # hub : on est devant la porte de sortie ; aventure : la porte du hub s'est fermée derrière nous
var brume_rt := 0.0
var acquis := {}               # wagons gagnés auprès des gens de l'aventure
var mission := ""              # hub : la mission en cours
var gares: Array[Engin] = []   # hub : les wagons garés près de la grande porte
var essaim: Essaim             # hub : les drones qui gardent la route de la Reine
var film := false              # le camion roule tout seul : l'arrivée dans la tempête, le passage de la grande porte
var fantome := false           # pendant le passage de la porte : rien ne l'arrête et rien ne l'attaque
var portail := {}              # la grande porte : {p, t : taille}
var ouvre := 0.0               # 0 : fermée, 1 : ouverte
var ouvre_but := 0.0
var decouvertes := {}               # tout ce qu'on a découvert un jour (partagé avec le garage)
var pacte := 0.0               # les autels des os rendent les ennemis plus durs

var t := 0.0
var rt := 0.0
var cycle := 0                 # combien de Léviathans on a abattus
var cyc0 := 0.0
var lent := 1.0                # ralenti
var fin := false
var fin_t := 0.0
var gagne := false
var vue_r := 800.0             # rayon visible, donné par la caméra
var cam := Vector2.ZERO

var cab := Engin.new()
var rem: Array[Engin] = []
var ens: Array[Engin] = []
var path := PackedVector2Array()
var bal: Array[Balle] = []
var eb: Array[Dictionary] = []          # tirs ennemis
var gems: Array[Dictionary] = []
var part: Array[Dictionary] = []      # les bouffées qui viennent de naître : le rendu les prend à chaque image
var tp := 0.0                  # leur horloge
var deb: Array[Dictionary] = []
var txt: Array[Dictionary] = []
var trk: Array[Dictionary] = []
var scor: Array[Dictionary] = []
var taches: Array[Dictionary] = []      # taches de sang à peindre
var flaques: Array[Dictionary] = []     # les plus fraîches : elles salissent les roues
var ring: Array[Dictionary] = []
var arcs: Array[Dictionary] = []
var pools: Array[Dictionary] = []
var mines: Array[Dictionary] = []
var tele: Array[Dictionary] = []
var polys: Array[Dictionary] = []
var meches: Array[Objet] = []
var nappes: Array[Dictionary] = []
var filets: Array[Dictionary] = []
var nuages: Array[Dictionary] = []
var lobs: Array[Dictionary] = []
var retards: Array[Dictionary] = []
var connus := {}
var monde := {}
var durs := {}                 # carré -> obstacles qui le touchent
var foule_ici := {}            # carré -> ennemis qui le touchent, refait à chaque pas
var autour_t := 0.0
var _segs: Array[Engin] = []

var lvl := 1
var xp := 0.0
var attente := 0               # choix de niveau en attente
var coffre := 0                # caisses à ouvrir
var relances := 3
var depart := false
var direct := false
var kills := 0
var nitro := 1.0
var sur_nitro := false
var bcd := 0.0
var combo := 0
var combo_t := 0.0
var degats_par := {}
var boss := {}
var tempete := 0.0
var temp_v := 0.0
var sauve := 0
var shake := 0.0
var sh := 0.0
var sh_max := 0.0
var sh_t := 0.0
var onde := false
var pul := 15.0
var pous_t := 0.0
var rouge := 0.0
var choc := 0.0                # dégâts reçus à l'instant par la cabine : jamais plus de 40 % de sa vie d'un seul coup
var chaine := 0.0
var bot := false
var m := {"spd": 1.0, "turn": 1.0, "rate": 1.0, "dmg": 1.0, "range": 1.0, "ram": 1.0, "ramRes": 0.0, "nitro": 1.0, "crit": 0.05, "loop": 1.0, "loopL": 1.0, "dust": 0.0, "gun": 1.0, "hpr": 1.0, "soin": 0.0, "mag": 0.0, "gain": 1.0, "lv": 1}
var eff := {"mag": 0.0, "xp": 1.0, "heal": 0.0, "fix": 1.0, "vit": 1.0, "lent": false, "pul": false, "cage": false, "volt": 0}

var neuf := {}                 # les valeurs de m avant les améliorations du garage
var base := {}                 # les valeurs de m en sortant du garage
var base_maxi := 120.0

# commandes, remplies par l'écran principal
var cmd_tourne := 0.0          # -1 gauche, 1 droite
var cmd_vise := Vector2.INF    # point du sol visé à la souris
var cmd_nitro := false
var cmd_frein := false
var sortie := 0.0              # cap pour se dégager quand le camion est coincé dans un creux
var sortie_t := 0.0
var serre := 0.0               # depuis combien de temps il frotte contre des murs sans aller nulle part
var serre_la := Vector2.ZERO   # où il était quand ça a commencé
var bute := Vector2.ZERO       # la direction des murs contre lesquels il pousse sans avancer


func _init(nouveau_mode := "menu", avec_physique := false, en_aventure := false, au_hub := false, graine := -1, carte_hub := Hub.FICHIER) -> void:
	mode = nouveau_mode
	aventure = en_aventure
	var g := 7 if mode == "menu" else graine if graine >= 0 else randi() % 100000
	if au_hub: hub = Hub.new(carte_hub)
	terrain = hub if hub else Carte.new(g) if aventure else Terrain.new(g)
	physique = avec_physique and mode != "menu"
	bot = mode == "menu"
	armes = Armes.new(self)
	elem = Elements.new(self)
	hostiles = Ennemis.new(self)
	if aventure: missions = Missions.new(self)
	cab.cab = true
	cab.id = "cab"
	cab.a = -0.35
	cab.ta = cab.a
	cab.v = 170.0
	cab.r = 21.0
	cab.hp = 120.0
	cab.maxi = 120.0
	cab.p = Vector2(0, Terrain.route_y(0))
	if aventure:
		var k: Carte = terrain
		cab.p = k.pose
		cab.a = k.cap_depart
		cab.ta = cab.a
		ici = Carte.DEPART
		vues[ici] = true
	if hub:
		cab.p = Vector2(hub.depart.x, hub.depart.y)
		cab.a = hub.depart.z
		cab.ta = cab.a
		cab.v = 0.0
		if hub.porte.z > 0.0: portail = {"p": Vector2(hub.porte.x, hub.porte.y), "t": hub.porte.z}
		if hub.controle != Vector2.INF: essaim = Essaim.new(self, hub.controle)
	cam = cab.p
	for i in range(420, 0, -1):
		path.append(cab.p - cab.dir() * i * PAS)
	if mode == "menu":
		var l := ["gat", "fla", "can", "tes", "roq", "bou"]
		for i in l.size():
			ajoute(l[i], [3, 5, 3, 4, 1, 3][i], true)


## Pose le camion ailleurs, à l'arrêt, avec une trace toute neuve derrière lui.
func pose_camion(q: Vector3) -> void:
	cab.p = Vector2(q.x, q.y)
	cab.a = q.z
	cab.ta = cab.a
	cab.v = 0.0
	cam = cab.p + cab.dir() * 95.0
	path.clear()
	for i in range(420, 0, -1): path.append(cab.p - cab.dir() * i * PAS)


## À appeler quand on abandonne la partie : coupe les références croisées.
func libere() -> void:
	if hostiles.chemin:
		hostiles.chemin.attend()
		hostiles.chemin.P = null
	armes.P = null
	elem.P = null
	hostiles.P = null
	if missions:
		missions.P = null
		missions.points.clear()
	if essaim: essaim.P = null
	for e in ens:
		e.cible = null
		e.proie = null
	for b in bal:
		b.vus.clear()
		b.c = null
	retards.clear()
	boss.clear()


# ---------------- monde infini, par tuiles ----------------
func tuile(c: Vector2i) -> Array:
	if monde.has(c):
		return monde[c]
	var t := _fait_tuile(c)
	for o: Objet in t: range_dur(o)
	return t


## Note dans quels carrés se trouve cet obstacle.
func range_dur(o: Objet) -> void:
	if o.r <= 0.0: return
	var R := o.r + 24.0
	for x in range(floori((o.p.x - R) / CARRE), floori((o.p.x + R) / CARRE) + 1):
		for y in range(floori((o.p.y - R) / CARRE), floori((o.p.y + R) / CARRE) + 1):
			var c := Vector2i(x, y)
			if durs.has(c): durs[c].append(o)
			else: durs[c] = [o]


## Les obstacles qu'on peut toucher à cet endroit (rayon 24 au plus).
func durs_ici(p: Vector2) -> Array:
	return durs.get(Vector2i(floori(p.x / CARRE), floori(p.y / CARRE)), RIEN)


const RIEN := []


## Les ennemis qu'un projectile peut toucher à cet endroit (rayon 24 au plus).
func ennemis_ici(p: Vector2) -> Array:
	return foule_ici.get(Vector2i(floori(p.x / CARRE), floori(p.y / CARRE)), RIEN)


func _range_foule() -> void:
	foule_ici.clear()
	for e in ens:
		if e.mort: continue
		var R := e.r + 30.0
		for x in range(floori((e.p.x - R) / CARRE), floori((e.p.x + R) / CARRE) + 1):
			for y in range(floori((e.p.y - R) / CARRE), floori((e.p.y + R) / CARRE) + 1):
				var c := Vector2i(x, y)
				if foule_ici.has(c): foule_ici[c].append(e)
				else: foule_ici[c] = [e]


func _fait_tuile(c: Vector2i) -> Array:
	var l: Array[Objet] = []
	monde[c] = l
	if hub:
		l.assign(hub.tuiles.get(c, []))
		return l
	var al := RandomNumberGenerator.new()
	al.seed = hash(c) + 11 + terrain.graine
	if aventure: return _seme(c, l, al)
	for q in int(al.randf() * 3.4) + 1:
		var p := (Vector2(c) + Vector2(al.randf(), al.randf())) * TUILE
		var u := al.randf()
		var a := al.randf() * TAU
		if p.distance_to(Vector2(0, Terrain.route_y(0))) < 330.0:
			continue
		if terrain.ecart_route(p) < 95.0:
			if u < 0.3:
				_pose(l, "epave", Vector2(p.x, Terrain.route_y(p.x) + (-60.0 if al.randf() < 0.5 else 60.0)), a, 22, 1)
			elif u < 0.36:
				_pose(l, "panneau", Vector2(p.x, Terrain.route_y(p.x) + 88.0), 0.0, 0, 0)
			continue
		if u < 0.34:
			var k := al.randi() % 9
			_pose(l, "roc%d" % k, p, 0.0, [22, 35, 55][k % 3], 2)
		elif u < 0.5:
			for b in 2 + al.randi() % 3:
				_pose(l, "baril", p + Vector2(al.randf(), al.randf()) * 44.0, a, 11, 0).bar = true
		elif u < 0.6:
			_pose(l, "arbre", p, a, 0, 0)
		elif u < 0.7:
			for b in 1 + al.randi() % 3:
				_pose(l, "cactus", p + Vector2(al.randf(), al.randf()) * 90.0, al.randf() * TAU, 0, 0)
		elif u < 0.8:
			_pose(l, "os", p, a, 0, 0)
		elif u < 0.91:
			_pose(l, "epave", p, a, 22, 1)
		elif u < 0.95:
			_pose(l, "derrick", p, 0.0, 30, 2)
	return l


## Le décor de la grande carte : clairsemé, jamais sur une piste ni dans une falaise.
func _seme(c: Vector2i, l: Array[Objet], al: RandomNumberGenerator) -> Array:
	for o: Objet in missions.decor.get(c, []): l.append(o)
	for q in int(al.randf() * 2.6):
		var p := (Vector2(c) + Vector2(al.randf(), al.randf())) * TUILE
		var u := al.randf()
		var a := al.randf() * TAU
		if terrain.ecart_route(p) < 130.0 or p.distance_to((terrain as Carte).pose) < 260.0 or (terrain as Carte).ecart_lieu(p) < 860.0 or missions.petites.ecart(p) < 330.0: continue
		if u < 0.40:
			var k := al.randi() % 9
			_pose(l, "roc%d" % k, p, 0.0, [22, 35, 55][k % 3], 2)
		elif u < 0.56: _pose(l, "arbre", p, a, 0, 0)
		elif u < 0.74:
			for b in 1 + al.randi() % 3:
				_pose(l, "cactus", p + Vector2(al.randf(), al.randf()) * 90.0, al.randf() * TAU, 0, 0)
		elif u < 0.86: _pose(l, "os", p, a, 0, 0)
		elif u < 0.95: _pose(l, "epave", p, a, 22, 1)
		else:
			for b in 2: _pose(l, "baril", p + Vector2(al.randf(), al.randf()) * 44.0, a, 11, 0).bar = true
	return l


func _pose(l: Array[Objet], id: String, p: Vector2, a: float, r: float, dur: int) -> Objet:
	var o := Objet.new()
	o.id = id
	o.p = p
	o.a = a
	o.r = r
	o.dur = dur
	l.append(o)
	return o


func objets(p: Vector2, r: float) -> Array[Objet]:
	var l: Array[Objet] = []
	for i in range(floori((p.x - r) / TUILE), floori((p.x + r) / TUILE) + 1):
		for j in range(floori((p.y - r) / TUILE), floori((p.y + r) / TUILE) + 1):
			for o: Objet in tuile(Vector2i(i, j)):
				if not o.mort:
					l.append(o)
	return l


# ---------------- convoi ----------------
func longueur() -> float:
	return (rem.size() + 1) * ECART


func portee() -> float:
	return minf(path.size() - 2, (560.0 * m.loopL + longueur()) / PAS)


func pos(d: float) -> Vector2:
	var n := path.size()
	var l := path[n - 1]
	var off := cab.p.distance_to(l)
	if d <= off:
		return cab.p.lerp(l, d / off if off > 0.0 else 0.0)
	var k := clampf(n - 1 - (d - off) / PAS, 0.0, n - 1.001)
	var i := int(k)
	return path[i].lerp(path[i + 1], k - i)


func ajoute(id: String, lv := 1, vite := false) -> void:
	var s := Engin.new()
	s.id = id
	s.lv = lv
	s.maxi = 60.0 * m.hpr
	s.hp = s.maxi
	s.ta = cab.a
	s.cd = randf() * 0.5
	s.em = randf() * 20.0
	s.d = (rem.size() + 1) * ECART + (4.0 if vite else 320.0)
	s.p = pos(s.d)
	s.a = cab.a
	rem.append(s)
	bilan()


## Accroche un wagon de mission : des passagers, une batterie.
func ajoute_special(id: String) -> void:
	ajoute(id, 1, true)
	rem[-1].special = true
	rem[-1].maxi = 90.0 * m.hpr
	rem[-1].hp = rem[-1].maxi
	bilan()


## Décroche les wagons de mission.
func detache() -> void:
	rem = rem.filter(func(s: Engin): return not s.special)
	bilan()


func bilan() -> void:
	eff = {"mag": 0.0, "xp": 1.0, "heal": 0.0, "fix": 1.0, "vit": 1.0, "lent": false, "pul": false, "cage": false, "volt": 0}
	var bouclier := 0.0
	onde = false
	for r in rem:
		r.st = {}
		if not Reglages.REM.has(r.id): continue
		for i in r.lv:
			r.st.merge(Reglages.REM[r.id].niv[i], true)
		if r.ko > 0.0:
			continue
		match r.id:
			"aim":
				eff.mag += r.st.m
				eff.xp += r.st.x
				eff.lent = eff.lent or r.st.has("lent")
				eff.pul = eff.pul or r.st.has("pul")
			"rep":
				eff.heal += r.st.h
				if r.st.has("fix"):
					eff.fix = 2.0
				if r.st.has("sauve") and sauve == 0:
					sauve = 1
			"tes":
				eff.cage = true
				eff.volt = maxi(eff.volt, r.lv)
			"bou":
				bouclier += r.st.s
				if r.st.has("vit"):
					eff.vit = 2.0
				if r.st.has("onde"):
					onde = true
	if bouclier > sh_max:
		sh += bouclier - sh_max
	sh_max = bouclier
	sh = minf(sh, bouclier)


func segments() -> Array[Engin]:
	if _segs.size() != rem.size() + 1 or _segs[-1] != (cab if rem.is_empty() else rem[-1]):
		_segs = [cab]
		_segs.append_array(rem)
	return _segs


# ---------------- effets ----------------
func puff(s: String, p: Vector2, r: float, vie: float, o := {}) -> void:
	if part.size() > (160 if s == "sab" else 300):
		return
	part.append({"s": s, "p": p, "z": o.get("z", 2.0), "v": o.get("v", Vector2.ZERO), "vz": o.get("vz", 0.0), "r": r, "gr": o.get("gr", 0.0), "vie": vie, "a": o.get("a", 0.5), "rot": randf() * TAU, "ne": tp})


func poussiere(p: Vector2, a: float, f := 1.0) -> void:
	var d := Outil.cap(a) * 26.0
	puff("sab", p + Outil.hasard(4), randf_range(8, 14) * (0.7 + f * 0.4), randf_range(1.0, 2.0) * (0.7 + f * 0.4), {"gr": randf_range(10, 20) * f, "v": Vector2(VENT.x * randf_range(0.5, 1.2) - d.x, VENT.y - d.y + randf_range(-10, 10)), "vz": randf_range(5, 14), "a": minf(0.8, 0.5 + 0.14 * f)})


func _trace(o: Engin, large := false) -> void:
	var w := o.cote_droit() * (12.0 if large else o.r * 0.55)
	if o.trace != Vector2.INF and o.p.distance_to(o.trace) < 60.0:
		for q in flaques:
			if q.p.distance_squared_to(o.p) < (q.r + 12.0) * (q.r + 12.0):
				o.rougi = 1.0
				break
		trk.append({"a": o.trace, "b": o.p, "na": o.trace_n, "nb": w, "t": t, "s": o.rougi})
		o.rougi = maxf(0.0, o.rougi - 0.07)
	if o.pet > 0.0 and o.huile != Vector2.INF and o.p.distance_to(o.huile) < 60.0:
		elem.filet(o)
	o.huile = o.p
	o.huile_a = o.a
	o.trace = o.p
	o.trace_n = w
	if trk.size() > 900:
		trk = trk.slice(150)


func boum(p: Vector2, r: float) -> void:
	var n := int(minf(16, 5 + r / 9.0))
	ring.append({"p": p, "r": r * 0.3, "R": r * 1.15, "t": 0.0, "m": 0.32, "c": Color("fff0c8"), "lum": true})
	for i in n:
		puff("feu", p + Outil.cap(randf() * TAU) * r * 0.2, randf_range(0.2, 0.4) * r, randf_range(0.25, 0.55), {"v": Outil.cap(randf() * TAU) * randf() * r * 1.6, "vz": randf_range(20, 90), "gr": r * 0.4, "z": 8.0, "a": 1.0})
	for i in int(n * 0.7):
		puff("fum", p, randf_range(0.2, 0.36) * r, randf_range(0.8, 1.9), {"v": Outil.cap(randf() * TAU) * randf() * r * 0.8 + Vector2(VENT.x, 0), "vz": randf_range(25, 60), "gr": r * 0.22, "z": 10.0, "a": 0.55})
	for i in int(n * 0.6):
		puff("sab", p, randf_range(0.2, 0.3) * r, randf_range(0.6, 1.2), {"v": Outil.cap(randf() * TAU) * randf_range(r * 1.8, r * 2.6), "gr": r * 0.3, "a": 0.5})
	scor.append({"p": p, "r": r * 0.7, "t": t, "a": randf() * TAU})
	if scor.size() > 60:
		scor.pop_front()
	var d := p.distance_to(cam)
	secoue(clampf(r / 11.0, 2, 16) * clampf(1.3 - d / 900.0, 0, 1))
	son.emit("boum", clampf(r / 80.0, 0.35, 1.2) * clampf(1.2 - d / 1100.0, 0.15, 1))


func debris(p: Vector2, n: int, cols: Array, f := 1.0) -> void:
	for i in n:
		if deb.size() > 220:
			return
		deb.append({"p": p, "z": 8.0, "v": Outil.cap(randf() * TAU) * randf_range(60, 230) * f, "vz": randf_range(80, 230), "w": randf_range(3, 7), "a": randf() * TAU, "va": randf_range(-12, 12), "c": Color(cols.pick_random()), "vie": randf_range(1.2, 2.6)})


# ---------------- le sang ----------------
## Les projections partent dans la direction `vers`, tachent le sable et salissent le convoi tout près.
func saigne(p: Vector2, vers: Vector2, f := 1.0) -> void:
	var d := vers.normalized()
	_tache(p + d * 8.0 * f, randf_range(22, 30) * f)
	for i in int(5 * f):
		var l := randf_range(24, 95) * f
		_tache(p + d.rotated(randf_range(-0.75, 0.75)) * l, randf_range(5, 12) * (1.25 - l / (140.0 * f)))
	for i in int(13 * f):
		if deb.size() > 260: break
		deb.append({"p": p, "z": randf_range(8, 20), "v": d.rotated(randf_range(-1.1, 1.1)) * randf_range(50, 290) + Outil.hasard(40), "vz": randf_range(70, 250), "w": randf_range(3, 6.5), "a": randf() * TAU, "va": randf_range(-9, 9), "c": [Color("a3100c"), Color("7d0a08"), Color("c41a12")].pick_random(), "vie": randf_range(0.8, 1.5), "sang": true})
	eclabousse(p, 130.0, 0.5 * f)


func _tache(p: Vector2, r: float) -> void:
	if r < 3.0: return
	taches.append({"p": p, "r": r})
	if r > 14.0:
		flaques.append({"p": p, "r": r * 0.8})
		if flaques.size() > 16: flaques.pop_front()


## Salit la tôle du convoi, du côté d'où ça vient.
func eclabousse(p: Vector2, R: float, f: float) -> void:
	for s in segments():
		var d := (p - s.p).rotated(-s.a)
		var q := f * (1.0 - d.length() / R)
		if q <= 0.0: continue
		d = d.normalized()
		s.sang = (s.sang + Vector4(maxf(0.0, d.x), maxf(0.0, -d.x), maxf(0.0, -d.y), maxf(0.0, d.y)) * q).clamp(Vector4.ZERO, Vector4.ONE)


func etincelles(p: Vector2, n := 4) -> void:
	for i in n:
		puff("eti", p, randf_range(1.5, 3), randf_range(0.1, 0.28), {"v": Outil.cap(randf() * TAU) * randf_range(60, 220), "vz": randf_range(0, 90), "z": 12.0, "a": 1.0})


func texte(p: Vector2, s: String, c := "fff3da", taille := 15.0, vie := 0.7) -> void:
	if txt.size() < 45:
		txt.append({"p": p, "s": s, "c": Color(c), "t": taille, "vie": vie, "max": vie, "z": 0.0})


func anneau(p: Vector2, r: float, R: float, duree: float, c := "7ff3ea") -> void:
	ring.append({"p": p, "r": r, "R": R, "t": 0.0, "m": duree, "c": Color(c), "lum": false})


func feu_au_sol(p: Vector2, r: float, vie: float, d: float, src := "fla", arme := false, mal := false) -> void:
	pools.append({"p": p, "r": r, "t": vie, "d": d, "src": src, "arme": arme, "mal": mal, "tic": 0.0, "a": randf() * TAU})


func secoue(v: float) -> void:
	shake = minf(20.0, maxf(shake, v))


# ---------------- dégâts ----------------
## o : tic (1 = continu, 2 = sans éclair), choc, kx (recul), feu
func blesse(e: Engin, d: float, src: String, o := {}) -> void:
	if e.mort:
		return
	e.der = src
	if o.has("choc") and e.glace > 0.0:
		elem.brise(e)
		if e.mort:
			return
	var tic: int = o.get("tic", 0)
	var crit: bool = tic == 0 and randf() < m.crit
	d *= m.dmg * (2.5 if crit else 1.0)
	if e.acide > 0.0:
		d *= 1.0 + e.ac_k
	if e.id == "bosst" and not hostiles.wagons_boss().is_empty():
		d *= 0.3
	e.hp -= d
	if tic == 0:
		e.fl = 0.07
	elif tic == 1 and not e.lourd:
		e.fl = maxf(e.fl, 0.02)
	degats_par[src] = degats_par.get(src, 0.0) + d
	if tic == 0:
		if d >= 14.0:
			texte(e.p + Vector2(randf_range(-10, 10), 0), str(roundi(d)) + (" !" if crit else ""), "ffd84a" if crit else "fff3da", 23 if crit else 16)
		son.emit("touche", 1.0)
	if o.has("k") and not e.lourd:
		e.k += o.k * (0.3 if physique and src == "ram" else 1.0) / e.masse
	if o.get("feu", 0.0) > 0.0:
		e.feu_d = maxf(o.feu, e.feu_d) if e.feu > 0.0 else o.feu
		e.feu = 2.2
	if e.hp <= 0.0:
		tue(e)


func zone(p: Vector2, r: float, d: float, src: String, o := {}) -> void:
	for e in ens.duplicate():
		var q: float = e.p.distance_to(p)
		if not e.mort and q < r + e.r:
			var oo := {"choc": true, "k": (e.p - p) / maxf(q, 1.0) * 190.0}
			oo.merge(o)
			blesse(e, d * (1.0 if q < r * 0.6 else 0.65), src, oo)
	for b in objets(p, r):
		if b.bar and b.p.distance_to(p) < r + 10.0:
			baril(b, 0.12)


func baril(b: Objet, retard := 0.0) -> void:
	if b.meche >= 0.0:
		return
	b.meche = retard + randf() * 0.08
	meches.append(b)


func tue(e: Engin) -> void:
	if e.mort:
		return
	e.mort = true
	kills += 1
	if missions: missions.tue(e)
	gagne_argent(Reglages.PRIME.get(e.id, 1))
	combo += 1
	combo_t = 2.2
	var R: float = {"moto": 34, "jeep": 52, "kami": 74, "brute": 80, "mort": 60, "artil": 74, "elite": 130, "bossw": 120, "bosst": 220}.get(e.id, 50)
	boum(e.p, R)
	if Reglages.SANG.has(e.id): saigne(e.p, e.k + e.dir() * e.v * 0.4 + (e.p - cab.p).normalized() * 60.0, Reglages.SANG[e.id])
	debris(e.p, int(R / 5.0), ["3a2a22", "7d3b21", "8b8680", "1d0f09", "d6a322"], 1.4 if R > 70 else 1.0)
	if e.pet > 0.0 and e.feu > 0.0:
		elem.saute(e)
	if e.id == "kami":
		zone(e.p, 78, 45, "exp")
	var reste := e.xp
	while reste > 0:
		var val := 5 if reste >= 5 else 1
		reste -= val
		gemme(e.p + Outil.hasard(e.r), val)
	if e.id == "elite":
		butin(e.p, "caisse")
		secoue(16)
	elif randf() < 0.022:
		butin(e.p, "bidon")
	if combo == 10 or combo % 25 == 0:
		texte(cab.p, "Carnage ×%d" % combo, "ffd84a", 26, 1.2)
	if e.id == "bossw" and not boss.is_empty():
		banniere.emit("Remorque détruite", "La cabine du Léviathan est à nu !" if hostiles.wagons_boss().is_empty() else "")
	if e.id == "bosst":
		victoire()


func gagne_argent(v: float) -> void:
	if paye: argent += v * m.gain


## Les ennemis durcissent avec la distance à la porte du hub, et surtout avec le temps : 1 de plus toutes les 40 secondes, 3 de plus par Léviathan abattu.
func danger() -> int:
	return loin() + int(t / 40.0) + cycle * 3


func loin() -> int:
	var d := (ici - Carte.DEPART).abs()
	return maxi(d.x, d.y)


func durete() -> float:
	var k := 1.0 + loin() * 0.1 + t / 140.0 + pow(t / 330.0, 2.0) + pacte if aventure else 1.0 + t / 180.0
	return k * pow(Reglages.PAR_BOSS.pv, cycle)


## Les dégâts que font les ennemis : 1 au tout début.
func force() -> float:
	return (1.1 + t / 260.0 if aventure else 1.0 + t / 450.0) * pow(Reglages.PAR_BOSS.degats, cycle)


## Combien ils sont : 1 tant qu'aucun Léviathan n'est tombé.
func foule() -> float:
	return pow(Reglages.PAR_BOSS.nombre, cycle)


## Le hub : qui est à côté, et la porte de sortie.
func _au_hub(dt: float) -> void:
	Hub.fume(self, hub.objets, dt)
	hub.vie.maj(self, dt)
	if essaim: essaim.maj(dt)
	proche = hub.proche(cab.p) if not cab.mort else ""
	gronde -= dt
	var pres := INF
	var qui := ""
	for id in hub.gens:
		var l: float = hub.gens[id].p.distance_to(cab.p)
		if l < pres:
			pres = l
			qui = id
	regard = lerpf(regard, smoothstep(520.0, 210.0, pres), minf(1.0, 1.6 * dt))
	if pres < 480.0 and not hub.vus.has(qui):
		hub.vus[qui] = true
		var t := Dialogues.de(hub.gens[qui].gens)
		banniere.emit(t.lieu, "Chez " + t.nom if not t.nom.begins_with("Le ") else "Chez l" + t.nom.substr(1))
	if not boost and not cab.mort:       # il tousse et il fume
		if randf() < dt * 9.0: puff("fum", cab.p + cab.dir() * 20.0, randf_range(4, 8), 1.4, {"z": 30.0, "vz": 30.0, "gr": 9.0, "v": Vector2(VENT.x, 0) - cab.dir() * 20.0, "a": 0.6})
		if cmd_nitro and gronde <= 0.0:
			gronde = 2.2
			texte(cab.p, ["Pas de boost…", "Teuf… teuf…", "Clong !"].pick_random(), "ffb45e", 21, 1.4)
			debris(cab.p, 2, ["8b8680", "76674e"], 0.5)
			son.emit("panne", 0.5)
	var d := cab.p.distance_to(hub.sortie) if hub.sortie != Vector2.INF else INF
	if d < Hub.RSORTIE and not dehors:
		dehors = true
		sort_du_hub.emit()
	elif d > Hub.RSORTIE * 1.5: dehors = false


## Le camion traverse les planches.
func casse_barre(cle: String) -> void:
	var b: Dictionary = hub.barres[cle]
	hub.casse(cle)
	for i in 34:
		var p: Vector2 = b.p + Vector2(randf_range(-58, 58), 0).rotated(b.a) * b.t
		deb.append({"p": p, "z": randf_range(8, 70), "v": cab.dir().rotated(randf_range(-0.7, 0.7)) * randf_range(120, 520), "vz": randf_range(60, 330), "w": randf_range(6, 10), "a": randf() * TAU, "va": randf_range(-14, 14), "c": Color(["a17f60", "8a5f38", "6e4526", "c2a06a", "ffcf23"].pick_random()), "vie": randf_range(1.6, 3.2), "long": randf_range(2.5, 6.0)})
	for i in 14: poussiere(b.p + Vector2(randf_range(-55, 55), 0).rotated(b.a) * b.t, cab.a + PI, 2.2)
	anneau(b.p, 30, 220, 0.45, "ffd9a0")
	secoue(16)
	nitro = minf(1.0, nitro + 0.4)
	son.emit("boum", 0.8)
	son.emit("choc", 1.0)
	barre_cassee.emit(cle)


## Les lourds battants coulissent dans les tours, avec du sable et des étincelles.
func _glisse_porte(dt: float) -> void:
	var ferme := ouvre_but < ouvre
	ouvre = move_toward(ouvre, ouvre_but, dt * (1.7 if ferme else 0.8))
	var t_: float = portail.t
	for k in [-1.0, 1.0]:
		var p: Vector2 = portail.p + Vector2(k * 31.0 * ouvre * t_, 14.0)
		puff("sab", p + Outil.hasard(12), randf_range(8, 14), 0.9, {"gr": 16.0, "vz": 16.0, "a": 0.7})
		if randf() < 0.3: etincelles(p, 2)
	secoue(2.5)
	if ouvre == ouvre_but:
		secoue(11 if ferme else 5)
		son.emit("boum" if ferme else "choc", 0.9)
		if ferme:
			for i in 26: puff("sab", portail.p + Vector2(randf_range(-62, 62), 18), randf_range(10, 18), 1.3, {"gr": 22.0, "v": Vector2(randf_range(-60, 60), randf_range(40, 190)), "vz": 14.0, "a": 0.8})


func _explore() -> void:
	var k: Carte = terrain
	k.anticipe(ici)
	brume_t -= rt - brume_rt
	brume_rt = rt
	if brume_t <= 0.0:             # la carte se dessine autour du camion
		brume_t = 0.25
		const L := Carte.CASE / Carte.SUB
		var o := Carte.sous_case(cab.p)
		for x in range(-2, 3):
			for y in range(-2, 3):
				var s := o + Vector2i(x, y)
				if Carte.dedans(Vector2i(floori(s.x / float(Carte.SUB)), floori(s.y / float(Carte.SUB)))) and (Carte.ORIGINE + (Vector2(s) + Vector2(0.5, 0.5)) * L).distance_to(cab.p) < 1020.0: brume[s] = true
	var d := cab.p.distance_to(k.portes[Carte.DEPART] + Vector2(0, 90))
	if d > 330.0 + rem.size() * ECART and not dehors and not fantome:
		dehors = true
		missions.ferme()
	var c := Carte.case_de(cab.p)
	if c == ici or not Carte.dedans(c): return
	ici = c
	if vues.has(c): return
	vues[c] = true
	gagne_argent(Reglages.PRIME_CASE)
	texte(cab.p, "Case %s : +%d pièces" % [Carte.nom(c), roundi(Reglages.PRIME_CASE * m.gain)] if paye else "Case " + Carte.nom(c), "ffd84a", 24, 1.8)
	son.emit("choix", 1.0)


func butin(p: Vector2, k: String) -> void:
	gems.append({"p": p, "k": k, "val": 0, "t": 0.0, "v": Vector2.ZERO, "tire": false, "w": 120.0, "pris": false})


func gemme(p: Vector2, val: int) -> void:
	if gems.size() > 260:
		for g in gems:
			if g.k == "xp":
				g.val += val
				return
	gems.append({"p": p, "k": "xp", "val": val, "t": randf() * 9.0, "v": Outil.cap(randf() * TAU) * 60.0, "tire": aventure, "w": 120.0, "pris": false})


func encaisse(s: Engin, d: float) -> void:
	if hub: return                 # au hub, rien ne fait mal
	if fin or mode == "menu":
		return
	sh_t = 4.0 / eff.vit
	if sh > 0.0:
		var pris := minf(sh, d)
		sh -= pris
		d -= pris
		anneau(s.p, 20, 44, 0.25)
		if sh <= 0.0 and onde:
			zone(cab.p, 230, 70, "bou")
			anneau(cab.p, 30, 240, 0.5)
		if d <= 0.0:
			return
	if s.ko > 0.0:
		return
	if s.cab:
		d = minf(d, maxf(0.0, s.maxi * 0.4 - choc))
		if d <= 0.0: return
		choc += d
	s.hp -= d
	s.fl = 0.1
	if s.cab:
		secoue(4 + d * 0.3)
		son.emit("aie", 1.0)
		rouge = 0.35
		texte(s.p, "-%d" % ceili(d), "ff6a4a", 20)
		if s.hp <= 0.0:
			if sauve == 1:
				sauve = 2
				s.hp = s.maxi * 0.5
				zone(s.p, 260, 120, "rep")
				boum(s.p, 150)
				banniere.emit("Sauvé par l’atelier", "La cabine repart avec la moitié de ses PV")
				return
			s.hp = 0.0
			_mort()
	elif s.hp <= 0.0:
		s.hp = 0.0
		s.ko = 9.0
		boum(s.p, 44)
		son.emit("panne", 1.0)
		texte(s.p, "En panne !", "ffb45e", 20, 1.2)
		if missions and s.special: missions.abime(s)
		bilan()


func _mort() -> void:
	fin = true
	fin_t = 2.6
	lent = 0.35
	gagne = false
	boum(cab.p, 170)
	debris(cab.p, 40, ["b2371c", "3a2a22", "8b8680"], 1.5)
	cab.mort = true
	chaine = 0.0
	secoue(20)
	banniere.emit("Convoi détruit", "")


func victoire() -> void:
	var tete: Engin = boss.head
	for s: Engin in boss.segs:
		if not s.mort:
			s.xp = 5
			tue(s)
	if not aventure:
		fin = true
		fin_t = 3.4
		gagne = true
		lent = 0.3
	boss = {}
	eb.clear()
	tele.clear()
	for e in ens.duplicate():
		if not e.mort:
			e.xp = 1
			tue(e)
	for i in 5:
		boum(tete.p + Outil.hasard(90), randf_range(90, 180))
	secoue(20)
	if not aventure:
		banniere.emit("Léviathan abattu", "La route est à toi")
		return
	cycle += 1                     # le voyage continue, en bien plus dur
	hostiles.repose()
	cab.hp = cab.maxi
	for i in 2: butin(tete.p + Outil.cap(i * PI) * 60.0, "caisse")
	banniere.emit("Léviathan abattu", "Le désert se durcit : ils sont plus nombreux, et plus solides")
	boss_abattu.emit()


## Reprend après la victoire : les ennemis durcissent et un nouveau Léviathan arrive.
func continue_sans_fin() -> void:
	fin = false
	cycle += 1
	cyc0 = t
	hostiles.evt = 1
	cab.hp = cab.maxi
	mode = "jeu"
	banniere.emit("Sans fin", "Le désert se durcit")


func casse(o: Objet) -> void:
	o.mort = true
	debris(o.p, 12 if o.r < 60.0 else 30, ["6e3a22", "844a2c", "2a1712"])
	for i in 6:
		poussiere(o.p, randf() * TAU, 1.5)
	if randf() < 0.5:
		gemme(o.p, 1)
	son.emit("boum", 0.35)


func _ecrase(o: Objet) -> void:
	o.mort = true
	var c: Array = {"os": ["e9d5ae", "cdb48a"], "cactus": ["5f7a35", "7a9845"], "arbre": ["5d3a26", "6b452e"]}.get(o.id, ["8a5f38", "6e4526"])
	debris(o.p, 14, c, 0.8)
	son.emit("choc", 0.4)


# ---------------- encerclement ----------------
func _boucle(dt: float) -> void:
	bcd -= dt
	if bcd > 0.0 or mode == "menu":
		return
	var n := path.size()
	var lim := maxi(1, int(n - 1 - portee()))
	for i in range(n - 50, lim, -1):
		if absf(path[i].x - cab.p.x) >= 9.0 or absf(path[i].y - cab.p.y) >= 9.0:
			continue
		var pts := PackedVector2Array()
		for q in range(i, n, 3):
			pts.append(path[q])
		var aire := 0.0
		for q in pts.size():
			aire += pts[q - 1].cross(pts[q])
		if absf(aire / 2.0) < 9000.0:
			continue
		var vis := ens.filter(func(e: Engin): return not e.mort and Outil.dans_poly(pts, e.p))
		if vis.is_empty():
			bcd = 0.5
			return
		bcd = 2.5
		polys.append({"pts": pts, "t": 0.0})
		son.emit("boucle", 1.0)
		secoue(9)
		nitro = minf(1.0, nitro + 0.3)
		for q in pts:
			if randf() < 0.6:
				poussiere(q, randf() * TAU, 2)
				if randf() < 0.4:
					puff("feu", q, 14, 0.5, {"vz": 50.0, "gr": 20.0, "a": 0.9})
		for e: Engin in vis:
			blesse(e, (45 + lvl * 4) * m.loop * (1.6 if e.lourd else 1.0), "las")
		for g in gems:
			if Outil.dans_poly(pts, g.p):
				g.tire = true
		if not vis.is_empty(): texte(cab.p, "Encerclement ×%d" % vis.size(), "ffd84a", 30, 1.4)
		return


# ---------------- pas de simulation ----------------
func besoin_xp() -> int:
	return roundi(5 + lvl * 3 + lvl * lvl * 0.4)


func maj(dt0: float) -> void:
	rt += dt0
	if fin:
		fin_t -= dt0
		if fin_t <= 0.0:
			lent = 1.0
			mode = "fin"
			finie.emit()
			return
	var dt := dt0 * lent
	if not fantome: t += dt * (1.0 if mode == "jeu" else 0.01)
	if ouvre != ouvre_but: _glisse_porte(dt)
	combo_t -= dt
	if combo_t <= 0.0:
		combo = 0
	rouge = maxf(0.0, rouge - dt)
	choc = maxf(0.0, choc - cab.maxi * 0.8 * dt)
	shake *= 1.0 - minf(1.0, 6.0 * dt0)
	if not cab.mort:
		_conduit(dt)
		if aventure: _explore()
	if hub: _au_hub(dt)
	_file(dt, dt0)
	cab.fl -= dt
	cab.sang *= 1.0 - dt / (12.0 if tempete > 0.0 else 50.0)      # ça part peu à peu, plus vite dans une tempête de sable
	if not cab.mort and mode == "jeu":
		armes.toit(dt)
		cab.hp = minf(cab.maxi, cab.hp + (eff.heal + m.soin) * dt)
		sh_t -= dt
		if sh_t <= 0.0:
			sh = minf(sh_max, sh + sh_max * 0.3 * eff.vit * dt)
		if eff.pul:
			pul -= dt
			if pul <= 0.0:
				pul = 15.0
				for g in gems:
					if g.k == "xp":
						g.tire = true
				anneau(cab.p, 500, 20, 0.5)
	_poussieres(dt)
	autour_t -= dt
	if autour_t <= 0.0 and mode != "menu":      # le décor est prêt avant que les ennemis y roulent
		autour_t = 0.5
		objets(cab.p, 1250.0)
	if not fantome: hostiles.maj(dt)
	_range_foule()
	armes.projectiles(dt)
	elem.maj(dt)
	_dangers(dt)
	_ramasse(dt)
	if missions and not cab.mort: missions.maj(dt)
	_particules(dt)
	tempete -= dt
	temp_v += ((1.0 if tempete > 0.0 else 0.0) - temp_v) * minf(1.0, 0.5 * dt)
	if monde.size() > 110:
		for c: Vector2i in monde.keys():
			if ((Vector2(c) + Vector2(0.5, 0.5)) * TUILE).distance_to(cab.p) > 2600.0:
				monde.erase(c)
		durs.clear()
		for l in monde.values():
			for o: Objet in l: range_dur(o)
	cam += (cab.p + cab.dir() * (-130.0 if mode == "menu" else 95.0 * (1.0 - 0.6 * regard)) + Vector2(0, -225.0 * regard) - cam) * minf(1.0, 3.2 * dt0)
	if mode == "jeu" and not fin and (attente > 0 or coffre > 0):
		choix_a_faire.emit()


func _conduit(dt: float) -> void:
	var c := cab
	var frein := cmd_frein and not bot
	sur_nitro = boost and not bot and cmd_nitro and nitro > (0.0 if sur_nitro else 0.12) and not fin
	if sur_nitro:
		nitro = maxf(0.0, nitro - dt / (1.7 * m.nitro))
	else:
		nitro = minf(1.0, nitro + dt / 6.0 * m.nitro)
	var vm: float = 176.0 * m.spd * (1.95 if sur_nitro else 0.55 if frein else 1.0)
	if not boost: vm *= 0.72 + 0.1 * sin(rt * 9.0)
	if hub and not film and (frein or (cmd_tourne == 0.0 and not sur_nitro and cmd_vise != Vector2.INF and cmd_vise.distance_to(c.p) < 70.0)): vm = 0.0      # au hub, on peut s'arrêter
	c.v += (vm - c.v) * minf(1.0, (5.0 if sur_nitro else 2.6) * dt)
	var tour: float = 2.75 * m.turn * (0.85 if sur_nitro else 1.25 if frein else 1.0)
	var cap0 := c.a
	if bot:
		var x := c.p.x + 260.0
		c.a = Outil.tourne(c.a, atan2(Terrain.route_y(x) + sin(rt * 0.5) * 130.0 - c.p.y, 260.0), tour * dt)
	else:
		if cmd_tourne != 0.0:
			c.vr = lerpf(c.vr, cmd_tourne * tour, minf(1.0, 14.0 * dt))
		elif cmd_vise != Vector2.INF:
			var d := cmd_vise - c.p
			c.vr = clampf(Outil.ecart(c.a, d.angle()) * 9.0, -tour, tour) if d.length() > 26.0 else 0.0
		else:
			c.vr = lerpf(c.vr, 0.0, minf(1.0, 14.0 * dt))
		c.a += c.vr * dt
	if hub: c.a = Outil.tourne(cap0, c.a, tour * dt * clampf(c.v / 70.0, 0.0, 1.0))      # à l'arrêt, il ne tourne pas sur place
	c.p += c.dir() * c.v * dt
	if physique:
		hostiles.elan(c, dt)
	var gene := Vector2.ZERO       # tout ce qui bloque l'avant du camion, additionné
	var avant := c.p - c.dir() * c.v * dt
	var cap := c.a
	for o in objets(c.p, maxf(60.0, (hub.rmax if hub else missions.rmax if missions else 0.0) + 20.0)):
		if fantome: break
		var d := c.p - o.p
		var q := d.length()
		if o.r <= 0.0:
			if q < 26.0 and mode != "menu":
				_ecrase(o)
			continue
		if q >= o.r + 19.0:
			continue
		if o.bar:
			baril(o)
			continue
		if o.barre != "":              # des planches : il faut le boost
			if sur_nitro or (boost and c.v > 250.0):
				casse_barre(o.barre)
				continue
			if gronde <= 0.0:
				gronde = 2.0
				texte(c.p, "Fonce avec le boost : %s !" % Manette.touche("boost") if boost else "Trop solide !", "ffd84a", 22, 1.8)
				son.emit("choc", 0.5)
		if o.dur == 1:
			casse(o)
			c.v *= 0.75
			secoue(4)
			continue
		var nn := d / maxf(q, 1.0)
		c.p = o.p + nn * (o.r + 19.5)
		var face := -c.dir().dot(nn)
		if face > 0.0:
			gene += nn
			var tg := nn.angle()
			var t1 := tg + PI / 2.0
			var t2 := tg - PI / 2.0
			c.a = Outil.tourne(c.a, t1 if absf(Outil.ecart(c.a, t1)) < absf(Outil.ecart(c.a, t2)) else t2, 5.0 * dt)
			if o.choc < rt:
				o.choc = rt + 0.8
				if face > 0.5 and c.v > 120.0:
					encaisse(c, 5)
					etincelles(c.p - nn * 18.0, 10)
					c.v *= 0.5
	var paroi := terrain.repousse(c) if not fantome else Vector2.ZERO
	if paroi != Vector2.ZERO:
		var face := -c.dir().dot(paroi)
		if face > 0.0:
			gene += paroi
			var t1 := paroi.angle() + PI / 2.0
			var t2 := paroi.angle() - PI / 2.0
			c.a = Outil.tourne(c.a, t1 if absf(Outil.ecart(c.a, t1)) < absf(Outil.ecart(c.a, t2)) else t2, 5.0 * dt)
			if mur_t < rt and face > 0.5 and c.v > 120.0:
				mur_t = rt + 0.8
				encaisse(c, 5)
				etincelles(c.p - paroi * 18.0, 10)
				c.v *= 0.5
	if gene != Vector2.ZERO and c.v > 20.0 and c.p.distance_to(avant) < c.v * dt * 0.35:      # il pousse mais n'avance pas
		bute += gene * dt
		if bute.length() > 0.2:    # coincé dans un creux : il fait demi-tour vers la sortie
			sortie = bute.angle()
			sortie_t = 0.8
	else: bute *= 1.0 - minf(1.0, 2.0 * dt)
	if c.p.distance_to(serre_la) > 40.0:
		serre_la = c.p
		serre = 0.0
	elif gene != Vector2.ZERO and c.v > 20.0:
		serre += dt
		if serre > 1.0:            # il tremble entre deux murs : il repart par où il est venu
			serre = 0.0
			sortie = (path[maxi(0, path.size() - 1 - int(150.0 / PAS))] - c.p).angle()
			sortie_t = 0.9
	if sortie_t > 0.0:
		sortie_t -= dt
		c.a = Outil.tourne(cap, sortie, 5.0 * dt)      # ni le volant ni les murs ne comptent pendant ce temps
	var l := path[path.size() - 1]
	while true:
		var q := l.distance_to(c.p)
		if q <= PAS:
			break
		l += (c.p - l) / q * PAS
		path.append(l)
	if path.size() > 640:
		path = path.slice(path.size() - 560)
	_boucle(dt)


func _file(dt: float, dt0: float) -> void:
	var leve := false
	for i in rem.size():
		var s := rem[i]
		s.d += ((i + 1) * ECART + 4.0 - s.d) * minf(1.0, 2.2 * dt)
		s.p = pos(s.d)
		s.a = (pos(maxf(0.0, s.d - 18.0)) - pos(s.d + 18.0)).angle()
		s.fl -= dt
		s.sang *= 1.0 - dt / (12.0 if tempete > 0.0 else 50.0)
		s.v = cab.v
		if physique:
			hostiles.elan(s, dt)
		if i > 1 and s.p.distance_to(cab.p) < 46.0:
			leve = true
		if s.ko > 0.0:
			s.ko -= dt * eff.fix
			if randf() < dt * 9.0:
				puff("fum", s.p, 7, 1, {"z": 16.0, "vz": 34.0, "v": Vector2(VENT.x, 0), "gr": 10.0, "a": 0.55})
			if s.ko <= 0.0 and not s.explose:
				s.ko = 0.0
				s.hp = s.maxi * 0.6
				bilan()
		elif mode == "menu":
			s.ta = s.a + sin(rt * 0.7 + i) * 0.8
			s.rot += 9.0 * dt
		elif not cab.mort:
			armes.tire(s, dt)
			if eff.heal > 0.0:
				s.hp = minf(s.maxi, s.hp + eff.heal * 1.6 * dt)
	if cab.mort:       # les remorques sautent une à une
		chaine += dt0
		for i in rem.size():
			var s := rem[i]
			if chaine > (i + 1) * 0.5 and not s.explose:
				s.explose = true
				s.ko = 99.0
				boum(s.p, 70)
				debris(s.p, 10, ["3a2a22", "8b8680"])
	cab.lift += ((20.0 if leve else 0.0) - cab.lift) * minf(1.0, 9.0 * dt)


func _poussieres(dt: float) -> void:
	var vs := segments()
	for i in vs.size():
		var o := vs[i]
		if o.explose or o.mort:
			continue
		o.em += cab.v * dt
		var seuil := 26.0 if i > 0 else 13.0
		if o.em > seuil:
			o.em = fmod(o.em, seuil)
			for k in [-1.0, 1.0]:
				poussiere(o.p - o.dir() * 26.0 + o.cote_droit() * 13.0 * k, o.a, (1.5 if sur_nitro else 1.0) * (0.85 if i > 0 else 1.05))
		if i == 0 or i == vs.size() - 1:
			o.tk += cab.v * dt
			if o.tk > 15.0:
				o.tk = 0.0
				_trace(o, true)
	if sur_nitro:
		for k in [-1.0, 1.0]:
			puff("feu", cab.p - cab.dir() * 17.0 + cab.cote_droit() * 13.0 * k, 5, 0.25, {"z": 42.0 + cab.lift, "v": -cab.dir() * 90.0, "vz": 40.0, "gr": 10.0, "a": 1.0})
	for e in ens:
		e.em += e.v * dt
		if e.em > (15.0 if e.lourd else 21.0) + ens.size() * 0.25:
			e.em = 0.0
			poussiere(e.p - e.dir() * e.r + Outil.hasard(e.r * 0.5), e.a, 2.1 if e.lourd else 0.65 if e.id == "moto" else 1.4 if e.masse > 2.0 else 0.95)
		e.tk += e.v * dt
		if e.tk > 16.0:
			e.tk = 0.0
			_trace(e)


func _dangers(dt: float) -> void:
	var vs := segments()
	for b in eb:
		b.vie -= dt
		b.p += b.v * dt
		if cab.mort:
			continue
		for s in vs:
			if s.p.distance_to(b.p) < s.r * 0.8 + b.r * 0.6:
				encaisse(s, b.d)
				etincelles(b.p, 3)
				b.vie = 0.0
				break
	eb = eb.filter(func(b): return b.vie > 0.0)
	for q in tele:
		q.t += dt
		if q.t >= q.m:
			boum(q.p, q.r)
			for s in vs:
				if s.p.distance_to(q.p) < q.r + 10.0:
					encaisse(s, q.d)
	tele = tele.filter(func(q): return q.t < q.m)
	for q in mines:
		q.t += dt
		if q.t > 0.5 and ens.any(func(e: Engin): return not e.mort and e.p.distance_to(q.p) < e.r + 24.0):
			q.f = true
			if eff.volt > 0:
				q.z *= 1.35
				q.d *= 1.25 + 0.1 * eff.volt
			boum(q.p, q.z)
			zone(q.p, q.z, q.d, "min")
			if eff.volt > 0:
				elem.mine_volt(q)
			if q.sol:
				feu_au_sol(q.p, 46, 3, 18, "fla", true)
	mines = mines.filter(func(q): return not q.f and q.t < 22.0)
	for q in pools:
		q.t -= dt
		q.tic -= dt
		if randf() < dt * 9.0 * minf(1.0, q.r / 30.0) * minf(1.0, 45.0 / pools.size()):
			puff("feu", q.p + Outil.hasard(q.r * 0.7), randf_range(7, 13), 0.5, {"vz": 32.0, "gr": 6.0, "a": 0.9})
		if q.tic <= 0.0:
			q.tic = 0.25
			if q.mal:
				for s in vs:
					if not cab.mort and s.p.distance_to(q.p) < q.r + 12.0:
						encaisse(s, q.d * 0.25)
						break
			else:
				for e in ens.duplicate():
					if not e.mort and e.p.distance_to(q.p) < q.r + e.r:
						blesse(e, q.d * 0.25, q.src, {"tic": 2, "feu": 5.0})
	pools = pools.filter(func(q): return q.t > 0.0)
	if pools.size() > 150:
		pools = pools.slice(20)
	for b in meches.duplicate():
		if b.mort:
			continue
		b.meche = maxf(0.0, b.meche - dt)
		if b.meche <= 0.0:
			b.mort = true
			boum(b.p, 82)
			debris(b.p, 6, ["c22c18", "edbc36"])
			zone(b.p, 88, 55, "exp")
			feu_au_sol(b.p, 34, 0.5, 8, "exp")
			for s in vs:
				if s.p.distance_to(b.p) < 62.0:
					encaisse(s, 7)
	meches = meches.filter(func(b: Objet): return not b.mort)


func _ramasse(dt: float) -> void:
	var mag: float = 105.0 + eff.mag + m.mag
	for g in gems:
		g.t += dt
		g.p += g.v * dt
		g.v *= 1.0 - minf(1.0, 5.0 * dt)
		if cab.mort:
			continue
		var q: float = g.p.distance_to(cab.p)
		if q > mag and not g.tire:
			for s in rem:
				if s.p.distance_to(g.p) < 58.0:
					g.tire = true
					break
		if q < mag or g.tire:
			g.w = minf(900.0, g.w + 900.0 * dt)
			g.p += (cab.p - g.p) / maxf(q, 0.01) * minf(q, g.w * dt)
			if g.p.distance_to(cab.p) < 26.0:
				g.pris = true
				if g.k == "xp":
					xp += g.val * eff.xp
					son.emit("xp", 1.0)
				elif g.k == "bidon":
					cab.hp = minf(cab.maxi, cab.hp + 20.0)
					texte(cab.p, "+20 PV", "9ff0a8", 22, 1)
					son.emit("choix", 1.0)
				else:
					coffre += 1
					son.emit("niveau", 1.0)
	gems = gems.filter(func(g): return not g.pris and (g.k != "xp" or g.t < 70.0))
	while xp >= besoin_xp():
		xp -= besoin_xp()
		lvl += 1
		attente += 1
		cab.hp = minf(cab.maxi, cab.hp + cab.maxi * 0.16)


func _particules(dt: float) -> void:
	tp += dt
	if part.size() > 400: part.clear()      # personne ne les dessine (essais sans affichage)
	for d in deb:
		d.vie -= dt
		d.vz -= 520.0 * dt
		d.z += d.vz * dt
		if d.z < 0.0:
			if d.has("sang"):          # la goutte s'écrase
				if d.vie > 0.0 and randf() < 0.5: _tache(d.p, d.w * randf_range(0.9, 1.7))
				d.vie = 0.0
			d.z = 0.0
			d.vz *= -0.4
			d.v *= 0.6
			d.va *= 0.5
		d.p += d.v * dt
		d.a += d.va * dt
	deb = deb.filter(func(d): return d.vie > 0.0)
	for q in txt:
		q.vie -= dt
		q.z += q.get("monte", 34.0) * dt
	txt = txt.filter(func(q): return q.vie > 0.0)
	for q in ring:
		q.t += dt
	ring = ring.filter(func(q): return q.t < q.m)
	for q in arcs:
		q.t -= dt
	arcs = arcs.filter(func(q): return q.t > 0.0)
	for q in polys:
		q.t += dt
	polys = polys.filter(func(q): return q.t < 0.7)
