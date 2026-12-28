class_name Armes
extends RefCounted
## Tir automatique des remorques et vie des projectiles du convoi.

var P: Partie


func _init(partie: Partie) -> void:
	P = partie


func cible(p: Vector2, r: float, filtre := Callable()) -> Engin:
	var b: Engin = null
	for e in P.ens:
		if e.mort or (filtre.is_valid() and not filtre.call(e)):
			continue
		var d := e.p.distance_to(p) - e.r
		if d < r:
			r = d
			b = e
	return b


func vise(p: Vector2, e: Engin, v: float) -> float:
	return (e.p + e.dir() * e.v * (e.p.distance_to(p) / v) - p).angle()


func devance(e: Engin, T: float) -> Vector2:
	return e.p + e.dir() * e.v * T


func balle(k: String, p: Vector2, v: Vector2, d: float, vie: float, src: String, r := 4.0) -> Balle:
	var b := Balle.new()
	b.k = k
	b.p = p
	b.v = v
	b.d = d
	b.vie = vie
	b.maxi = vie
	b.src = src
	b.r = r
	P.bal.append(b)
	return b


func tire(s: Engin, dt: float) -> void:
	var L := s.st
	var R: float = L.get("r", 0.0) * P.m.range
	s.cd -= dt * P.m.rate
	match s.id:
		"gat":
			var e := cible(s.p, R)
			if e == null: return
			var a := vise(s.p, e, 620)
			s.ta = Outil.tourne(s.ta, a, 12 * dt)
			if s.cd <= 0.0 and absf(Outil.ecart(s.ta, a)) < 0.5:
				s.cd = L.cd
				for i in int(L.n):
					var o := 0.0 if L.n < 2 else 4.0 if i else -4.0
					var b := a + randf_range(-0.05, 0.05)
					var q := balle("b", s.p + Outil.cap(b) * 22.0 + Outil.cap(b + PI / 2) * o, Outil.cap(b) * 620.0, L.d, R / 620.0 + 0.1, "gat")
					q.perce = L.get("p", 0)
					q.fuit = L.get("fuit", 0.0)
				P.puff("eti", s.p + Outil.cap(a) * 28.0, 5, 0.05, {"z": 24.0, "a": 1.0})
				P.son.emit("tir", 0.8)
		"can":
			var e := cible(s.p, R)
			if e == null: return
			var a := vise(s.p, e, 420)
			s.ta = Outil.tourne(s.ta, a, 6 * dt)
			if s.cd <= 0.0 and absf(Outil.ecart(s.ta, a)) < 0.2:
				s.cd = L.cd
				var q := balle("obus", s.p + Outil.cap(a) * 34.0, Outil.cap(a) * 420.0, L.d, R / 420.0 + 0.15, "can", 7)
				q.z = L.z
				q.cer = L.get("cer", 0)
				for i in 4:
					P.puff("fum", s.p + Outil.cap(a) * 38.0, randf_range(4, 7), 0.5, {"z": 23.0, "v": Outil.cap(a) * randf() * 130.0, "gr": 14.0})
				P.son.emit("canon", 1.0)
				P.secoue(3)
		"fla":
			var e := cible(s.p, R)
			if e == null: return
			s.ta = Outil.tourne(s.ta, (e.p - s.p).angle(), 7 * dt)
			while s.cd <= 0.0:
				s.cd += L.cd
				for o in ([0.0, PI] if L.has("dual") else [0.0]):
					var b: float = s.ta + o + randf_range(-0.16, 0.16)
					var q := balle("fla", s.p + Outil.cap(b) * 24.0, Outil.cap(b) * randf_range(300, 370), L.d, R / 340.0, "fla", 13)
					q.perce = 99
					q.feu = 5.0
					q.sol = L.has("sol") and randf() < 0.16
				if P.bal.size() > 400: break
		"sci":
			_scies(s, L, dt)
		"roq":
			var e := cible(s.p, R)
			if e != null:
				s.ta = Outil.tourne(s.ta, (e.p - s.p).angle(), 5 * dt)
				if s.cd <= 0.0 and s.salve_n == 0:
					s.salve_n = int(L.n)
					s.cd = L.cd
					s.salve_t = 0.0
			if s.salve_n > 0:
				s.salve_t -= dt
				if s.salve_t <= 0.0:
					s.salve_n -= 1
					s.salve_t = 0.09
					var a := s.ta + randf_range(-0.7, 0.7)
					balle("roq", s.p + Outil.cap(a) * 14.0, Outil.cap(a) * 200.0, L.d, 2.6, "roq", 6).z = L.z
					P.son.emit("roquette", 1.0)
		"tes":
			if s.cd > 0.0: return
			var e := cible(s.p, R)
			if e == null: return
			s.cd = L.cd
			var vus := {}
			var pts := [Vector3(s.p.x, s.p.y, 40)]
			for i in int(L.n):
				if e == null: break
				vus[e] = true
				pts.append(Vector3(e.p.x, e.p.y, 12))
				var pet := e.pet > 0.0
				P.blesse(e, L.d, "tes")
				if L.has("stun") and not e.lourd:
					e.stun = L.stun
				P.etincelles(e.p, 3)
				P.elem.electrise(e.p, e.r + (45.0 if pet else 0.0))
				if pet:
					P.elem.conduit(e)
				e = cible(e.p, 170 * P.m.range, func(q): return not vus.has(q))
			P.arcs.append({"pts": pts, "t": 0.16})
			P.son.emit("tesla", 1.0)
		"min":
			if s.cd > 0.0 or P.mines.size() > 90: return
			s.cd = L.cd
			P.mines.append({"p": s.p - s.dir() * 30.0, "z": L.z, "d": L.d, "sol": L.has("sol"), "t": 0.0, "f": false})
		"bar", "aci", "gaz":
			var e := cible(s.p, R)
			if e == null: return
			s.ta = Outil.tourne(s.ta, (e.p - s.p).angle(), 7 * dt)
			if s.cd > 0.0: return
			s.cd = L.cd
			for i in int(L.n):
				var o := e
				if i:
					var autre := cible(s.p, R, func(q): return q != e and randf() < 0.5)
					if autre: o = autre
				var w := 60.0 if i else 10.0
				P.elem.lob(s, o, Outil.hasard(w), L)
			P.puff("fum", s.p + Outil.cap(s.ta) * 22.0, 5, 0.4, {"z": 24.0, "gr": 12.0})
			P.son.emit("lance", 1.0)
		"azo":
			var e := cible(s.p, R, func(q): return q.glace <= 0.0)
			if e == null: e = cible(s.p, R)
			if e == null: return
			s.ta = Outil.tourne(s.ta, (e.p - s.p).angle(), 7 * dt)
			while s.cd <= 0.0:
				s.cd += L.cd
				if P.bal.size() > 400: continue
				var b := s.ta + randf_range(-0.15, 0.15)
				var q := balle("azo", s.p + Outil.cap(b) * 24.0, Outil.cap(b) * randf_range(310, 380), L.d, R / 350.0, "azo", 13)
				q.perce = 99
				q.gel = L.gel
				q.nova = L.has("nova")
		"har":
			P.elem.harponne(s, L, R, dt)
		"dro":
			_drones(s, L, R, dt)


func _scies(s: Engin, L: Dictionary, dt: float) -> void:
	s.rot += 22 * dt
	s.tic -= dt
	s.chaud -= dt
	if s.chaud > 0.0 and randf() < dt * 40:
		P.puff("feu", s.p + s.cote_droit() * 17.0 * L.r / 44.0 * [-1.0, 1.0].pick_random() + Outil.hasard(9), randf_range(5, 9), 0.28, {"z": 8.0, "vz": 40.0, "a": 0.95})
	if s.tic <= 0.0:
		s.tic = 0.12
		if P.pools.any(func(q): return not q.mal and q.p.distance_to(s.p) < q.r + L.r):
			s.chaud = 4.0
			P.elem.decouvre("Scies ardentes", s.p)
		for e in P.ens.duplicate():
			if e.mort or e.p.distance_to(s.p) >= L.r + e.r: continue
			if e.feu > 0.0 and s.chaud <= 0.0:
				s.chaud = 4.0
				P.elem.decouvre("Scies ardentes", s.p)
			var h := s.chaud > 0.0
			P.blesse(e, L.d * 0.12 * P.m.rate * (1.5 if h else 1.0), "sci", {"tic": 1, "feu": 7.0 if h else 0.0})
			P.etincelles(s.p.lerp(e.p, 0.7), 2)
	if L.has("jet") and s.cd <= 0.0:
		var e := cible(s.p, 360 * P.m.range)
		if e:
			s.cd = 1.5
			var a := vise(s.p, e, 380)
			for o in [-0.22, 0.22]:
				var q := balle("lame", s.p, Outil.cap(a + o) * 380.0, 45, 1.2, "sci", 14)
				q.perce = 99
				q.feu = 7.0 if s.chaud > 0.0 else 0.0


func _drones(s: Engin, L: Dictionary, R: float, dt: float) -> void:
	while s.drones.size() < int(L.n):
		s.drones.append({"p": s.p, "a": 0.0, "cd": randf() * 0.5, "ph": randf() * TAU})
	for i in s.drones.size():
		var d := s.drones[i]
		var e := cible(d.p, 210 * P.m.range, func(q): return q.p.distance_to(s.p) < R)
		if e == null: e = cible(s.p, R)
		d.ph += 2.2 * dt
		d.cd -= dt * P.m.rate
		var but: Vector2 = (e.p if e else s.p) + Outil.cap(d.ph + i * TAU / L.n) * (72.0 + e.r if e else 46.0)
		var q: float = maxf(1.0, but.distance_to(d.p))
		d.p += (but - d.p) / q * minf(q * 5.0, 520.0) * dt
		d.a = Outil.tourne(d.a, (e.p - d.p).angle() if e else s.a, 9 * dt)
		if e and d.cd <= 0.0 and e.p.distance_to(d.p) < 200.0:
			d.cd = L.cd * randf_range(0.9, 1.1)
			var b := vise(d.p, e, 560) + randf_range(-0.05, 0.05)
			balle("b", d.p + Outil.cap(b) * 8.0, Outil.cap(b) * 560.0, L.d, 0.42, "dro", 7)
			P.son.emit("tir", 0.35)
		if L.has("rec"):
			for g in P.gems:
				if g.k == "xp" and not g.tire and g.p.distance_to(d.p) < 75.0:
					g.tire = true


func toit(dt: float) -> void:
	var c := P.cab
	c.cd -= dt * P.m.rate
	var e := cible(c.p, 300 * P.m.range)
	if e == null:
		c.ta = Outil.tourne(c.ta, c.a, 4 * dt)
		return
	var a := vise(c.p, e, 600)
	c.ta = Outil.tourne(c.ta, a, 12 * dt)
	if c.cd <= 0.0:
		c.cd = 0.27
		var b := a + randf_range(-0.03, 0.03)
		balle("b", c.p + Outil.cap(b) * 20.0, Outil.cap(b) * 600.0, 7.0 * P.m.gun, 300 * P.m.range / 600.0 + 0.1, "gun")
		P.son.emit("tir", 0.5)


func projectiles(dt: float) -> void:
	for b in P.bal.duplicate():
		b.vie -= dt
		if b.k == "roq":
			if b.c == null or b.c.mort:
				b.c = cible(b.p, 420)
			var a: float = b.v.angle()
			if b.c:
				a = Outil.tourne(a, (b.c.p - b.p).angle(), 7 * dt)
			b.v = Outil.cap(a) * minf(480.0, b.v.length() + 420.0 * dt)
			if randf() < dt * 40:
				P.puff("fum", b.p, 3, 0.5, {"z": 20.0, "gr": 6.0, "a": 0.4})
		var jet: bool = b.k == "fla" or b.k == "azo"
		if jet:
			b.v *= 1.0 - 1.3 * dt
		b.p += b.v * dt
		b.fini = b.vie <= 0.0
		if not b.fini:
			_touche(b, jet)
		if not b.fini and not jet:
			for o in P.objets(b.p, 4):
				if o.bar and o.p.distance_to(b.p) < 13.0:
					P.baril(o)
					b.fini = b.k != "lame"
					break
		if b.fini:
			if b.z > 0.0:
				P.boum(b.p, b.z)
				P.zone(b.p, b.z, b.d, b.src)
				for i in b.cer:
					P.feu_au_sol(b.p + Outil.cap(i * TAU / b.cer) * b.z * 0.8, 28, 3.6, 20, "can", true)
			if b.sol:
				P.feu_au_sol(b.p, 28, 2.6, 16, "fla", true)
	P.bal = P.bal.filter(func(b: Balle): return not b.fini)


func _touche(b: Balle, jet: bool) -> void:
	var rr := 8.0 + 16.0 * (1.0 - b.vie / b.maxi) if jet else b.r
	for e in P.ens.duplicate():
		if e.mort or e.p.distance_squared_to(b.p) > (e.r + rr) * (e.r + rr) or b.vus.has(e):
			continue
		if b.perce > 0:
			b.vus[e] = true
		if b.z > 0.0:
			b.fini = true
			return
		P.blesse(e, b.d, b.src, {"k": b.v.normalized() * 26.0, "feu": b.feu, "tic": 1 if jet else 0})
		if b.k == "b":
			P.etincelles(b.p, 2)
		if b.gel > 0.0:
			P.elem.gele(e, b.gel, b.nova)
		if b.fuit > 0.0 and not e.mort:
			if e.fuit <= 0.0:
				e.fuit_d = 20.0
			e.fuit = 4.0
			e.fuit_k = b.fuit
		if e.acide > 0.0 and b.k == "b":        # un blindage rongé n'arrête plus les balles
			b.vus[e] = true
			P.elem.decouvre("Blindage percé", e.p)
			continue
		b.perce -= 1
		if b.perce < 0:
			b.fini = true
			return
