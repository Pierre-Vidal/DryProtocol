class_name Missions
extends RefCounted
## Les missions de l'aventure. Une seule à la fois. Les textes et les places sont dans lieux.gd.

enum {A_FAIRE, EN_COURS, A_RENDRE, FINIE}

const PRIME := 60              # pièces par mission
const PARLE := 215.0           # à cette distance, le personnage te parle
const ZONE := {"antenne": 430.0, "cobayes": 660.0}

var P: Partie
var k: Carte
var etat := {}                 # id -> A_FAIRE, EN_COURS, A_RENDRE, FINIE
var active := ""
var points: Array[Dictionary] = []      # ce qu'il reste à trouver : {p, k : sorte, fait, e : ennemi, o : objet}
var prog := 0.0
var chrono := 0.0
var loin := {}                 # id -> vrai si on s'est éloigné depuis la dernière conversation
var decor := {}                # tuile -> objets des lieux
var tic := 0.0


func _init(partie: Partie) -> void:
	P = partie
	k = P.terrain
	for id in Lieux.TOUS:
		etat[id] = A_FAIRE
		loin[id] = true
		var l: Dictionary = Lieux.TOUS[id]
		var c := Lieux.centre(id)
		for q in l.decor:
			var o := pose(q[0], c + Vector2(q[1], q[2]), q[3] * PI / 2.0, q[4], q[5])
			o.bar = q[0] == "baril"
		for q in l.murs: pose("", c + Vector2(q[0], q[1]), 0.0, q[2], 2)


func pose(id: String, p: Vector2, a: float, r: float, dur: int) -> Objet:
	var o := Objet.new()
	o.id = id
	o.p = p
	o.a = a
	o.r = r
	o.dur = dur
	var c := Vector2i((p / Partie.TUILE).floor())
	if not decor.has(c): decor[c] = []
	decor[c].append(o)
	if P.monde.has(c): P.monde[c].append(o)
	return o


func faites() -> int:
	return etat.values().count(FINIE)


# ---------------- prendre et rendre une mission ----------------
func accepte(id: String) -> void:
	if active != "": _efface(A_FAIRE)
	active = id
	etat[id] = EN_COURS
	prog = 0.0
	P.cab.hp = minf(P.cab.maxi, P.cab.hp + P.cab.maxi * 0.4)      # un coup de main avant de partir
	var l: Dictionary = Lieux.TOUS[id]
	var c := Lieux.centre(id)
	match l.genre:
		"voleurs":
			for v in proches(l.case, l.n): points.append({"k": "garde", "p": k.noeuds[v]})
		"contrat":
			points.append({"k": "garde", "p": k.noeuds[proches(l.case, 3)[-1]]})
		"toles":
			for v in proches(l.case, 3):
				for q in [Vector2(-170, 60), Vector2(190, -50)]: points.append({"k": "objet", "p": libre(k.noeuds[v] + q)})
		"relais":
			for v in proches(l.case, l.n):
				var p := libre(k.noeuds[v] + Vector2(60, -40))
				points.append({"k": "relais", "p": p, "o": pose("relais", p, PI / 2.0, 17.0, 2)})
		"epaves":
			for i in int(l.n):
				var p := c + Lieux.PISTE.get_center() + Vector2(-190 + (i / 2) * 175 + (i % 2) * 60, -72 if i % 2 else 72)
				points.append({"k": "epave", "p": p, "o": pose("epave", p, i * 1.9 + 0.4, 24.0, 1)})
		"course":
			chrono = l.chrono
			for i in int(l.n):
				var u := Outil.cap(PI / 2.0 + (i + 1) * TAU / l.n)
				var m := Carte.coin(l.case) + Vector2(0.5, 0.48) * Carte.CASE
				var r := 1.0
				while r > 0.55 and _gene(m + u * Vector2(690, 600) * r, 130.0): r -= 0.05
				points.append({"k": "porte", "p": m + u * Vector2(690, 600) * r})
	for q in points: q.fait = false


## Oublie ce que la mission avait posé sur la carte.
func _efface(e: int) -> void:
	for q in points:
		if q.get("o"): q.o.mort = q.o.mort or q.k == "epave" or e == A_FAIRE
		if q.get("e"): q.e.mission = false
	points.clear()
	etat[active] = e
	active = ""


func _reussie() -> void:
	etat[active] = A_RENDRE
	P.son.emit("niveau", 1.0)
	if sur_place():
		loin[active] = false
		P.rencontre.emit(active)
	else:
		P.banniere.emit("C'est bon !", "Retourne voir " + Lieux.TOUS[active].nom)


## Mission faite à côté du personnage : pas besoin de revenir le voir.
func sur_place() -> bool:
	return Lieux.TOUS[active].genre in ["antenne", "cobayes", "epaves", "course"]


func rate(pourquoi: String) -> void:
	var id := active
	_efface(A_FAIRE)
	loin[id] = false
	P.banniere.emit(pourquoi, "Éloigne-toi, puis reviens lui parler")
	P.son.emit("panne", 1.0)


## Le personnage donne son wagon. S'il n'y a plus de place dans la file, c'est une caisse d'amélioration.
func recompense() -> void:
	var id := active
	_efface(FINIE)
	P.acquis[id] = true
	P.gagne_argent(PRIME)
	P.cab.hp = minf(P.cab.maxi, P.cab.hp + P.cab.maxi * 0.4)
	if P.rem.size() < Reglages.MAXREM: P.ajoute(id, 2)
	else: P.coffre += 1
	if faites() == etat.size():
		P.gagne_argent(PRIME * 5)
		P.banniere.emit("Tout le désert te connaît", "Les huit missions sont finies : +%d pièces" % roundi(PRIME * 5 * P.m.gain))
	else:
		P.banniere.emit(Reglages.REM[id].nom, "Le wagon rejoint ton convoi")


# ---------------- à chaque pas ----------------
func maj(dt: float) -> void:
	_ambiance(dt)
	if P.mode != "jeu" or P.fin: return
	for id in etat:
		var d := P.cab.p.distance_to(Lieux.place(id))
		if d > 480.0: loin[id] = true
		if d < PARLE and loin[id] and etat[id] in [A_FAIRE, A_RENDRE]:
			loin[id] = false
			P.rencontre.emit(id)
			return
	if active == "" or etat[active] != EN_COURS: return
	var l: Dictionary = Lieux.TOUS[active]
	match l.genre:
		"antenne":
			prog = maxf(0.0, prog + (dt if en_zone() else -dt * 0.5))
			if prog >= l.n: _reussie()
			return
		"cobayes":
			if prog >= l.n: _reussie()
			return
		"course":
			chrono -= dt
			if chrono <= 0.0:
				rate("Trop lent !")
				return
	for q in points:
		if q.fait: continue
		match q.k:
			"garde": _garde(q)
			"epave": q.fait = q.o.mort
			"objet":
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
	if active == "" or etat[active] != EN_COURS: return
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


## La trace vient de se refermer : combien de relais dedans ?
func encercle(pts: PackedVector2Array) -> int:
	var n := 0
	for q in points:
		if q.k == "relais" and not q.fait and Outil.dans_poly(pts, q.p):
			q.fait = true
			n += 1
			P.anneau(q.p, 20, 220, 0.8, "58f0e2")
			for i in 5: _eclair(q.p, 52.0, 70.0)
			P.texte(q.p, "Relais allumé !", "58f0e2", 28, 1.6)
			P.son.emit("tesla", 1.0)
	return n


# ---------------- renseignements ----------------
func compte() -> int:
	return points.reduce(func(a, q): return a + int(q.fait), 0)


func zone() -> Vector3:
	if active == "" or etat[active] != EN_COURS: return Vector3.ZERO
	var g: String = Lieux.TOUS[active].genre
	if not ZONE.has(g): return Vector3.ZERO
	var c := Lieux.centre(active) + (Vector2(330, 170) if g == "antenne" else Vector2(0, 40))
	return Vector3(c.x, c.y, ZONE[g])


func en_zone(p := Vector2.INF) -> bool:
	var z := zone()
	return z.z > 0.0 and Vector2(z.x, z.y).distance_to(P.cab.p if p == Vector2.INF else p) < z.z


## Les ennemis affluent pendant les missions où il faut tenir la place.
func furie() -> float:
	if not en_zone(): return 1.0
	return 1.4 if Lieux.TOUS[active].genre == "cobayes" else 1.2


## Le petit panneau de mission : [nom, texte, avancement de 0 à 1 (-1 : pas de barre)]
func resume() -> Array:
	if active == "":
		return ["Aventure", "Tout le monde est servi. Le désert est à toi !" if faites() == etat.size() else "Suis la flèche : quelqu'un a besoin de toi", -1.0]
	var l: Dictionary = Lieux.TOUS[active]
	if etat[active] == A_RENDRE: return [l.nom, "Retourne voir " + l.nom, 1.0]
	match l.genre:
		"antenne": return [l.nom, l.but + ("" if en_zone() else ". Reviens dans le cercle !"), prog / l.n]
		"cobayes": return [l.nom, "%s : %d / %d" % [l.but, prog, l.n], prog / l.n]
		"course": return [l.nom, "%s : %d s" % [l.but, ceili(chrono)], compte() / float(points.size())]
	return [l.nom, "%s : %d / %d" % [l.but, compte(), points.size()], compte() / float(points.size())]


## Ce que montrent les flèches et la carte : [endroit, couleur]
func reperes() -> Array:
	var or_ := Color("ffd84a")
	if active == "":
		var bon := ""
		for id in etat:
			if etat[id] == A_FAIRE and (bon == "" or _trajet(id) < _trajet(bon)): bon = id
		return [[Lieux.place(bon), Color("4fe0d4")]] if bon != "" else []
	if etat[active] == A_RENDRE: return [[Lieux.place(active), Color("4fe0d4")]]
	var z := zone()
	if z.z > 0.0: return [] if en_zone() else [[Vector2(z.x, z.y), or_]]
	var l := []
	for q in points:
		if q.fait: continue
		l.append([q.e.p if q.get("e") else q.p, or_])
		if q.k == "porte": break
	return l


func _trajet(id: String) -> float:
	var c: Vector2i = Lieux.TOUS[id].case
	return k.loin_de(P.ici, c) * 10000.0 + P.cab.p.distance_to(Lieux.place(id))


## Les cases sans lieu les plus vite atteintes en partant de celle-ci.
func proches(c: Vector2i, n: int) -> Array:
	var l := []
	for v in k.noeuds:
		if v != c and v != Carte.DEPART and Lieux.dans(v) == "": l.append(v)
	l.sort_custom(func(a, b): return [k.loin_de(a, c), a.x, a.y] < [k.loin_de(b, c), b.x, b.y])
	return l.slice(0, n)


func _gene(p: Vector2, r: float) -> bool:
	for i in 8:
		var q := p + Outil.cap(i * PI / 4.0) * r
		if k.falaise(q.x, q.y) > 0.0: return true
	return P.objets(p, 60.0).any(func(o: Objet): return o.dur == 2 and o.r > 0.0 and o.p.distance_to(p) < o.r + 45.0)


## L'endroit libre le plus proche de ce point.
func libre(p: Vector2) -> Vector2:
	for i in 60:
		var q := p + Outil.cap(i * 2.4) * i * 9.0
		if not _gene(q, 55.0): return q
	return p


# ---------------- la vie des lieux ----------------
func _eclair(p: Vector2, z: float, r: float) -> void:
	var a := Vector3(p.x, p.y, z)
	var b := p + Outil.hasard(r)
	P.arcs.append({"pts": [a, Vector3(b.x, b.y, z + randf_range(-20, 20))], "t": 0.12})


func _ambiance(dt: float) -> void:
	tic -= dt
	if tic > 0.0: return
	tic = 0.1
	for id in etat:
		var c := Lieux.centre(id)
		if c.distance_to(P.cab.p) > P.vue_r + 420.0: continue
		match id:
			"azo":
				P.puff("givre", c + Vector2([-24, 24].pick_random(), -28), 13, 1.6, {"z": 84.0, "vz": 22.0, "gr": 8.0, "v": Vector2(18, 0)})
				P.puff("givre", c + Vector2([-50, 50].pick_random(), randf_range(-10, 40)), 9, 1.0, {"z": 12.0, "gr": 6.0})
			"gaz":
				for y in [178.0, 285.0]: P.puff("vio", c + Vector2(-450, y) + Outil.hasard(10), 13, 1.8, {"z": 10.0, "vz": 8.0, "gr": 12.0, "v": Vector2(-50, 0)})
			"fla":
				if randf() < 0.4: P.puff("fum", c + Vector2(169, 0), 12, 2.0, {"z": 88.0, "vz": 26.0, "gr": 9.0, "v": Vector2(20, 0)})
			"bar":
				P.puff("fum", c + Vector2(-171, 0), 15, 2.4, {"z": 90.0, "vz": 28.0, "gr": 12.0, "v": Vector2(20, 0)})
				P.puff("feu", c + Vector2(-175, [-32, 32].pick_random()), 9, 0.5, {"z": 106.0, "vz": 36.0, "gr": 5.0, "a": 1.0})
			"aci":
				P.puff("acide", c + Vector2(randf_range(-40, 40), randf_range(-50, 50)), 11, 1.6, {"z": 46.0, "vz": 24.0, "gr": 8.0, "v": Vector2(14, 0)})
				for e in P.ens:
					if not e.mort and e.p.distance_to(c) < 420.0 and k.sol(e.p.x, e.p.y).y > 2.5: P.elem.ronge(e, 0.5)
			"sci":
				P.puff("feu", c + Vector2(0, 96), 8, 0.5, {"z": 8.0, "vz": 30.0, "gr": 4.0, "a": 1.0})
			"tes":
				if etat.tes == FINIE or randf() < 0.35: _eclair(c, 190.0, 46.0)
