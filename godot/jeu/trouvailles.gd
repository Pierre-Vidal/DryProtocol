class_name Trouvailles
extends RefCounted
## Les petites choses à découvrir dans le grand désert, tirées au sort à chaque départ. On entre dans le cercle, et il se passe quelque chose.

## Pour en ajouter une : une ligne ici, puis ce qu'elle fait dans _ouvre.
##   n : combien il y en a dans le désert      temps : secondes à rester dans le cercle
##   decor : [modèle, x, y, cap en degrés, taille] autour du cercle
const SORTES := {
	"cache": {"nom": "Cache de pillards", "avis": "Deux caisses… et ils les gardent !", "icone": "X", "n": 4, "temps": 0.5, "decor": [["tente", -150, -95, 25, 1.7], ["tente", 150, -95, 335, 1.7], ["etendard", -70, -135, 0, 1.6], ["etendard", 70, -135, 0, 1.6], ["mirador", 0, -190, 0, 1.7], ["baril", 190, 20, 0, 1.0]]},
	"citerne": {"nom": "Une vieille citerne", "avis": "Encore de l'eau dedans. Tout le convoi est réparé", "icone": "+", "n": 3, "temps": 0.8, "decor": [["chateau_d_eau", 0, -130, 0, 2.2], ["cactus", -130, -60, 0, 1.6], ["cactus", 125, -80, 40, 1.4], ["os", 150, 40, 200, 1.4]]},
	"radio": {"nom": "Une vieille radio", "avis": "", "icone": "O", "n": 3, "temps": 0.8, "decor": [["antenne", 0, -135, 0, 1.8], ["epave", -140, -40, 60, 1.0], ["petit_immeuble", 170, -150, 0, 1.4]]},
	"convoi": {"nom": "Un convoi abandonné", "avis": "Un de ses wagons roule encore", "icone": "W", "n": 3, "temps": 0.8, "decor": [["bus", -150, -90, 20, 1.6], ["bus", 150, -110, 340, 1.6], ["epave", 0, -150, 80, 1.4], ["pneus", -160, 50, 0, 1.4], ["gravats", 170, 40, 0, 1.2]]},
	"autel": {"nom": "L'autel des os", "avis": "Tes armes frappent bien plus fort. Les pillards aussi", "avant": "Arrête-toi au milieu : tes armes seront plus fortes, mais les ennemis aussi", "icone": "Y", "n": 2, "temps": 1.8, "decor": [["os", -130, -40, 60, 2.0], ["os", 130, -40, 300, 2.0], ["feu_de_camp", 0, -115, 0, 1.8], ["etendard", -75, -105, 0, 2.0], ["etendard", 75, -105, 0, 2.0]]},
	"tresor": {"nom": "Un coffre enterré", "avis": "", "icone": "T", "n": 3, "temps": 0.5, "decor": [["arbre", -120, -70, 0, 1.6], ["roc3", 130, -80, 0, 1.0], ["os", 70, 90, 120, 1.4]]},
}
const RAYON := 105.0
const PIECES := 80             # dans un coffre enterré

var M: Missions
var liste: Array[Dictionary] = []        # {id, p, fait, t : temps passé dans le cercle, vu}


func _init(missions: Missions) -> void:
	M = missions
	var k := M.k
	var al := RandomNumberGenerator.new()
	al.seed = k.graine + 77
	var cases := []
	for x in Carte.COLS:
		for y in Carte.LIGNES:
			var c := Vector2i(x, y)
			if not k.lieux.has(c) and not k.portes.has(c): cases.append(c)
	for i in range(cases.size() - 1, 0, -1):
		var j := al.randi() % (i + 1)
		var c = cases[i]
		cases[i] = cases[j]
		cases[j] = c
	for id in SORTES:
		for i in SORTES[id].n:
			while not cases.is_empty():
				var p := _place(k, cases.pop_back(), al)
				if p == Vector2.INF: continue
				liste.append({"id": id, "p": p, "fait": false, "t": 0.0, "vu": false})
				for q in SORTES[id].decor: M._batit(q[0], p + Vector2(q[1], q[2]), q[3], q[4])
				break


## Un coin libre dans cette case : pas dans la roche, pas sur la route, mais près d'un chemin.
func _place(k: Carte, c: Vector2i, al: RandomNumberGenerator) -> Vector2:
	for essai in 30:
		var p: Vector2 = k.noeuds[c] + Outil.cap(al.randf() * TAU) * al.randf_range(180.0, 620.0)
		if k._goudron(p).x < 250.0: continue
		var bon := k.falaise(p.x, p.y) == 0.0
		for i in 10:
			var q := p + Outil.cap(i * TAU / 10.0) * 250.0
			bon = bon and k.falaise(q.x, q.y) == 0.0
		if bon: return p
	return Vector2.INF


## Distance à la plus proche (le décor au hasard ne pousse pas dessus).
func ecart(p: Vector2) -> float:
	return liste.reduce(func(a, q): return minf(a, q.p.distance_to(p)), INF)


func maj(dt: float) -> void:
	var P := M.P
	for q in liste:
		if q.fait: continue
		var d: float = q.p.distance_to(P.cab.p)
		if d < 560.0 and not q.vu:
			q.vu = true
			var avant: String = SORTES[q.id].get("avant", "")
			if avant != "": P.banniere.emit(SORTES[q.id].nom, avant)
			elif q.id == "cache": _gardes(q)
		q.t = q.t + dt if d < RAYON else maxf(0.0, q.t - dt * 2.0)
		if q.t >= SORTES[q.id].temps:
			q.fait = true
			_ouvre(q)


func _gardes(q: Dictionary) -> void:
	for i in 6: M.P.hostiles.cree("moto" if i % 3 else "jeep", M.libre(q.p + Outil.cap(i * TAU / 6.0) * 150.0))


func _ouvre(q: Dictionary) -> void:
	var P := M.P
	var s: Dictionary = SORTES[q.id]
	var avis: String = s.avis
	match q.id:
		"cache":
			for x in [-45, 45]: P.butin(q.p + Vector2(x, -10), "caisse")
		"citerne":
			for w in P.segments():
				w.hp = w.maxi
				w.ko = 0.0
			P.cab.hp = P.cab.maxi
		"radio": avis = _ecoute(q.p)
		"convoi":
			var l := Choix.remorques(P).filter(func(i): return not P.rem.any(func(w): return w.id == i))
			if l.is_empty() or P.rem.size() >= Reglages.MAXREM: P.butin(q.p, "caisse")
			else:
				var id: String = l.pick_random()
				P.ajoute(id, 2)
				avis = "Ton convoi gagne : " + Reglages.REM[id].nom
		"autel":
			P.m.dmg += 0.3
			P.pacte += 0.25
			P.secoue(10)
		"tresor":
			P.gagne_argent(PIECES)
			avis = "+%d pièces" % roundi(PIECES * P.m.gain)
	P.anneau(q.p, 20, 190, 0.7, "ffd84a")
	P.etincelles(q.p, 24)
	P.son.emit("niveau", 1.0)
	var neuf := M.connait(q.id)
	P.banniere.emit(s.nom, ("Première fois : +%d pièces. " % roundi(Missions.PRIME_NEUF * P.m.gain) if neuf else "") + avis)


## La radio : elle montre les alentours, et parle d'un endroit qu'on n'a pas encore trouvé.
func _ecoute(p: Vector2) -> String:
	var P := M.P
	const L := Carte.CASE / Carte.SUB
	for x in Carte.COLS * Carte.SUB:
		for y in Carte.LIGNES * Carte.SUB:
			if (Carte.ORIGINE + (Vector2(x, y) + Vector2(0.5, 0.5)) * L).distance_to(p) < Carte.CASE * 1.7: P.brume[Vector2i(x, y)] = true
	var loin := Lieux.ENDROITS.keys().filter(func(id): return not M.trouves.has(id) and not P.brume.has(Carte.sous_case(Lieux.centre(id))))
	if loin.is_empty(): return "Plus que du bruit. Tu as tout entendu"
	loin.sort_custom(func(a, b): return Lieux.centre(a).distance_to(p) < Lieux.centre(b).distance_to(p))
	var c := Lieux.centre(loin[0])
	for x in range(-1, 2):
		for y in range(-1, 2): P.brume[Carte.sous_case(c) + Vector2i(x, y)] = true
	return "« … il y a de la lumière en %s, je répète, en %s… »" % [Carte.nom(Carte.case_de(c)), Carte.nom(Carte.case_de(c))]
