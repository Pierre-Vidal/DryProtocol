class_name Ennemis
extends RefCounted
## Vagues, conduite des ennemis, contacts, et le Léviathan.

const FOULE := 70             # jamais plus d'ennemis à la fois, pour que le jeu reste fluide
const POIDS := {"cab": 6.0, "rem": 3.5, "boss": 60.0}

var P: Partie
var evt := 0
var spawn := 1.5
var vague := 60.0              # aventure : quand vient la prochaine grosse attaque
var num := 0
var chemin: Chemin
var boss_t: float = Reglages.TBOSS        # aventure : quand arrive le prochain Léviathan
var gronde := false            # on a déjà senti le sol trembler
var campe := 0.0               # depuis combien de temps le camion tourne en rond au même endroit
var places := PackedVector2Array()       # où il était ces dernières secondes
var place_t := 0.0
var oppose := Vector2.INF      # quand il tourne en rond : l'autre côté de son cercle
var arti_t := 0.0              # aventure : quand peut venir le prochain artilleur
var degages := 0               # combien de fois un ennemi a dû se dégager d'un mur (pour les essais)
var perdu := 0.0               # depuis combien de temps le Léviathan nous a perdus de vue


func _init(partie: Partie) -> void:
	P = partie
	if P.aventure: chemin = Chemin.new(P, (P.terrain as Carte).pose)


func cree(id: String, p: Vector2) -> Engin:
	var d: Dictionary = Reglages.ENN[id]
	var k := P.durete()
	var e := Engin.new()
	e.id = id
	e.p = p
	e.a = (P.cab.p - p).angle()
	e.v = d.v * 0.8
	e.vm = d.v * randf_range(0.93, 1.07)
	e.hp = d.hp * k
	e.maxi = e.hp
	e.r = d.r
	e.deg = d.d * P.force()
	e.xp = d.xp
	e.turn = d.turn
	e.tir = randf_range(1, 2.4)
	e.cote = [-1.0, 1.0].pick_random()
	e.ph = randf() * TAU
	e.masse = {"moto": 0.7, "brute": 4.0, "elite": 8.0, "mort": 1.5, "artil": 3.0}.get(id, 1.0)
	e.em = randf() * 20.0
	e.ass = randf_range(1.5, 5)
	e.pen = randf() < 0.5
	e.la = p
	e.la_t = randf() * 0.5
	P.ens.append(e)
	return e


func bord(devant := 0.65) -> Vector2:
	var p := P.cab.p
	for i in 24:
		var a := P.cab.a + randf_range(-1.2, 1.2) if randf() < devant else randf() * TAU
		p = P.cab.p + Outil.cap(a) * (P.vue_r + randf_range(50, 130))
		if chemin == null: break
		# un endroit d'où l'on peut vraiment venir, sans trop long détour
		if chemin.loin(p) < P.cab.p.distance_to(p) * (1.7 if i < 14 else 4.0): break
	return p


# ---------------- vagues ----------------
func _evenement(i: int) -> void:
	match i:
		0:
			P.banniere.emit("Prends la route", "Boucle ta trace autour d’eux pour les broyer")
		1:
			P.banniere.emit("La meute", "Des motards par tous les côtés")
			for q in 14:
				if P.ens.size() < FOULE: cree("moto", P.cab.p + Outil.cap(q * TAU / 14.0) * (P.vue_r + 60))
		2:
			P.banniere.emit("Porte-crânes", "Abats-le : il transporte une caisse d’amélioration")
			cree("elite", bord())
			P.son.emit("klaxon", 1.0)
		3:
			P.banniere.emit("Tempête de sable", "")
			P.tempete = 28.0
		4:
			P.banniere.emit("Kamikazes", "Fais-les sauter avant le contact")
			for q in 9:
				if P.ens.size() < FOULE: cree("kami", bord(0.8))
		5:
			P.banniere.emit("Le sol tremble…", "")
			P.secoue(9)
			P.son.emit("klaxon", 1.0)
		6:
			cree_boss()


func _vagues(dt: float) -> void:
	if P.fin or P.hub or P.mode != "jeu":
		return
	if P.aventure:
		_patrouilles(dt)
		_artilleurs()
		return
	var tc := P.t - P.cyc0
	const QUAND := [2, 60, 115, 155, 195, 232, 240]
	while evt < QUAND.size() and tc >= QUAND[evt]:
		evt += 1
		_evenement(evt - 1)
	spawn -= dt
	var t := maxf(tc, 130) if P.cycle else tc
	var b := not P.boss.is_empty()
	if spawn > 0.0 or P.ens.size() >= (13.0 if b else 6 + t * 0.17 + P.cycle * 8):
		return
	spawn = 1.5 if b else 1.0 / (0.6 + t / 75.0)
	var poids := {"moto": 10.0, "jeep": 5 + t / 40.0 if t > 14 else 0.0, "kami": 3.0 if t > 48 else 0.0, "brute": 2.0 if t > 75 and not b else 0.0, "mort": 2.4 if t > 95 else 0.0, "artil": 1.2 if t > 130 else 0.0}
	var id := _tire(poids)
	var p := bord()
	for i in (1 + int(randf() * (2 + t / 90.0)) if id == "moto" else 1):
		cree(id, p + Vector2(i * 34, randf_range(-30, 30)))


## Aventure : des bandes arrivent sans arrêt, plus nombreuses et plus dures avec le temps, et loin du départ. Toutes les minutes environ, une grosse attaque. Et de temps en temps, le Léviathan.
func _patrouilles(dt: float) -> void:
	_guette(dt)
	var la := not P.boss.is_empty()
	for e in P.ens:            # ceux qu'on a semés abandonnent
		if not e.lourd and e.p.distance_to(P.cab.p) > P.vue_r + 700.0: e.mort = true
	spawn -= dt
	var g := P.danger()
	if P.t > vague and not la and not gronde:
		vague = P.t + maxf(30.0, 60.0 - g * 1.5)
		_evenement([1, 4, 2, 3][num % 4])
		if num >= 4: for i in num / 4: cree("elite", bord())
		num += 1
	if P.cab.p.distance_to((P.terrain as Carte).pose) < 620.0: return      # devant la porte du hub, on est tranquille
	var plein := mini(FOULE, int((mini(22, 6 + int(P.t / 7.0)) + g * 1.6) * P.missions.furie() * P.foule()))
	if la: plein = plein / 2 + P.boss.segs.size()
	if spawn > 0.0 or P.ens.size() >= plein: return
	spawn = randf_range(0.7, 1.4) / (1.0 + g * 0.06) / P.missions.furie() / P.foule() * (1.8 if la else 1.0)
	var id := _tire({"moto": 10.0, "jeep": 5.0 if P.t > 20 or g > 0 else 0.0, "kami": 3.0 if g >= 1 else 0.0, "brute": 2.0 if g >= 3 else 0.0, "mort": 2.0 if g >= 4 else 0.0, "elite": 0.4 if g >= 6 else 0.0})
	var p := bord(0.5)
	for i in (randi_range(2, 4) + g / 5 if id == "moto" else 1 + randi() % 2 if id == "jeep" or id == "kami" else 1):
		cree(id, p + Vector2(i * 34, randf_range(-30, 30)))


## Le Léviathan arrive avec le temps. Trente secondes avant, le sol tremble.
func _guette(_dt: float) -> void:
	if not P.boss.is_empty(): return
	if not gronde and P.t > boss_t - 30.0:
		gronde = true
		P.banniere.emit("Le sol tremble…", "Le Léviathan arrive dans 30 secondes")
		P.secoue(9)
		P.son.emit("klaxon", 1.0)
	if P.t > boss_t: cree_boss()


## Après sa défaite, un autre se prépare.
func repose() -> void:
	boss_t = P.t + Reglages.BOSS_PAUSE
	gronde = false
	vague = P.t + 25.0
	spawn = 6.0


# ---------------- contre ceux qui campent ----------------
## Le camion tourne-t-il en rond au même endroit ? Tenir une place pour une mission ne compte pas.
func _surveille(dt: float) -> void:
	place_t -= dt
	if place_t > 0.0: return
	place_t = 0.5
	places.append(P.cab.p)
	if places.size() > 28: places.remove_at(0)
	oppose = _autre_cote()
	var m := Vector2.ZERO
	for p in places: m += p / places.size()
	var R := 0.0
	for p in places: R = maxf(R, p.distance_to(m))
	if places.size() < 28 or R > 470.0 or not P.boss.is_empty() or (P.missions and P.missions.en_zone()): campe = maxf(0.0, campe - 1.0)
	else:
		if campe == 0.0 and P.aventure: P.banniere.emit("Ils t'ont repéré", "Ne tourne pas en rond : les artilleurs arrivent")
		campe = minf(8.0, campe + 0.5)


## Le camion repasse par le même endroit : voilà l'autre côté de sa boucle.
func _autre_cote() -> Vector2:
	var n := P.path.size()
	for q in range(90, n - 1, 4):
		if P.path[n - 1 - q].distance_squared_to(P.cab.p) < 8100.0: return P.path[n - 1 - q / 2]
	return Vector2.INF


## Ils restent loin et tirent par-dessus les falaises. Bien plus nombreux quand on campe.
func _artilleurs() -> void:
	if P.t < (45.0 if campe > 0.0 else 90.0) or P.t < arti_t or P.cab.p.distance_to((P.terrain as Carte).pose) < 620.0: return
	var n := P.ens.filter(func(e): return e.id == "artil").size()
	if n >= mini(3, 1 + P.danger() / 12) + (2 if campe > 0.0 else 0): return
	arti_t = P.t + (5.0 if campe > 0.0 else randf_range(18.0, 28.0))
	cree("artil", bord(0.4))


## Là où sera le camion dans T secondes, s'il continue de tourner pareil.
func ou_sera(T: float) -> Vector2:
	var p := P.cab.p
	var a := P.cab.a
	for i in 8:
		a += P.cab.vr * T / 8.0
		p += Outil.cap(a) * P.cab.v * T / 8.0
	return p


static func _tire(poids: Dictionary) -> String:
	var q: float = randf() * poids.values().reduce(func(a, b): return a + b, 0.0)
	for id in poids:
		q -= poids[id]
		if q <= 0.0:
			return id
	return poids.keys()[0]


func tir(p: Vector2, a: float, v: float, d: float, r := 5.0, vie := 2.6, feu := false) -> void:
	P.eb.append({"p": p, "v": Outil.cap(a) * v, "d": d * P.force(), "r": r, "vie": vie, "feu": feu})


## de : d'où part l'obus, pour le voir voler.
func mortier(p: Vector2, r: float, d: float, delai := 1.2, de := Vector2.INF) -> void:
	P.tele.append({"p": p, "r": r, "d": d * P.force(), "t": 0.0, "m": delai, "de": de})


# ---------------- boucle ----------------
func maj(dt: float) -> void:
	if P.mode == "jeu" and P.hub == null: _surveille(dt)
	if chemin: chemin.maj(P.cab.p, oppose)
	_vagues(dt)
	for e in P.ens.duplicate():
		if not e.mort and not e.lourd:
			_conduit(e, dt)
	if not P.boss.is_empty() and not P.boss.head.mort:
		_boss(dt)
	if P.m.dust > 0.0:
		P.pous_t -= dt
		if P.pous_t <= 0.0:
			P.pous_t = 0.2
			var n := P.path.size()
			var q := 8
			while q < P.longueur() / P.PAS + 70 and q < n:
				var p := P.path[n - 1 - q]
				if q % 3 == 0:
					P.puff("tox", p, 9, 1, {"gr": 8.0, "a": 0.3, "v": Vector2(P.VENT.x * 0.5, 0)})
				for e in P.ens.duplicate():
					if not e.mort and e.pou_t != P.rt and e.p.distance_to(p) < 34.0 + e.r:
						e.pou_t = P.rt
						e.lent = 0.5
						P.blesse(e, P.m.dust * 0.2, "pou", {"tic": 1})
				q += 7
	P.ens = P.ens.filter(func(e: Engin): return not e.mort)
	_separe()


func _separe() -> void:
	var ranges := {}               # par carrés de 90 : on ne regarde que les voisins
	for e in P.ens:
		if e.lourd: continue
		var c := Vector2i(floori(e.p.x / 90.0), floori(e.p.y / 90.0))
		for v: Vector2i in VOISINS:
			for o: Engin in ranges.get(c + v, []):
				_pousse(e, o)
		if ranges.has(c): ranges[c].append(e)
		else: ranges[c] = [e]


const VOISINS := [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 1), Vector2i(-1, 1), Vector2i(1, -1), Vector2i(-1, -1)]


func _pousse(e: Engin, o: Engin) -> void:
	var d := o.p - e.p
	var R := (e.r + o.r) * 1.05
	if d.length_squared() < R * R:
		var q := maxf(1.0, d.length())
		var part := o.masse / (o.masse + e.masse)
		e.p -= d / q * (R - q) * part
		o.p += d / q * (R - q) * (1 - part)


func _conduit(e: Engin, dt: float) -> void:
	var c := P.cab
	var D := e.p.distance_to(c.p)
	var lent := (0.55 if e.lent > 0.0 else 1.0) * (0.7 if P.eff.lent and D < 260.0 else 1.0)
	e.fl -= dt
	e.cd -= dt
	e.fuite -= dt
	e.lent -= dt
	e.tir -= dt
	e.ph += dt
	if P.elem.etats(e, dt):
		return
	if e.glis > 0.0 and e.glace <= 0.0:
		P.elem.glisse(e, dt)
		if not e.mort:
			_contact(e)
			if P.physique: _heurte(e)
		return
	if e.glace > 0.0:
		e.v *= 1.0 - minf(1.0, 7 * dt)
	elif e.stun > 0.0:
		e.stun -= dt
		e.v *= 1.0 - 3 * dt
	elif e.rail > 0.0:
		_degage(e, lent, dt)
		_contact(e)
		return
	else:
		_pilote(e, D, lent, dt)
	e.p += (e.dir() * e.v + e.k) * dt
	e.k *= 1.0 - minf(1.0, 5 * dt)
	if P.terrain.murs:
		var paroi := P.terrain.repousse(e)
		if paroi != Vector2.ZERO: e.touche = true
		if paroi != Vector2.ZERO and e.dir().dot(paroi) < 0.0:      # il longe la paroi
			var but := e.via if e.via != Vector2.INF else P.cab.p
			var sens := 1.0 if paroi.orthogonal().dot(but - e.p) < 0.0 else -1.0      # du côté où il veut aller
			e.a = Outil.tourne(e.a, paroi.angle() + PI / 2.0 * sens, 6.0 * dt)
			e.v *= 1.0 - minf(1.0, 1.5 * dt)
			e.ch = 0.0
			e.pense = 0.0
	var large := minf(e.r * 0.8, 18.0)      # jamais plus large que le camion : là où il passe, eux aussi
	for o: Objet in P.durs_ici(e.p):
		if o.mort: continue
		var q := o.p.distance_to(e.p)
		if q >= o.r + large: continue
		if o.bar:
			P.baril(o)
		elif o.dur == 1:
			P.casse(o)
			if e.masse < 3.0: e.v *= 0.55
		else:
			e.touche = true
			e.p += (e.p - o.p) / maxf(q, 1.0) * (o.r + large - q)
			e.v *= 1.0 - 2 * dt
	e.la_t -= dt
	if e.la_t <= 0.0:              # il pousse contre un mur sans avancer : il reprend le chemin du camion
		if e.touche and e.v > 50.0 and e.p.distance_to(e.la) < 0.5 * e.v * 0.3:
			e.coups = mini(e.coups + 1, 5)      # de plus en plus longtemps, s'il recommence
			e.rail = 0.8 * e.coups
			degages += 1
		elif not e.touche: e.coups = 0
		e.la_t = 0.5
		e.la = e.p
		e.touche = false
	if D > P.vue_r + 420.0:
		e.p = bord(0.8)
		e.trace = Vector2.INF
		e.huile = Vector2.INF
	_contact(e)
	if P.physique:
		_heurte(e)


## Coincé, il suit pendant un instant le chemin du camion, case par case, sans que rien ne l'arrête.
func _degage(e: Engin, lent: float, dt: float) -> void:
	e.rail -= dt
	e.touche = false
	e.la = Vector2.INF
	e.k = Vector2.ZERO
	var q := chemin.pas_suivant(e.p) if chemin else e.p + (P.cab.p - e.p).normalized() * 60.0
	if q == Vector2.INF:           # enfermé : il revient par ailleurs dès qu'on ne le voit plus
		e.rail = 0.0
		if e.p.distance_to(P.cam) > P.vue_r * 0.85: e.p = bord(0.5)
		return
	e.a = Outil.tourne(e.a, (q - e.p).angle(), 9.0 * dt)
	e.v = lerpf(e.v, e.vm * 0.85 * lent, minf(1.0, 5.0 * dt))
	e.p += (q - e.p).limit_length(e.v * dt)


## Regarde où passer : tout droit si la voie est libre, sinon par le chemin qui contourne les falaises.
func _oriente(e: Engin, but: Vector2) -> void:
	e.pense = randf_range(0.10, 0.17) * (2.0 if e.p.distance_to(P.cam) > P.vue_r + 60.0 else 1.0)
	e.via = Vector2.INF
	e.voit = true
	if chemin:
		e.voit = chemin.voit(e.p, P.cab.p)
		if e.pen and oppose != Vector2.INF and not e.voit:      # la moitié d'entre eux fait le tour dans l'autre sens
			if e.p.distance_to(oppose) < 170.0: e.pen = false
			else: e.via = chemin.etape(e.p, 1)
		elif not chemin.voit(e.p, but):
			e.via = P.cab.p if e.voit and e.fuite <= 0.0 else chemin.etape(e.p)
		if e.via != Vector2.INF:
			e.devie = 0.0
			return
	if e.via != Vector2.INF: but = e.via
	# un rocher ou une paroi juste devant ? on prend l'angle libre le plus proche
	var L := minf(e.r + 45.0 + e.v * 0.4, e.p.distance_to(but))
	var a := (but - e.p).angle()
	var gene: Array[Objet] = []    # dans le désert, la grille connaît déjà les bâtiments
	if chemin == null: gene = P.objets(e.p, L + 60.0).filter(func(o: Objet): return o.dur == 2 and o.r > 0.0)
	var c := signf(e.devie) if e.devie != 0.0 else e.cote
	e.devie = 0.0
	for q in [0.0, 0.4, -0.4, 0.8, -0.8, 1.3, -1.3]:
		if _libre(e, e.p + Outil.cap(a + q * c) * L, gene):
			e.devie = q * c
			return


func _libre(e: Engin, p: Vector2, gene: Array[Objet]) -> bool:
	if chemin and not chemin.voit(e.p, p): return false
	for o in gene:
		var R := o.r + e.r * 0.8 + 6.0
		if o.p.distance_squared_to(Geometry2D.get_closest_point_to_segment(o.p, e.p, p)) < R * R: return false
	return true


func _pilote(e: Engin, D: float, lent: float, dt: float) -> void:
	var c := P.cab
	var vm := e.vm
	var but := c.p
	match e.id:
		"jeep", "mort":
			var j := e.id == "jeep"
			var w := (190.0 if j else 320.0) + sin(e.ph * 0.7) * 40.0
			but = c.p + c.dir() * (70.0 if j else -60.0) + c.cote_droit() * w * e.cote
			var q := but.distance_to(e.p)
			if q < 120.0:
				but += c.dir() * 200.0
				vm = lerpf(c.v, e.vm, clampf(q / 120.0, 0, 1))
			if P.physique and j:
				var s := _assaut(e, dt)
				if s:
					but = s.p + s.dir() * 40.0
					vm = e.vm * 1.45
			e.ta = Outil.tourne(e.ta, (c.p - e.p).angle(), 5 * dt)
			if e.tir <= 0.0 and D < 430.0 and not c.mort and (e.voit or not j):
				if j:
					e.raf += 1
					var s: Engin = c if randf() < 0.6 else P.segments().pick_random()
					var T := e.p.distance_to(s.p) / 300.0
					e.ta = (s.p + s.dir() * c.v * T * 0.7 - e.p).angle() + randf_range(-0.09, 0.09)
					tir(e.p + Outil.cap(e.ta) * 16.0, e.ta, 300, 4)
					e.tir = 0.13
					if e.raf >= 3:
						e.raf = 0
						e.tir = randf_range(1.8, 2.8)
				else:
					e.tir = randf_range(2.4, 3.4)
					mortier(c.p + c.dir() * c.v * 0.9 + Outil.hasard(50), 62, 10)
					P.puff("fum", e.p, 7, 0.7, {"z": 34.0, "vz": 60.0, "gr": 14.0})
		"artil":                       # il reste loin, s'arrête, et pilonne
			e.ta = Outil.tourne(e.ta, (c.p - e.p).angle(), 2.5 * dt)
			if D < 500.0: but = e.p * 2.0 - c.p
			elif D < 880.0:
				vm = 0.0
				but = e.p + e.dir() * 100.0
			if e.tir <= 0.0 and D > 260.0 and D < 1150.0 and not c.mort: _canonne(e)
		"brute", "elite":
			if e.ch > 0.0:
				e.ch -= dt
				vm = e.vm * 2
				but = e.p + e.dir() * 100.0
			elif e.pre > 0.0:
				e.pre -= dt
				vm = 60.0
				if e.pre <= 0.0:
					e.ch = 0.95
					e.a = (c.p + c.dir() * c.v * 0.4 - e.p).angle()
			elif e.tir <= 0.0 and D < 380.0 and e.voit:
				e.pre = 0.65
				e.tir = randf_range(3.2, 4.6)
			if e.id == "elite":
				e.salve -= dt
				if e.salve <= 0.0:
					e.salve = 3.4
					for i in 12:
						tir(e.p, i * TAU / 12.0 + e.ph, 180, 5, 6)
		_:
			var T := clampf(D / 500.0, 0, 0.7)
			var w := sin(e.ph * 2.2) * minf(90, D * 0.3) if e.id == "moto" else 0.0
			but = c.p + c.dir() * c.v * T + c.cote_droit() * w
			if e.id == "moto" and e.cible and e.cible.ko <= 0.0:
				but = e.cible.p
			if e.fuite > 0.0:
				but = e.p * 2.0 - c.p + c.dir() * 200.0
	if e.pre > 0.0:
		e.a = Outil.tourne(e.a, (c.p - e.p).angle(), 4 * dt)
	elif e.ch > 0.0:
		e.a = Outil.tourne(e.a, (but - e.p).angle(), e.turn * 0.1 * dt)
	else:
		e.pense -= dt
		if e.pense <= 0.0: _oriente(e, but)
		if e.via != Vector2.INF: but = e.via
		var cap := (but - e.p).angle() + e.devie
		e.a = Outil.tourne(e.a, cap, e.turn * (1.35 if e.via != Vector2.INF or e.devie != 0.0 else 1.0) * dt)
		if e.via != Vector2.INF or e.devie != 0.0:         # il lève le pied dans les virages serrés
			vm *= 1.0 - 0.5 * clampf(absf(Outil.ecart(e.a, cap)) - 0.4, 0.0, 1.0)
	if D > P.vue_r * 0.9:
		vm *= 1.25
	e.v += (vm * lent - e.v) * minf(1.0, 3.2 * dt)


## Une salve d'obus, là où sera le camion.
func _canonne(e: Engin) -> void:
	e.raf += 1
	var T := 1.7 + 0.12 * e.raf
	mortier(ou_sera(T) + Outil.hasard(14.0 + 10.0 * e.raf if campe > 0.0 else 46.0 + 14.0 * e.raf), 74, 9 if campe > 0.0 else 8, T, e.p + Outil.cap(e.ta) * 34.0)
	e.tir = 0.3
	if e.raf >= (4 if campe > 0.0 else 2):
		e.raf = 0
		e.tir = randf_range(3.5, 5.0) if campe > 0.0 else randf_range(5.5, 8.0)
	for i in 4: P.puff("fum", e.p + Outil.cap(e.ta) * 36.0, randf_range(6, 10), 0.8, {"z": 30.0, "vz": 30.0, "v": Outil.cap(e.ta) * randf() * 120.0, "gr": 14.0})
	P.puff("feu", e.p + Outil.cap(e.ta) * 36.0, 13, 0.12, {"z": 30.0, "a": 1.0})
	P.son.emit("canon", 0.7)


func _contact(e: Engin) -> void:
	if e.mort or e.cd > 0.0 or P.cab.mort:
		return
	var c := P.cab
	var loin := P.longueur() + 90.0
	if e.p.distance_squared_to(c.p) > loin * loin: return
	for s in P.segments():
		var d := e.p - s.p
		var q := maxf(1.0, d.length())
		if q > e.r + s.r: continue
		var n := d / q
		e.cd = 0.5
		var bulle: bool = P.sh > 0.0 and P.eff.cage
		if e.lourd:            # le boss : c'est nous qui rebondissons
			e.cd = 0.7
			if bulle: P.elem.cage(s, e)
			P.encaisse(s, e.deg * (1 - P.m.ramRes))
			c.v *= 0.75
			if s == c:
				c.p -= n * 26.0
				c.a = Outil.tourne(c.a, (-n).angle(), 0.5)
				P.blesse(e, (12 + c.v * 0.12) * P.m.ram * (2.0 if P.sur_nitro else 1.0), "ram", {"choc": true})
			P.etincelles(s.p + n * 20.0, 9)
			P.secoue(9)
			return
		var choc: float = (12 + c.v * 0.13) * P.m.ram * (1.9 if P.sur_nitro else 1.0) if s == c else 11 * P.m.ram
		var net: bool = e.id != "kami" and choc * P.m.dmg >= e.hp
		P.encaisse(s, e.deg * (1 - P.m.ramRes) * (0.15 if e.glace > 0.0 else 1.0) * ((0.25 if P.sur_nitro else 0.8) if s == c else 1.0) * (0.3 if net else 1.0))
		P.etincelles(e.p - n * e.r, 6)
		if s == c:
			P.secoue(5)
			if e.masse > 2.0: c.v *= 0.7
		if e.id == "kami" and e.glace <= 0.0:
			P.tue(e)
			return
		if bulle: P.elem.cage(s, e)
		if Reglages.SANG.has(e.id): P.eclabousse(e.p - n * e.r, 90.0, 0.22)
		P.blesse(e, choc, "ram", {"choc": true, "k": n * 330.0})
		if e.mort: return
		e.fuite = 1.1
		e.ch = 0.0
		e.cible = P.rem.pick_random() if not P.rem.is_empty() and randf() < 0.4 else null
		return


# ---------------- physique (option) : les véhicules se poussent au lieu de se traverser ----------------
func _heurte(e: Engin) -> void:
	if e.mort or P.cab.mort: return
	var c := P.cab
	for s in P.segments():
		var d := e.p - s.p
		var R := e.r + s.r + 2.0
		var q := maxf(1.0, d.length())
		if q >= R: continue
		var n := d / q
		var me := POIDS.boss if e.lourd else e.masse * 1.3
		var ms: float = POIDS.cab if s == c else POIDS.rem
		var part: float = me / (me + ms)
		if not e.lourd: e.p += n * (R - q) * (1 - part)
		var r := -n * (R - q) * part
		if s == c: c.p += r
		else: s.o = (s.o + r).clamp(Vector2(-30, -30), Vector2(30, 30))
		var vn := (e.dir() * e.v + e.k - s.dir() * c.v - s.pv).dot(n)
		if vn >= 0.0: continue
		var j: float = -1.35 * vn / (1 / me + 1 / ms)
		var f := clampf(-vn / 260.0, 0, 1)
		if not e.lourd:
			e.k += n * j / me * 0.8
			e.a += (n.x * sin(e.a) - n.y * cos(e.a)) * f * 0.5
		s.pv = (s.pv - n * j / ms * 0.8).clamp(Vector2(-300, -300), Vector2(300, 300))
		s.pa = clampf(s.pa + (n.x * sin(s.a) - n.y * cos(s.a)) * f * part * 5, -3, 3)
		if f > 0.35 and e.bruit <= P.rt:
			e.bruit = P.rt + 0.25
			P.etincelles(s.p + n * s.r, 5)
			P.secoue(2 + f * 6 * part)
			P.son.emit("choc", 0.4 + f * 0.6)


func elan(s: Engin, dt: float) -> void:
	var f := 1.0 - minf(1.0, (5.0 if s.cab else 3.5) * dt)
	s.pv *= f
	s.pa *= f
	if s.cab:
		s.p += s.pv * dt
		s.a += s.pa * dt * 0.35
	else:
		var r := 1.0 - minf(1.0, 3 * dt)
		s.o = (s.o + s.pv * dt).clamp(Vector2(-30, -30), Vector2(30, 30)) * r
		s.oa = clampf(s.oa + s.pa * dt, -0.6, 0.6) * r
		s.p += s.o
		s.a += s.oa


func _assaut(e: Engin, dt: float) -> Engin:
	e.ass -= dt
	if e.ass > 0.0: return null
	if e.ass < -1.6:
		e.ass = randf_range(3, 6)
		e.proie = null
		return null
	if e.proie == null or e.proie.ko > 0.0:
		e.proie = P.segments().pick_random()
	return e.proie


# ---------------- le Léviathan : un convoi ennemi ----------------
func wagons_boss() -> Array:
	return [] if P.boss.is_empty() else P.boss.segs.filter(func(s: Engin): return not s.mort)


func cree_boss() -> void:
	var k: float = Reglages.BOSS_PV["desert" if P.aventure else "rapide"] * pow(Reglages.PAR_BOSS.boss, P.cycle)
	var a := P.cab.a
	var p := P.cab.p + Outil.cap(a) * (P.vue_r + 260)
	if chemin:
		p = _loin_des_yeux()
		a = (p - P.cab.p).angle()
	var fab := func(id: String, q: Vector2, hp: float, r: float, d: float, xp: int) -> Engin:
		var e := Engin.new()
		e.id = id
		e.p = q
		e.a = a + PI
		e.ta = e.a
		e.v = 200.0
		e.lourd = true
		e.hp = hp * k
		e.maxi = e.hp
		e.r = r
		e.deg = d * P.force()
		e.xp = xp
		return e
	var tete: Engin = fab.call("bosst", p, 2300.0, 46.0, 13.0, 120)
	var segs := []
	for i in mini(8, 5 + P.cycle):         # un wagon de plus à chaque retour
		var s: Engin = fab.call("bossw", p + (Vector2.ZERO if chemin else Outil.cap(a) * 92.0 * (i + 1)), 420.0, 36.0, 5.0, 20)
		s.kd = "gmfngmfg"[i]
		s.dd = 100.0 + i * 90.0
		s.tir = 1.5 + i * 0.5
		segs.append(s)
	var ch := PackedVector2Array()
	for i in range(180, -1, -1):
		ch.append(p if chemin else p + Outil.cap(a) * i * P.PAS)     # dans le désert, ses wagons sortent l'un derrière l'autre
	perdu = 0.0
	P.boss = {"head": tete, "segs": segs, "path": ch, "et": "orbite", "t": 4.0, "salve": 3.0, "cote": 1.0, "feu": 0.0, "n": 0, "pense": 0.0, "via": Vector2.INF, "voit": true, "cale": 0.0, "fuit": 0.0, "la": p}
	P.ens.append(tete)
	for s in segs: P.ens.append(s)
	P.banniere.emit("Le Léviathan", "Détruis ses remorques pour exposer la cabine" if P.cycle == 0 else "Il revient avec %d remorques, et bien plus solide" % segs.size())
	P.son.emit("klaxon", 1.0)
	P.secoue(14)


## Un endroit praticable, hors de la vue, d'où il peut vraiment venir.
func _loin_des_yeux() -> Vector2:
	var bon := bord(1.0)
	for i in 60:
		var l := P.vue_r + randf_range(180, 420)
		var p := P.cab.p + Outil.cap(P.cab.a + randf_range(-1.6, 1.6) * (1.0 if i < 30 else 2.0)) * l
		if chemin.loin(p) > l * (1.5 if i < 30 else 3.0): continue
		bon = p
		break
	return bon


## Le Léviathan entre les falaises : il contourne, et s'il perd le convoi, il revient par un autre côté.
func _cherche_route(h: Engin, but: Vector2, D: float, dt: float) -> Vector2:
	var B := P.boss
	B.pense -= dt
	if B.pense <= 0.0:
		B.pense = 0.12
		B.voit = chemin.voit(h.p, P.cab.p)
		B.via = Vector2.INF
		if not chemin.voit(h.p, but): B.via = P.cab.p if B.voit else chemin.etape(h.p)
		if B.cale > 0.8:           # coincé entre des maisons : il change de côté
			B.cale = 0.0
			B.cote *= -1.0
			B.fuit = 1.2
		B.cale = B.cale + 0.12 if h.p.distance_to(B.la) < h.v * 0.12 * 0.35 else maxf(0.0, B.cale - 0.06)
		B.la = h.p
	B.fuit -= dt
	if B.fuit > 0.0: return h.p * 2.0 - P.cab.p
	perdu = perdu + dt if D > P.vue_r + 120.0 or (not B.voit and D > P.vue_r * 0.8) else 0.0
	if perdu > 5.0 and ([h] + wagons_boss()).all(func(e): return e.p.distance_to(P.cam) > P.vue_r + 40.0):
		perdu = 0.0
		h.p = _loin_des_yeux()
		h.a = (P.cab.p - h.p).angle()
		B.path.fill(h.p)
	return but if B.via == Vector2.INF else B.via


## La roche l'arrête. En pleine charge, il s'écrase dedans et reste sonné.
func _roche(h: Engin, dt: float) -> void:
	var n := Vector2.ZERO
	var s := Engin.new()
	s.a = h.a
	var k: float = clampf(1.0 - P.boss.cale * 1.6, 0.0, 1.0)      # coincé, il se fait aussi étroit que le camion
	for u: Vector2 in [h.dir() * 40.0 * k, h.cote_droit() * 30.0 * k, h.cote_droit() * -30.0 * k]:
		s.p = h.p + u
		var q := P.terrain.repousse(s)
		if q == Vector2.ZERO: continue
		n += q
		h.p = s.p - u
	_bute(h, n, dt)


## Il longe ce qui l'arrête, ou s'écrase dessus.
func _bute(h: Engin, n: Vector2, dt: float) -> void:
	if n == Vector2.ZERO or h.dir().dot(n) >= 0.0: return
	if P.boss.et == "charge" and h.dir().dot(n.normalized()) < -0.6:
		P.boss.et = "sonne"
		P.boss.t = 1.4
		h.v = 0.0
		P.secoue(14)
		P.debris(h.p + h.dir() * 45.0, 24, ["a5512e", "c9784a", "3a2a22"], 1.2)
		P.son.emit("boum", 0.9)
		return
	var sens := 1.0 if n.orthogonal().dot(P.cab.p - h.p) < 0.0 else -1.0
	h.a = Outil.tourne(h.a, n.angle() + PI / 2.0 * sens, 5.0 * dt)


func _boss(dt: float) -> void:
	var B := P.boss
	var h: Engin = B.head
	var c := P.cab
	var D := h.p.distance_to(c.p)
	var viv := wagons_boss()
	var rage := viv.is_empty() or h.hp < h.maxi * 0.5
	for e: Engin in [h] + viv:
		e.fl -= dt
		e.cd -= dt
		e.lent -= dt
		P.elem.etats(e, dt)
		if P.boss.is_empty(): return
	B.t -= dt
	var vm := 245.0 if rage else 205.0
	match B.et:
		"orbite":
			var but: Vector2 = c.p + c.dir() * 60.0 + c.cote_droit() * 300.0 * B.cote
			if D > 700.0: vm = 420.0
			if chemin: but = _cherche_route(h, but, D, dt)
			h.a = Outil.tourne(h.a, (but - h.p).angle(), (1.7 if rage else 1.35) * dt)
			B.salve -= dt
			if B.salve <= 0.0 and not c.mort:
				B.salve = 1.9 if rage else 3.0
				var n := 20 if rage else 14
				var o := randf() * TAU
				for i in n:
					tir(h.p, o + i * TAU / n, 185, 5, 7, 4)
				P.son.emit("canon", 1.0)
			if B.t <= 0.0 and D < 640.0 and B.voit:
				B.et = "vise"
				B.t = 0.8 if rage else 1.1
				P.son.emit("klaxon", 1.0)
		"vise":
			vm = 70.0
			h.a = Outil.tourne(h.a, (c.p + c.dir() * c.v * 0.5 - h.p).angle(), 3.6 * dt)
			if B.t <= 0.0:
				B.et = "charge"
				B.t = 1.45
				P.secoue(8)
		"sonne":                       # il a percuté une falaise
			vm = 0.0
			if randf() < dt * 12.0: P.puff("fum", h.p, 12, 1.0, {"z": 30.0, "vz": 40.0, "gr": 12.0})
			if B.t <= 0.0:
				B.et = "orbite"
				B.t = 3.0
		"charge":
			vm = 530.0
			h.a = Outil.tourne(h.a, (c.p - h.p).angle(), 0.35 * dt)
			B.feu -= dt
			if B.feu <= 0.0:
				B.feu = 0.09
				P.feu_au_sol(h.p - h.dir() * 50.0, 26, 4.5 if rage else 2.4, 11 * P.force(), "fla", false, true)
			if B.t <= 0.0:
				B.n += 1
				if rage and B.n % 3:
					B.et = "vise"
					B.t = 0.7
				else:
					B.et = "orbite"
					B.t = 3.0 if rage else 5.0
					B.cote *= -1.0
	if h.lent > 0.0: vm *= 0.82
	h.v += (vm - h.v) * minf(1.0, (7.0 if B.et == "charge" else 2.4) * dt)
	h.p += h.dir() * h.v * dt
	if P.terrain.murs: _roche(h, dt)
	var ch: PackedVector2Array = B.path
	var l := ch[ch.size() - 1]
	while l.distance_to(h.p) > P.PAS:
		l += (h.p - l).normalized() * P.PAS
		ch.append(l)
	if ch.size() > 260:
		ch = ch.slice(ch.size() - 260)
	B.path = ch
	for i in viv.size():
		_wagon(viv[i], i, ch, h.v, dt)
		if P.boss.is_empty(): return
	_contact(h)
	if P.physique and not h.mort: _heurte(h)
	var n := Vector2.ZERO
	for o in P.objets(h.p, maxf(60.0, P.missions.rmax + 50.0 if P.missions else 0.0)):
		var q := o.p.distance_to(h.p)
		var large: float = lerpf(46.0, 18.0, clampf(B.cale * 1.6, 0.0, 1.0)) if chemin else 46.0
		if o.r <= 0.0 or q >= o.r + large: continue
		if o.bar: P.baril(o)
		elif chemin and o.dur == 2 and (o.id == "" or not Formes.murs(o.id).is_empty()):      # il écrase les maisons, mais les grands bâtiments résistent
			var u := (h.p - o.p) / maxf(q, 1.0)
			h.p += u * (o.r + large - q)
			n += u
		else: P.casse(o)
	_bute(h, n, dt)


func _wagon(s: Engin, i: int, ch: PackedVector2Array, v: float, dt: float) -> void:
	var c := P.cab
	s.dd += (100.0 + i * 90.0 - s.dd) * minf(1.0, 2 * dt)
	var n := ch.size() - 1
	var q := n - int(s.dd / P.PAS)
	s.p = ch[clampi(q, 0, n)]
	s.a = (ch[clampi(q + 6, 0, n)] - ch[clampi(q - 6, 0, n)]).angle()
	s.v = v
	s.tir -= dt
	var ds := s.p.distance_to(c.p)
	s.ta = Outil.tourne(s.ta, (c.p - s.p).angle(), 3 * dt)
	if s.tir <= 0.0 and ds < 620.0 and not c.mort:
		match s.kd:
			"g":
				s.n += 1
				tir(s.p + Outil.cap(s.ta) * 34.0, s.ta + randf_range(-0.12, 0.12), 290, 4)
				s.tir = 0.12 if s.n % 6 else 2.3
			"m":
				for k in 3:
					mortier(c.p + c.dir() * c.v * (0.6 + k * 0.5) + Outil.hasard(60), 66, 11, 1.15 + k * 0.22)
				s.tir = 3.6
			"n":
				for k in [-1.0, 1.0]:
					if P.ens.size() < FOULE: cree("moto", s.p + s.cote_droit() * 44.0 * k)
				s.tir = 5.0
			"f":
				if ds < 240.0:
					s.n += 1
					var a := s.ta + randf_range(-0.16, 0.16)
					tir(s.p + Outil.cap(a) * 30.0, a, 250, 3, 11, 0.8, true)
					s.tir = 0.06 if s.n % 24 else 1.8
				else:
					s.tir = 0.3
	_contact(s)
	if P.physique and not s.mort: _heurte(s)
