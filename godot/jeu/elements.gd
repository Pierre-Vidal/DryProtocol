class_name Elements
extends RefCounted
## Pétrole, feu, électricité, froid, acide, gaz, et leurs combos. Rien ici ne touche le joueur.
##   flammes des armes  : allument le pétrole, les traînées d'huile, les engins souillés et le gaz ; font fondre la glace
##   électricité        : charge le pétrole et le gaz ; charge + flamme = explosion
##   froid              : gèle les ennemis, et change le pétrole en patinoire
##   choc               : brise ce qui est gelé
## Les explosions, les épaves et les flammes du boss n'allument rien.

var P: Partie
var tic := 0.0


func _init(partie: Partie) -> void:
	P = partie


func decouvre(nom: String, p: Vector2) -> void:
	if P.connus.has(nom):
		return
	P.connus[nom] = true
	P.txt.append({"p": p, "s": nom + " !", "c": Color("7ff3ea"), "t": 28.0, "vie": 1.7, "max": 1.7, "z": 30.0})
	P.son.emit("choix", 1.0)
	P.combo_trouve.emit(nom)


func plus_tard(t: float, f: Callable) -> void:
	P.retards.append({"t": t, "f": f})


func nappe(p: Vector2, R: float, t: float, k := "p", ac := 0.3) -> void:
	for n in P.nappes:
		if n.k == k and n.el <= 0.0 and n.p.distance_to(p) < n.R * 0.4:
			n.t = maxf(n.t, t)
			n.R = maxf(n.R, minf(R * 1.25, n.R * 1.05))
			return
	P.nappes.append({"p": p, "R": R, "r": R * 0.6, "t": t, "k": k, "el": 0.0, "gl": 0.0, "fr": 0.0, "ac": ac, "a": randf() * TAU, "pris": false})
	if P.nappes.size() > 110:
		P.nappes.pop_front()


func filet(o: Engin) -> void:
	P.filets.append({"p": o.p, "q": o.huile, "a": o.a, "a0": o.huile_a, "e": o.r * 0.5, "t": 7.0, "k": minf(1.0, o.pet / 3.0), "feu": 0.0})
	if P.filets.size() > 240:
		P.filets.pop_front()


func lob(s: Engin, e: Engin, ec: Vector2, L: Dictionary) -> void:
	var but := P.armes.devance(e, 0.35 + s.p.distance_to(e.p) / 1100.0) + ec
	var d := but.distance_to(s.p)
	P.lobs.append({"k": s.id, "p0": s.p, "p": s.p, "z": 20.0, "p1": but, "t": 0.0, "m": 0.3 + d / 1100.0, "h": 40.0 + d * 0.22, "rot": randf() * TAU, "e": e, "ec": ec,
		"dir": e.a, "ve": e.v, "d": L.d, "ray": L.z, "tt": L.get("tt", 0.0), "ac": L.get("ac", 0.3), "sol": L.has("sol"), "suit": L.has("suit")})


func _atterrit(b: Dictionary) -> void:
	var p: Vector2 = b.p1
	match b.k:
		"bar":
			for i in 3:
				nappe(p + Outil.cap(b.dir) * b.ray * 0.95 * i, b.ray * (1 - i * 0.12), b.tt)
			P.zone(p, b.ray, b.d, "bar")
			for e in P.ens:
				if e.p.distance_to(p) < b.ray + e.r:
					e.pet = 5.0
					e.lent = maxf(e.lent, 1.4)
			P.debris(p, 5, ["2a1d17", "c98b2e", "17100d"])
			for i in 6:
				P.puff("huile", p, randf_range(5, 9), 0.45, {"v": Outil.cap(randf() * TAU) * randf_range(60, 150), "vz": 60.0, "z": 8.0, "a": 0.9})
			P.son.emit("plouf", 1.0)
		"aci":
			for e in P.ens.duplicate():
				if not e.mort and e.p.distance_to(p) < b.ray + e.r:
					ronge(e, b.ac)
					e.ac_d = b.d * 0.3
					P.blesse(e, b.d, "aci")
			for i in 9:
				P.puff("acide", p, randf_range(5, 10), randf_range(0.35, 0.7), {"v": Outil.cap(randf() * TAU) * randf() * b.ray * 2.0, "vz": 40.0, "gr": 10.0, "a": 0.85})
			if b.sol:
				nappe(p, b.ray * 0.8, 4, "a", b.ac)
			P.son.emit("plouf", 1.0)
		"gaz":
			P.nuages.append({"p": p, "R": b.ray, "r": b.ray * 0.6, "t": b.tt, "d": b.d, "suit": b.suit, "orage": 0.0, "a": randf() * TAU, "ec": 0.0, "v": Outil.cap(b.dir) * b.ve * 0.9})
			if P.nuages.size() > 14:
				P.nuages.pop_front()
			P.son.emit("gaz", 1.0)


# ---------------- états des ennemis ----------------
func ronge(e: Engin, k: float) -> void:
	e.ac_k = maxf(k, e.ac_k) if e.acide > 0.0 else k
	e.acide = 4.0


func gele(e: Engin, g: float, nova: bool) -> void:
	if e.mort or e.glace > 0.0:
		return
	e.gel += g / (5.0 if e.lourd else 2.5 if e.masse > 3.0 else 1.0) / e.gel_r
	e.lent = maxf(e.lent, 0.25)
	if e.gel < 1.0:
		return
	e.gel = 0.0
	e.gel_r *= 1.25
	e.glace = 2.4
	e.ch = 0.0
	e.pre = 0.0
	P.son.emit("gel", 1.0)
	for i in 6:
		P.puff("givre", e.p + Outil.hasard(e.r), randf_range(5, 9), 0.6, {"vz": 25.0, "gr": 8.0, "a": 0.8})
	if nova:
		P.anneau(e.p, 10, 105, 0.35, "bff2ff")
		for o in P.ens:
			if o != e and not o.mort and o.p.distance_to(e.p) < 105.0:
				gele(o, 0.5, false)


func brise(e: Engin) -> void:
	e.glace = 0.0
	decouvre("Brise-glace", e.p)
	P.son.emit("brise", 1.0)
	for i in 9:
		var a := i * TAU / 9.0 + randf() * 0.4
		var b := P.armes.balle("glacon", e.p + Outil.cap(a) * e.r, Outil.cap(a) * 430.0, 17, 0.42, "com", 7)
		b.perce = 1
		b.vus[e] = true
	for i in 7:
		P.puff("givre", e.p, randf_range(5, 10), 0.5, {"v": Outil.hasard(160), "gr": 10.0, "a": 0.8})
	P.blesse(e, 35 + e.maxi * (0.03 if e.lourd else 0.3), "com")


## Fait vivre les états d'un ennemi ; vrai s'il en meurt.
func etats(e: Engin, dt: float) -> bool:
	if e.acide > 0.0:
		e.acide -= dt
		if e.ac_d > 0.0:
			P.blesse(e, e.ac_d * dt, "aci", {"tic": 2})
			if e.mort: return true
		if randf() < dt * 5:
			P.puff("acide", e.p + Outil.hasard(e.r * 0.6), 4, 0.5, {"z": 14.0, "vz": 26.0, "gr": 4.0, "a": 0.7})
	e.gel = maxf(0.0, e.gel - 0.25 * dt)
	e.glace -= dt
	e.pet -= dt
	if e.fuit > 0.0:
		e.fuit -= dt
		e.pet = maxf(e.pet, 0.6)
		e.fuit_d += e.v * dt
		if e.fuit_d > 32.0:
			e.fuit_d = 0.0
			nappe(e.p - e.dir() * (e.r + 24.0), 21 * e.fuit_k, 4.5)
	if e.poi > 0.0:
		e.poi -= dt
		P.blesse(e, e.poi_d * dt, "gaz", {"tic": 2})
		if e.mort: return true
		if randf() < dt * 5:
			P.puff("gaz", e.p, 5, 0.6, {"z": 16.0, "vz": 30.0, "gr": 6.0, "a": 0.6})
	if e.feu > 0.0:
		e.feu -= dt
		P.blesse(e, e.feu_d * dt * (2.0 if e.pet > 0.0 else 1.0), "fla", {"tic": 2})
		if e.mort: return true
		if randf() < dt * 14:
			P.puff("feu", e.p + Outil.hasard(8), randf_range(4, 8), 0.3, {"vz": 40.0, "z": 12.0, "a": 0.9})
		if e.pet > 0.0 and e.saute_t <= P.rt:
			e.chauf += dt
			if e.chauf > 0.8:
				e.chauf = 0.0
				e.pet = 0.0
				e.saute_t = P.rt + 3.0
				saute(e)
				if e.mort: return true
	else:
		e.chauf = 0.0
	return false


## Couvert de pétrole et en feu : explose et enflamme ses voisins.
func saute(e: Engin) -> void:
	var p := e.p
	decouvre("Réaction en chaîne", p)
	plus_tard(0.1 if e.mort else 0.0, func():
		P.boum(p, 70)
		P.zone(p, 104, 55, "com", {"feu": 6.0})
		P.feu_au_sol(p, 26, 1.6, 14, "com"))


# ---------------- électricité ----------------
func electrise(p: Vector2, r: float, nuages_aussi := true) -> void:
	var file: Array[Dictionary] = []
	for n in P.nappes:
		if n.k == "p" and n.el <= 0.0 and n.gl <= 0.0 and n.p.distance_to(p) < n.r + r:
			n.el = 4.5
			file.append(n)
	if not file.is_empty():
		decouvre("Flaque électrique", p)
	var i := 0
	while i < file.size():
		var f := file[i]
		i += 1
		for n in P.nappes:
			if n.k == "p" and n.el <= 0.0 and n.gl <= 0.0 and n.p.distance_to(f.p) < n.r + f.r:
				n.el = 4.5
				file.append(n)
	for n in file:
		n.t = maxf(n.t, 4.6)
	if nuages_aussi:
		for n in P.nuages:
			if n.orage <= 0.0 and n.p.distance_to(p) < n.r + r:
				n.orage = 5.0
				n.t = maxf(n.t, 5.0)
				decouvre("Nuage d’orage", n.p)


## Paires de drones reliées par un arc quand une bobine Tesla est dans le convoi.
func filets_drones(s: Engin) -> Array:
	var l := []
	var d := s.drones
	if P.eff.volt == 0 or d.size() < 2 or s.ko > 0.0:
		return l
	for i in d.size():
		if d.size() == 2 and i == 1: break
		var b := d[(i + 1) % d.size()]
		if d[i].p.distance_to(b.p) < 360.0:
			l.append([d[i].p, b.p])
	return l


func _clotures() -> void:
	for s in P.rem:
		if s.id != "dro": continue
		for f in filets_drones(s):
			electrise((f[0] + f[1]) / 2.0, 14)
			for e in P.ens.duplicate():
				if e.mort or Geometry2D.get_closest_point_to_segment(e.p, f[0], f[1]).distance_to(e.p) > e.r + 9.0: continue
				decouvre("Clôture électrique", e.p)
				P.blesse(e, 3 + 1.3 * P.eff.volt, "com", {"tic": 2})
				P.etincelles(e.p, 1)
				if not e.lourd and e.grille <= P.rt:
					e.grille = P.rt + 0.9
					e.stun = maxf(e.stun, 0.3)


func mine_volt(n: Dictionary) -> void:
	decouvre("Mine survoltée", n.p)
	electrise(n.p, n.z)
	var k := 0
	for e in P.ens.duplicate():
		if e.mort or k >= 6 or e.p.distance_to(n.p) >= n.z * 2.3: continue
		k += 1
		P.arcs.append({"pts": [Vector3(n.p.x, n.p.y, 4), Vector3(e.p.x, e.p.y, 12)], "t": 0.2})
		if not e.lourd:
			e.stun = maxf(e.stun, 1.0)
		P.blesse(e, 16 + 5 * P.eff.volt, "com")
	P.son.emit("tesla", 1.0)


func conduit(e: Engin) -> void:
	var n := 0
	for o in P.ens.duplicate():
		if o != e and not o.mort and o.pet > 0.0 and n < 5 and o.p.distance_to(e.p) < 170.0:
			n += 1
			P.arcs.append({"pts": [Vector3(e.p.x, e.p.y, 12), Vector3(o.p.x, o.p.y, 12)], "t": 0.14})
			if not o.lourd:
				o.stun = maxf(o.stun, 0.5)
			P.blesse(o, 16, "com")


## Bouclier + Tesla : ce qui touche la bulle prend une décharge.
func cage(s: Engin, e: Engin) -> void:
	decouvre("Bulle électrique", e.p)
	var pts := [Vector3(s.p.x, s.p.y, 20)]
	var vus := {}
	var q := e
	for i in 3:
		if q == null: break
		vus[q] = true
		pts.append(Vector3(q.p.x, q.p.y, 12))
		if not q.lourd:
			q.stun = 0.9
		P.blesse(q, 30, "com")
		q = P.armes.cible(q.p, 150, func(o): return not vus.has(o))
	P.arcs.append({"pts": pts, "t": 0.18})
	P.son.emit("tesla", 1.0)


## Sur la patinoire : plus de direction, l'engin part en toupie.
func glisse(e: Engin, dt: float) -> void:
	e.glis -= dt
	e.p += (e.g + e.k) * dt
	e.k *= 1.0 - minf(1.0, 3 * dt)
	e.a += e.gs * dt
	e.v = e.g.length()
	for o in P.ens:
		if o != e and not o.mort and e.carambole <= P.rt and o.p.distance_to(e.p) < o.r + e.r + 2.0:
			e.carambole = P.rt + 0.5
			var v := clampf(e.v / 160.0, 0.4, 1.6)
			P.etincelles((o.p + e.p) / 2.0, 4)
			P.blesse(o, 16 * v, "com", {"choc": true, "k": e.g * 0.6})
			P.blesse(e, 12 * v, "com", {"choc": true})
			break
	for o in P.objets(e.p, e.r):
		if o.r > 0.0 and o.p.distance_to(e.p) < o.r + e.r * 0.8:
			if o.bar:
				P.baril(o)
				continue
			e.p += (e.p - o.p).normalized() * 5.0
			e.g *= -0.4
			P.blesse(e, 14, "com", {"choc": true})
			break


# ---------------- harpon ----------------
func harponne(s: Engin, L: Dictionary, R: float, dt: float) -> void:
	var pris := P.ens.filter(func(e: Engin): return e.har == s).size()
	var bon := func(e: Engin): return e.har == null and not e.lourd and (L.has("gros") or e.masse < 3.0)
	var e := P.armes.cible(s.p, R, bon)
	if e == null: e = P.armes.cible(s.p, R, func(q): return q.har == null)
	if e == null: return
	s.ta = Outil.tourne(s.ta, (e.p - s.p).angle(), 8 * dt)
	if s.cd > 0.0 or pris >= L.n: return
	s.cd = L.cd
	P.son.emit("lance", 1.0)
	if not bon.call(e):
		P.cables.append({"s": s, "e": e, "t": 0.2})
		P.blesse(e, L.d * 2.5, "har", {"choc": true})
		return
	P.blesse(e, L.d, "har", {"choc": true})
	if e.mort: return
	e.har = s
	e.har_t = L.dur
	e.har_l = maxf(84.0, s.p.distance_to(e.p))
	e.har_v = e.dir() * e.v * 0.5
	e.ch = 0.0
	e.pre = 0.0


func _lache(e: Engin) -> void:
	var s := e.har
	e.har = null
	e.cd = 0.6
	e.k = e.har_v
	if s.st.has("fin") and not e.mort:
		var p := e.p
		plus_tard(0.0, func():
			P.boum(p, 72)
			P.zone(p, 88, s.st.fin, "har"))


## L'ennemi accroché est traîné au bout du câble et percute tout ce qu'il croise.
func traine(e: Engin, dt: float) -> void:
	var s := e.har
	var choc: float = s.st.choc
	e.har_t -= dt
	if e.har_t <= 0.0 or s.ko > 0.0 or P.cab.mort:
		_lache(e)
		return
	e.har_l = maxf(84.0, e.har_l - 480 * dt)
	e.p += e.har_v * dt
	e.har_v *= 1.0 - 0.9 * dt
	var d := e.p - s.p
	var q := maxf(1.0, d.length())
	if q > e.har_l:
		var o := d * (q - e.har_l) / q
		e.p -= o
		e.har_v -= o / maxf(dt, 0.004) * 0.55
	e.har_v = e.har_v.limit_length(620)
	var v := e.har_v.length()
	e.a += e.cote * v * 0.012 * dt
	e.v = v
	if randf() < dt * 24:
		P.poussiere(e.p, e.har_v.angle(), 1.2)
	for o in P.ens.duplicate():
		if o == e or o.mort or o.har or o.boulet > P.rt or o.p.distance_to(e.p) >= o.r + e.r + 4.0: continue
		o.boulet = P.rt + 0.45
		P.etincelles((o.p + e.p) / 2.0, 6)
		P.secoue(3)
		P.blesse(o, choc * clampf(v / 190.0, 0.6, 1.8), "har", {"choc": true, "k": (o.p - e.p).normalized() * 340.0})
		P.blesse(e, choc * 0.3, "har", {"choc": true})
		if e.mort: return
	for o in P.objets(e.p, e.r):
		if o.bar and o.p.distance_to(e.p) < o.r + e.r:
			P.baril(o)


# ---------------- évolution des flaques et des nuages ----------------
func maj(dt: float) -> void:
	for d in P.retards.duplicate():
		d.t -= dt
		if d.t <= 0.0:
			P.retards.erase(d)
			d.f.call()
	for b in P.lobs:
		b.t += dt
		var reste: float = b.m - b.t
		if not b.e.mort and reste > 0.08:
			b.p1 = b.p1.lerp(P.armes.devance(b.e, reste + 0.05) + b.ec, minf(1.0, 9 * dt))
		var f := minf(1.0, b.t / b.m)
		b.p = b.p0.lerp(b.p1, f)
		b.z = 20.0 * (1 - f) + 4.0 * f * (1 - f) * b.h
		if f >= 1.0:
			_atterrit(b)
	P.lobs = P.lobs.filter(func(b): return b.t < b.m)
	for f in P.filets:
		f.t -= dt
		f.feu -= dt
	P.filets = P.filets.filter(func(f): return f.t > 0.0)
	for c in P.cables:
		c.t -= dt
	P.cables = P.cables.filter(func(c): return c.t > 0.0 and not c.e.mort)
	for n in P.nappes:
		n.t -= dt
		n.el -= dt
		if n.gl > 0.0:
			n.gl -= dt
			if n.gl <= 0.0:
				n.fr = 0.0
		n.r += (n.R - n.r) * minf(1.0, 7 * dt)
	for n in P.nuages:
		_nuage(n, dt)
	tic -= dt
	if tic <= 0.0:
		tic = 0.12
		_clotures()
		_reactions()
	P.nappes = P.nappes.filter(func(n): return n.t > 0.0)
	P.nuages = P.nuages.filter(func(n): return n.t > 0.0)


func _nuage(n: Dictionary, dt: float) -> void:
	n.t -= dt
	n.orage -= dt
	n.a += dt * 0.25
	n.r += (n.R - n.r) * minf(1.0, 3 * dt)
	n.p += (n.v + P.VENT * 0.35) * dt
	n.v *= 1.0 - 0.45 * dt
	if n.suit:
		var e := P.armes.cible(n.p, 420)
		if e:
			n.p += (e.p - n.p).normalized() * 95.0 * dt
	if n.orage <= 0.0:
		return
	n.ec -= dt
	if n.ec <= 0.0:
		n.ec = randf_range(0.2, 0.42)
		var l := P.ens.filter(func(e: Engin): return not e.mort and e.p.distance_to(n.p) < n.r + 45.0)
		var e: Engin = null if l.is_empty() else l.pick_random()
		var q: Vector2 = e.p if e else n.p + Outil.hasard(n.r)
		var h: Vector2 = n.p + Outil.hasard(30)
		P.arcs.append({"pts": [Vector3(h.x, h.y, 95), Vector3(q.x, q.y, 6)], "t": 0.14})
		if e:
			P.blesse(e, 24, "com")
		electrise(q, 8, false)
		P.son.emit("tesla", 1.0)


func _reactions() -> void:
	# flammes des armes en ce moment : rien d'autre n'allume le pétrole
	var feux := []
	var froids := PackedVector2Array()
	for b in P.bal:
		if b.k == "fla" or (b.k == "lame" and b.feu > 0.0):
			feux.append([b.p, 12.0])
		elif b.k == "azo":
			froids.append(b.p)
	for q in P.pools:
		if q.arme:
			feux.append([q.p, q.r])
	for s in P.rem:
		if s.chaud > 0.0:
			feux.append([s.p, s.st.r * 0.8])
	var meche := feux.duplicate()
	for f in P.filets:
		if f.feu > 0.0:
			meche.append([f.p, 12.0])
	for f in P.filets:
		if f.feu <= 0.0 and meche.any(func(q): return q[0].distance_to(f.p) < q[1] + 13.0):
			f.feu = 0.7
			f.t = 0.7
			decouvre("Traînée de poudre", f.p)
			for k in [-1.0, 1.0]:
				P.puff("feu", f.p + Outil.cap(f.a + PI / 2) * f.e * k, randf_range(6, 10), 0.6, {"vz": 34.0, "gr": 5.0, "a": 0.95})
	for e in P.ens:
		if e.pet > 0.0 and e.feu <= 0.0 and not e.mort and feux.any(func(q): return q[0].distance_to(e.p) < q[1] + e.r):
			e.feu = 2.2
			e.feu_d = 6.0
	var touche := func(n: Dictionary) -> bool: return feux.any(func(f): return f[0].distance_to(n.p) < n.r * 0.85 + f[1])
	# les flaques qui se touchent prennent feu ensemble
	var prises := []
	if not feux.is_empty():
		for n in P.nappes:
			if n.k == "p" and n.gl <= 0.0 and touche.call(n):
				n.pris = true
				prises.append(n)
	var i := 0
	while i < prises.size():
		var f: Dictionary = prises[i]
		i += 1
		for n in P.nappes:
			if n.k == "p" and n.gl <= 0.0 and not n.pris and n.p.distance_to(f.p) < (n.r + f.r) * 0.85:
				n.pris = true
				prises.append(n)
	for n in P.nappes.duplicate():
		if n.k == "p" and n.gl <= 0.0:
			for b in froids:
				if b.distance_to(n.p) < n.r + 10.0:
					n.fr += 0.17
					if n.fr >= 1.0:
						n.gl = 9.0
						n.t = maxf(n.t, 9.5)
						n.el = 0.0
						decouvre("Patinoire", n.p)
						P.son.emit("gel", 1.0)
						for q in 7:
							P.puff("givre", n.p + Outil.hasard(n.r * 0.7), randf_range(6, 10), 0.6, {"vz": 20.0, "gr": 8.0, "a": 0.7})
					break
		if n.gl > 0.0:
			if touche.call(n):          # fondue : elle brûlera au prochain contact
				n.gl = 0.0
				n.fr = -0.5
				continue
			for e in P.ens:
				if not e.mort and not e.lourd and e.har == null and e.p.distance_to(n.p) < n.r + e.r * 0.3:
					if e.glis <= 0.0:
						e.g = Outil.cap(e.a + randf_range(-0.5, 0.5)) * clampf(e.v, 90, 260) * 1.1
						e.gs = randf_range(5, 9) * [-1.0, 1.0].pick_random()
						e.ch = 0.0
						e.pre = 0.0
					e.glis = 0.55
			continue
		if n.pris:
			n.t = 0.0
			if n.el > 0.0:
				decouvre("Court-circuit", n.p)
				P.boum(n.p, n.r * 1.4)
				P.zone(n.p, n.r * 1.6 + 14, 40 + n.r * 0.5, "com", {"feu": 6.0})
				P.feu_au_sol(n.p, n.r * 0.8, 1, 12, "com")
			else:
				P.feu_au_sol(n.p, n.r, 3.4, 36, "com")
				decouvre("Mer de flammes", n.p)
			continue
		for e in P.ens.duplicate():
			if e.mort or e.p.distance_to(n.p) >= n.r + e.r * 0.4: continue
			if n.k == "a":
				ronge(e, n.ac)
				P.blesse(e, 1.8, "aci", {"tic": 2})
				continue
			e.pet = maxf(e.pet, 4.0)
			e.lent = maxf(e.lent, 1.1)
			if n.el > 0.0:
				P.blesse(e, 6, "com", {"tic": 2})
				if not e.lourd and e.coupe <= P.rt:
					e.coupe = P.rt + randf_range(0.9, 1.3)
					e.stun = maxf(e.stun, 0.65)
					e.v *= 0.3
					P.etincelles(e.p, 4)
	for n in P.nuages.duplicate():
		if n.t > 0.0 and touche.call(n):
			n.t = 0.0
			decouvre("Coup de grisou", n.p)
			P.boum(n.p, n.r * 1.15)
			P.zone(n.p, n.r * 1.3, 48 + n.d * 1.5, "com", {"feu": 6.0})
			P.feu_au_sol(n.p, n.r * 0.6, 0.8, 12, "com")
			continue
		for e in P.ens:
			if not e.mort and e.p.distance_to(n.p) < n.r + e.r * 0.4:
				e.poi_d = maxf(n.d, e.poi_d) if e.poi > 0.0 else n.d
				e.poi = 4.0
