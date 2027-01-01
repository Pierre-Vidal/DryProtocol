class_name Missions
extends RefCounted
## La grande carte : ses endroits, et la mission en cours. On prend une mission en parlant aux gens du hub, on la fait ici. Quand elle est réussie, la personne appelle par radio et son arme rejoint le convoi.
## Les missions et les endroits sont décrits dans lieux.gd.

signal reussie(id: String)

enum {RIEN, EN_COURS, RATEE}

const PRIME := 60              # pièces par mission
const PRIME_LIEU := 25         # pièces par endroit trouvé
const PRIME_NEUF := 60         # en plus, la toute première fois
const ZONE := {"antenne": 430.0, "cobayes": 660.0, "escorte": 330.0, "batterie": 340.0}

var P: Partie
var k: Carte
var active := ""
var etat := RIEN
var points: Array[Dictionary] = []      # ce qu'il reste à trouver : {p, k : sorte, fait, e : ennemi}
var prog := 0.0
var chrono := 0.0
var gens := 0                  # passagers encore à bord
var decor := {}                # tuile -> objets des endroits
var batis: Array = []          # les bâtiments, pour leur fumée : {id, x, y, a, t}
var trouves := {}              # endroits trouvés depuis le départ
var ecartes := {}              # routes que la radio a écartées
var petites: Trouvailles       # les petites choses à découvrir
var mur: Array[Objet] = []     # ce qui bouche la porte du hub quand elle est fermée
var reserve := {}              # stations-service : ce qu'elles peuvent encore réparer
var rmax := 0.0
var tic := 0.0


func _init(partie: Partie) -> void:
	P = partie
	k = P.terrain
	for id in Lieux.ENDROITS:
		var c := Lieux.centre(id)
		for q in Lieux.ENDROITS[id].decor: _batit(q[0], c + Vector2(q[1], q[2]), q[3], q[4])
		if Lieux.ENDROITS[id].has("soin"): reserve[id] = 1.0
	_batit("porte", k.portes[Carte.DEPART], 0, 2.5)
	for i in Lieux.BOUTS.size():
		var c: Vector2 = k.portes[Lieux.BOUTS[i]]
		if i == k.ia:
			_batit("porte_ia", c, 0, 1.6)
			for x in [-330, 330]: _batit("lampadaire", c + Vector2(x, 130), 0, 1.6)
		else:                      # un cul-de-sac : la route est coupée par un éboulement
			for q in [[-120, -10, 0, 3.0], [70, 10, 60, 3.0], [-20, 60, 20, 2.4]]: _batit("gravats", c + Vector2(q[0], q[1]), q[2], q[3])
			_batit("petit_immeuble", c + Vector2(-360, 90), 0, 2.0)
			_batit("epave", c + Vector2(260, 130), 40, 1.0)
	petites = Trouvailles.new(self)


## La porte du hub se ferme derrière le convoi : on ne revient pas.
func ferme() -> void:
	if not mur.is_empty(): return
	for x in range(-210, 211, 60): mur.append(pose("", k.portes[Carte.DEPART] + Vector2(x, 10), 0.0, 46.0, 2))
	P.secoue(7)
	P.son.emit("panne", 1.0)
	P.banniere.emit("La porte se ferme", "Pas de retour en arrière : survis, et explore !")


## Note cette découverte pour toujours. Vrai si on ne l'avait jamais faite.
func connait(id: String) -> bool:
	if P.decouvertes.has(id): return false
	P.decouvertes[id] = true
	P.gagne_argent(PRIME_NEUF)
	return true


## Pose un bâtiment, avec ce qui arrête le camion autour.
func _batit(id: String, p: Vector2, degres: float, t: float) -> void:
	var a := deg_to_rad(degres)
	var r := Formes.rond(id)
	var o := pose(id, p, Hub.cap(degres), r[0] * t, r[1])
	o.t = t
	o.bar = id == "baril"
	for m in Formes.murs(id): pose("", p + Vector2(m[0], m[1]).rotated(a) * t, 0.0, m[2] * t, 2)
	batis.append({"id": id, "x": p.x, "y": p.y, "a": degres, "t": t})


func pose(id: String, p: Vector2, a: float, r: float, dur: int) -> Objet:
	var o := Objet.new()
	o.id = id
	o.p = p
	o.a = a
	o.r = r
	o.dur = dur
	rmax = maxf(rmax, r)
	var c := Vector2i((p / Partie.TUILE).floor())
	if not decor.has(c): decor[c] = []
	decor[c].append(o)
	if P.monde.has(c): P.monde[c].append(o)
	return o


# ---------------- la mission ----------------
## On sort du hub avec cette mission.
func commence(id: String) -> void:
	active = id
	etat = EN_COURS
	prog = 0.0
	points.clear()
	var l: Dictionary = Lieux.TOUS[id]
	var c := Lieux.centre(l.ou)
	for w in l.get("wagons", []): P.ajoute_special(w)
	match l.genre:
		"escorte": gens = l.n
		"voleurs":
			for q in [Vector2(-640, 330), Vector2(620, 380), Vector2(-60, 700)]: points.append({"k": "garde", "p": libre(c + q)})
		"contrat": points.append({"k": "garde", "p": libre(c + Vector2(0, 210))})
		"pieces":
			for q in [Vector2(-600, -60), Vector2(610, -30), Vector2(20, 480), Vector2(-560, 560), Vector2(620, 620)].slice(0, l.n): points.append({"k": "objet", "p": libre(c + q), "garde": true})
		"course": _pose_fanions()
	for q in points: q.fait = false


func _pose_fanions() -> void:
	var l: Dictionary = Lieux.TOUS[active]
	points.clear()
	chrono = l.chrono
	for i in int(l.n):
		var u := Outil.cap(PI / 2.0 + (i + 1) * TAU / l.n)
		var m := Carte.coin(Lieux.ENDROITS[l.ou].case) + Vector2(0.5, 0.48) * Carte.CASE
		var r := 1.0
		while r > 0.55 and _gene(m + u * Vector2(690, 600) * r, 130.0): r -= 0.05
		points.append({"k": "porte", "p": m + u * Vector2(690, 600) * r, "fait": false})


func _reussie() -> void:
	var id := active
	for q in points:
		if q.get("e"): q.e.mission = false
	points.clear()
	P.detache()
	active = ""
	etat = RIEN
	P.son.emit("niveau", 1.0)
	P.banniere.emit("Mission réussie !", "Ton convoi gagne : " + Reglages.REM[id].nom)
	reussie.emit(id)


func rate(titre: String) -> void:
	etat = RATEE
	points.clear()
	P.detache()
	P.banniere.emit(titre, "Tu pourras reprendre la mission au prochain départ")
	P.son.emit("panne", 1.0)


# ---------------- à chaque pas ----------------
func maj(dt: float) -> void:
	_ambiance(dt)
	_soigne(dt)
	if P.mode != "jeu" or P.fin: return
	_decouvre()
	petites.maj(dt)
	if etat != EN_COURS: return
	var l: Dictionary = Lieux.TOUS[active]
	match l.genre:
		"antenne":
			prog = maxf(0.0, prog + (dt if en_zone() else -dt * 0.5))
			if prog >= l.n: _reussie()
		"batterie":
			if en_zone():
				prog += dt
				if P.rt > tic and randf() < dt * 12.0: _charge()
			if prog >= l.n:
				_reussie()
		"cobayes":
			if prog >= l.n: _reussie()
		"escorte":
			if en_zone():
				prog += dt
				if prog > 1.2: _descend()
			else: prog = 0.0
		"course":
			if compte() > 0:
				chrono -= dt
				if chrono <= 0.0:
					_pose_fanions()
					P.banniere.emit("Trop lent !", "Repasse le premier fanion pour recommencer")
					P.son.emit("panne", 1.0)
	if etat != EN_COURS or points.is_empty(): return
	for q in points:
		if q.fait: continue
		match q.k:
			"garde": _garde(q)
			"objet":
				if q.get("garde") and P.cab.p.distance_to(q.p) < 520.0:
					q.garde = false
					for i in 3: P.hostiles.cree("moto", P.hostiles.bord(0.2))
				if P.segments().any(func(s: Engin): return s.p.distance_to(q.p) < 58.0):
					q.fait = true
					P.anneau(q.p, 10, 90, 0.5, "ffd84a")
					P.son.emit("choix", 1.0)
			"porte":
				if P.cab.p.distance_to(q.p) < 105.0:
					q.fait = true
					P.anneau(q.p, 20, 120, 0.4, "ffd84a")
					P.son.emit("choix", 1.0)
				break                              # les fanions se passent dans l'ordre
		if q.fait: P.texte(P.cab.p, "%d / %d" % [compte(), points.size()], "ffd84a", 26, 1.2)
	if compte() == points.size(): _reussie()


## Des ennemis gardent cet endroit : ils apparaissent quand on approche.
func _garde(q: Dictionary) -> void:
	if q.get("e"):
		if q.e.mort: q.e = null                # semé : il est retourné à sa place
		return
	if P.cab.p.distance_to(q.p) > P.vue_r + 60.0: return
	var gros: bool = Lieux.TOUS[active].genre == "contrat"
	q.e = P.hostiles.cree("elite" if gros else "moto", q.p)
	q.e.mission = true
	if gros: P.banniere.emit("Le Porte-crânes", "C'est lui que veut le Baron")
	else:
		q.e.hp *= 5.0
		q.e.maxi = q.e.hp
	for i in (4 if gros else 3): P.hostiles.cree("moto", libre(q.p + Outil.cap(i * 1.7) * 90.0))


func tue(e: Engin) -> void:
	if etat != EN_COURS: return
	if Lieux.TOUS[active].genre == "cobayes" and en_zone(e.p):
		prog += 1.0
		P.texte(e.p, "%d / %d" % [prog, Lieux.TOUS[active].n], "c4f23c", 22, 1.0)
	if not e.mission: return
	for q in points:
		if q.get("e") != e: continue
		q.e = null
		if Lieux.TOUS[active].genre == "voleurs":      # il lâche sa bonbonne
			q.k = "objet"
			q.p = libre(e.p)
		else: q.fait = true


## Un wagon spécial tombe en panne : des passagers sautent.
func abime(s: Engin) -> void:
	if etat != EN_COURS or s.id != "passagers": return
	gens = maxi(0, gens - 5)
	P.texte(s.p + Vector2(0, -30), "5 passagers ont sauté !", "ff6a4a", 24, 2.0)
	if gens == 0: rate("Plus personne à bord")


## Les passagers sont arrivés.
func _descend() -> void:
	for s in P.rem:
		if s.id != "passagers": continue
		P.anneau(s.p, 10, 120, 0.6, "ffd84a")
		P.texte(s.p, ["Merci !", "On est arrivés !", "De l'eau !"].pick_random(), "fff3da", 24, 2.4)
	P.gagne_argent(gens * 3)
	_reussie()


## L'électricité saute de la centrale au wagon.
func _charge() -> void:
	tic = P.rt + 0.06
	for s in P.rem:
		if s.id != "batterie": continue
		var c := Lieux.centre("centrale") + Vector2([-133, 133].pick_random(), -88)
		P.arcs.append({"pts": [Vector3(c.x, c.y, 200), Vector3(s.p.x, s.p.y, 40)], "t": 0.14})
		P.etincelles(s.p, 2)


# ---------------- les endroits ----------------
func _decouvre() -> void:
	var c := Carte.case_de(P.cab.p)
	if not k.milieux.has(c) or P.cab.p.distance_to(k.milieux[c]) > 900.0: return
	var b := Lieux.BOUTS.find(c)
	var id := Lieux.dans(c) if b < 0 else "bout%d" % b
	if id == "" or trouves.has(id): return
	trouves[id] = true
	P.son.emit("niveau", 1.0)
	if b < 0:
		P.gagne_argent(PRIME_LIEU)
		P.butin(libre(Lieux.centre(id) + Vector2(0, 260)), "caisse")
		var neuf := connait(id)
		P.banniere.emit(Lieux.ENDROITS[id].nom, "%s : +%d pièces et une caisse" % ["Première visite" if neuf else "Endroit trouvé", roundi((PRIME_LIEU + PRIME_NEUF * int(neuf)) * P.m.gain)])
	elif b == k.ia:
		connait("ia")
		P.banniere.emit("La porte de l'IA", "C'était donc cette route…")
	else:
		P.banniere.emit("Un cul-de-sac", "L'IA n'est pas ici. Mais quelqu'un a laissé des caisses.")
		for x in [-60, 60]: P.butin(k.portes[c] + Vector2(x, 230), "caisse")


## Les stations-service réparent tout le convoi, jusqu'à ce que la réserve soit vide.
func _soigne(dt: float) -> void:
	for id in reserve:
		var pres := P.cab.p.distance_to(Lieux.centre(id) + Vector2(0, 60)) < 330.0
		if not pres:
			reserve[id] = minf(1.0, reserve[id] + dt / 120.0)
			continue
		if reserve[id] <= 0.0 or P.cab.mort: continue
		var soin := false
		for s in P.segments():
			if s.hp >= s.maxi and s.ko <= 0.0: continue
			soin = true
			s.hp = minf(s.maxi, s.hp + s.maxi * 0.25 * dt)
			s.ko = maxf(0.0, s.ko - dt * 3.0)
		if not soin: continue
		reserve[id] -= dt * 0.2
		if randf() < dt * 5.0: P.texte(P.cab.p + Outil.hasard(20), "+", "9ff0a8", 26, 0.9)


# ---------------- renseignements ----------------
func compte() -> int:
	return points.reduce(func(a, q): return a + int(q.fait), 0)


func zone() -> Vector3:
	if etat != EN_COURS: return Vector3.ZERO
	var g: String = Lieux.TOUS[active].genre
	if not ZONE.has(g): return Vector3.ZERO
	var c: Vector2 = Lieux.centre(Lieux.TOUS[active].ou) + {"antenne": Vector2(0, 60), "cobayes": Vector2(0, 40), "escorte": Vector2(0, 330), "batterie": Vector2(0, 170)}[g]
	return Vector3(c.x, c.y, ZONE[g])


func en_zone(p := Vector2.INF) -> bool:
	var z := zone()
	return z.z > 0.0 and Vector2(z.x, z.y).distance_to(P.cab.p if p == Vector2.INF else p) < z.z


## Les ennemis affluent pendant les missions où il faut tenir la place, et quand on transporte des gens.
func furie() -> float:
	if etat != EN_COURS: return 1.0
	if en_zone(): return {"cobayes": 1.5, "batterie": 1.0}.get(Lieux.TOUS[active].genre, 1.2)
	return 1.0


## Le panneau de mission, en haut de l'écran : [nom, texte, avancement de 0 à 1 (-1 : pas de barre)]
func resume() -> Array:
	if active == "": return ["Survis !", "Explore le désert, et prépare-toi pour le Léviathan.", -1.0]
	var l: Dictionary = Lieux.TOUS[active]
	var qui: String = "Mission " + Lieux.du(l.nom)
	if etat == RATEE: return ["Mission ratée", "Survis ! Tu la reprendras au prochain départ.", -1.0]
	match l.genre:
		"antenne": return [qui, l.but if prog > 0.0 or not trouves.has(l.ou) else l.but + ". Entre dans le cercle", prog / l.n]
		"batterie": return [qui, l.but if not en_zone() else "Reste dans le cercle, ça charge : %d %%" % (100.0 * prog / l.n), prog / l.n]
		"cobayes": return [qui, "%s : %d / %d" % [l.but, prog, l.n], prog / l.n]
		"escorte": return [qui, "%s : %d passagers à bord" % [l.but, gens], gens / float(l.n)]
		"course": return [qui, "%s : %s" % [l.but, "%d s" % ceili(chrono) if compte() > 0 else "le chrono part au premier"], compte() / float(points.size())]
	return [qui, "%s : %d / %d" % [l.but, compte(), points.size()], compte() / float(points.size())]


## Ce que montrent les flèches et la carte : [endroit, couleur]
func reperes() -> Array:
	var or_ := Color("ffd84a")
	if active == "": return []
	if etat != EN_COURS: return []
	var z := zone()
	if z.z > 0.0: return [] if en_zone() else [[Vector2(z.x, z.y), or_]]
	var l := []
	for q in points:
		if q.fait: continue
		l.append([q.e.p if q.get("e") else q.p, or_])
		if q.k == "porte": break
	return l


## Là où mène le tracé de la carte. Vector2.INF : nulle part.
func but() -> Vector2:
	var bon := Vector2.INF
	for q in reperes():
		if bon == Vector2.INF or q[0].distance_to(P.cab.p) < bon.distance_to(P.cab.p): bon = q[0]
	return bon


func _gene(p: Vector2, r: float) -> bool:
	for i in 8:
		var q := p + Outil.cap(i * PI / 4.0) * r
		if k.falaise(q.x, q.y) > 0.0: return true
	return P.objets(p, 60.0 + rmax).any(func(o: Objet): return o.dur == 2 and o.r > 0.0 and o.p.distance_to(p) < o.r + 45.0)


## L'endroit libre le plus proche de ce point.
func libre(p: Vector2) -> Vector2:
	for i in 90:
		var q := p + Outil.cap(i * 2.4) * i * 9.0
		if not _gene(q, 55.0): return q
	return p


# ---------------- la vie des endroits ----------------
func _ambiance(dt: float) -> void:
	Hub.fume(P, batis, dt)
	var c := Lieux.centre("lac")
	if c.distance_to(P.cab.p) > P.vue_r + 420.0 or randf() > dt * 8.0: return
	P.puff("acide", c + Vector2(randf_range(-200, 200), randf_range(-110, 60)), 12, 1.8, {"z": 4.0, "vz": 22.0, "gr": 9.0, "v": Vector2(14, 0)})
	for e in P.ens:
		if not e.mort and e.p.distance_to(c) < 520.0 and k.sol(e.p.x, e.p.y).y > 2.5: P.elem.ronge(e, 0.6)
