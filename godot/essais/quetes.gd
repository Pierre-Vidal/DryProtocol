extends SceneTree
## Un robot joue les missions de l'aventure, sans affichage :
##   godot --headless --path godot --script res://essais/quetes.gd -- qui=azo+dro [mortel] [graine=1] [route]
## Il commence à côté du premier personnage. Avec « route », il part de C1. « mortel » : le camion peut être détruit.

const PAS := 60.0
var P: Partie
var k: Carte
var g := AStarGrid2D.new()
var chemin := PackedVector2Array()
var refait := 0.0
var ici := Vector2.INF
var dernier := Vector2.INF
var coince := 0.0
var recule := 0.0


func _case(p: Vector2) -> Vector2i:
	return Vector2i(((p - Carte.ORIGINE) / PAS).floor()).clamp(Vector2i.ZERO, g.region.size - Vector2i.ONE)


func _init() -> void:
	var o := {"qui": "azo", "graine": "1"}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		o[q[0]] = q[1] if q.size() > 1 else "1"
	seed(int(o.graine))
	P = Partie.new("jeu", false, true)
	k = P.terrain
	g.region = Rect2i(0, 0, int(Carte.COLS * Carte.CASE / PAS), int(Carte.LIGNES * Carte.CASE / PAS))
	g.update()
	for x in g.region.size.x:
		for y in g.region.size.y:
			var p := Carte.ORIGINE + (Vector2(x, y) + Vector2(0.5, 0.5)) * PAS
			if k.falaise(p.x, p.y) > 0.0: g.set_point_solid(Vector2i(x, y))
			elif k.falaise(p.x + 60, p.y) + k.falaise(p.x - 60, p.y) + k.falaise(p.x, p.y + 60) + k.falaise(p.x, p.y - 60) > 0.0: g.set_point_weight_scale(Vector2i(x, y), 5.0)
	for c in P.missions.decor:
		for q: Objet in P.missions.decor[c]:
			if q.dur == 2 and q.r > 0:
				for x in range(-2, 3):
					for y in range(-2, 3):
						var p := q.p + Vector2(x, y) * PAS
						if q.p.distance_to(Carte.ORIGINE + (Vector2(_case(p)) + Vector2(0.5, 0.5)) * PAS) < q.r + 40.0: g.set_point_solid(_case(p))
	var parle := {"id": ""}
	P.rencontre.connect(func(id): parle.id = id)
	P.choix_a_faire.connect(func():
		while P.attente or P.coffre:
			Choix.propose(P).pick_random().f.call()
			if P.attente: P.attente -= 1
			else: P.coffre -= 1)
	P.ajoute("gat", 1, true)
	var liste: Array = o.qui.split("+")
	if not o.has("route"):
		P.cab.p = Lieux.place(liste[0]) + Vector2(-100, 420)
		P.cab.a = 0.0
		P.path.clear()
		for i in range(420, 0, -1): P.path.append(P.cab.p - P.cab.dir() * i * P.PAS)
		P.ici = Lieux.TOUS[liste[0]].case
	var debut := Time.get_ticks_msec()
	var rates := 0
	for id in liste:
		if P.mode != "jeu":
			print("ECHEC  %s : camion détruit avant" % Lieux.TOUS[id].nom)
			rates += 1
			continue
		var t0 := P.t
		var a := -1.0
		var essais := 0
		while P.mode == "jeu" and P.missions.etat[id] != Missions.FINIE and P.t - t0 < 260.0 and Time.get_ticks_msec() - debut < 85000:
			if not o.has("mortel"): P.cab.hp = P.cab.maxi
			_roule(id)
			P.maj(1.0 / 30.0)
			if parle.id != "":
				var q: String = parle.id
				parle.id = ""
				if P.missions.etat[q] == Missions.A_RENDRE: P.missions.recompense()
				elif q == id:
					essais += 1
					if a < 0: a = P.t
					P.missions.accepte(q)
		var ok: bool = P.missions.etat[id] == Missions.FINIE and P.rem.any(func(r): return r.id == id) and P.acquis.has(id)
		rates += int(not ok)
		print("%s %s : trouvé en %d s, mission en %d s, %d essai(s), %d épaves, PV %d/%d, %d wagons, %s" % ["OK    " if ok else "ECHEC ", Lieux.TOUS[id].nom, a - t0, P.t - a, essais, P.kills, P.cab.hp, P.cab.maxi, P.rem.size(), "" if ok else str(P.missions.resume()) + " en " + Carte.nom(P.ici)])
	if rates and P.mode == "jeu": print("  camion en ", P.cab.p, " (", Carte.nom(P.ici), "), vise ", P.cmd_vise, ", but ", ici, ", chemin de ", chemin.size(), " cases, falaise ", k.falaise(P.cab.p.x, P.cab.p.y), ", case bouchée ", g.is_point_solid(_case(P.cab.p)), ", vitesse ", P.cab.v)
	print("%d échec(s) en %d s" % [rates, (Time.get_ticks_msec() - debut) / 1000])
	P.libere()
	quit(rates)


func _roule(id: String) -> void:
	var M := P.missions
	var but := Lieux.place(id) + Vector2(0, 70)
	var tourne := Vector3.ZERO           # centre et rayon d'une ronde
	if M.active == id and M.etat[id] == Missions.EN_COURS:
		var z := M.zone()
		if z.z > 0: tourne = Vector3(z.x, z.y, 230.0 if id == "dro" else 420.0)
		else:
			for q in M.points:
				if q.fait: continue
				but = q.e.p if q.get("e") else q.p
				if q.k == "relais": tourne = Vector3(but.x, but.y, 120.0)
				break
	elif M.active != id and P.cab.p.distance_to(but) < 400.0 and not M.loin[id]: but = Lieux.place(id) + Vector2(0, 800)
	if tourne.z > 0:
		var c := Vector2(tourne.x, tourne.y)
		var r := P.cab.p - c
		if r.length() < tourne.z * 1.7:
			P.cmd_vise = c + Outil.cap(r.angle() + 0.7) * tourne.z
			P.cmd_nitro = false
			return
		but = c + r.normalized() * tourne.z
	refait -= 1.0 / 30.0
	if refait <= 0.0 or but.distance_to(ici) > 200.0:
		refait = 1.0
		ici = but
		chemin = g.get_point_path(_libre(_case(P.cab.p)), _libre(_case(but)))
	var bon := but
	if P.cab.p.distance_to(but) > 170.0:
		for i in mini(10, chemin.size()):      # le plus loin possible en ligne droite
			var q := Carte.ORIGINE + (chemin[i] + Vector2(0.5, 0.5)) * PAS
			if i > 3 and range(1, 12).any(func(j): return g.is_point_solid(_case(P.cab.p.lerp(q, j / 12.0)))): break
			bon = q
	# il tourne en rond autour d'un point trop proche : il s'écarte un peu
	coince += 1.0 / 30.0
	if dernier.distance_to(P.cab.p) > 480.0:
		dernier = P.cab.p
		coince = 0.0
	if coince > 5.0:
		recule = 1.6
		coince = 0.0
	recule -= 1.0 / 30.0
	if recule > 0.0: bon = P.cab.p + P.cab.dir() * 300.0 + (k.noeuds[P.ici] - P.cab.p).normalized() * 200.0
	P.cmd_vise = bon
	P.cmd_nitro = P.cab.p.distance_to(but) > 400.0 and P.nitro > 0.5


func _libre(c: Vector2i) -> Vector2i:
	for r in 6:
		for x in range(-r, r + 1):
			for y in range(-r, r + 1):
				var q := (c + Vector2i(x, y)).clamp(Vector2i.ZERO, g.region.size - Vector2i.ONE)
				if not g.is_point_solid(q): return q
	return c
