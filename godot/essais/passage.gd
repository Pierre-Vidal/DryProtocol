extends SceneTree
## Vérifie que les ennemis passent partout où le camion passe. Le camion se gare à des endroits au hasard, souvent des passages étroits ou derrière des bâtiments ;
## des ennemis partent d'endroits où il pourrait aller, et doivent le rejoindre.
##   godot --headless --path godot --script res://essais/passage.gd -- [graine=1] [lieux=8] [etroit]
## etroit : le camion se met là où on n'arrive que par un passage étroit (ceux que l'ancienne grille de 60 croyait bouchés).

const PAS := 30.0


func _init() -> void:
	var o := {"graine": "1", "lieux": "8"}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		o[q[0]] = q[1] if q.size() > 1 else "1"
	seed(int(o.graine))
	var P := Partie.new("jeu", false, true, false, int(o.graine))
	var k: Carte = P.terrain
	var total := 0
	var ratees := []
	var temps := []
	var degages := 0
	var debut := Time.get_ticks_msec()
	var l: Array = Lieux.ENDROITS.keys()
	l.shuffle()
	for n in (400 if o.has("etroit") else int(o.lieux)):
		if total >= int(o.lieux) * 14: break
		if Time.get_ticks_msec() - debut > 50000: break
		# la moitié du temps dans un endroit construit, sinon n'importe où
		var c: Vector2 = Lieux.centre(l[n % l.size()]) + Outil.hasard(330) if n % 2 == 0 else k.noeuds.values().pick_random() + Outil.hasard(900)
		k.prepare(Rect2(c - Vector2(1800, 1800), Vector2(3600, 3600)))
		P.objets(c, 1900.0)
		var libre := _libres(P, c, o.has("etroit"))
		if libre.is_empty(): continue
		P.cab.p = libre[0]
		P.cab.v = 0.0
		P.ici = Carte.case_de(P.cab.p)
		P.cam = P.cab.p
		P.vue_r = 1000.0
		var fab = load("res://jeu/chemin.gd")
		P.hostiles.chemin = fab.new(P, P.cab.p) if P.hostiles.chemin.get("P") != null else fab.new(P.terrain, P.cab.p)
		P.ens.clear()
		var suivis := []
		for i in 14:
			var id: String = ["moto", "jeep", "kami", "brute", "elite"][i % 5]
			var q: Array = libre[1].pick_random()
			var e := P.hostiles.cree(id, q[0])
			e.fuite = -1.0
			suivis.append([e, q[1], 0.0, false])
		var t := 0.0
		while t < 24.0 and suivis.any(func(s): return not s[3]):
			P.t = 1.0
			P.cab.cd = 9.0
			P.cab.hp = P.cab.maxi
			P.rt += 1.0 / 30.0
			t += 1.0 / 30.0
			P.hostiles.spawn = 99.0
			P.hostiles.vague = 99.0
			P.hostiles.boss_t = 9999.0
			P.hostiles.maj(1.0 / 30.0)
			if P.has_method("_range_foule"): P._range_foule()
			P.eb.clear()
			P.tele.clear()
			for s in suivis:
				var e: Engin = s[0]
				if s[3]: continue
				if e.p.distance_to(P.cab.p) < (330.0 if e.id == "jeep" else 130.0):
					s[3] = true
					temps.append(t / maxf(0.5, s[1] / (e.vm * 0.9)))
					e.mort = true
				elif t > 23.9 or e.mort:
					s[3] = true
					ratees.append("%s en %s, chemin %d, encore à %d, pos (%d, %d), camion (%d, %d)" % [e.id, Carte.nom(Carte.case_de(e.p)), s[1], e.p.distance_to(P.cab.p), e.p.x, e.p.y, P.cab.p.x, P.cab.p.y])
			if t > 23.9: break
		total += suivis.size()
	temps.sort()
	if P.hostiles.get("degages") != null: degages = P.hostiles.degages
	print("graine %s : %d ennemis, %d n'arrivent pas (%.1f %%), durée : %.2f fois le plus court au milieu, %.2f pour le plus lent sur 20, dégagés %d fois" % [o.graine, total, ratees.size(), 100.0 * ratees.size() / maxf(1, total), temps[temps.size() / 2], temps[int(temps.size() * 0.95)], degages])
	for q in ratees.slice(0, 5): print("   ", q)
	P.libere()
	quit(0 if ratees.is_empty() else 1)


## Un endroit pour le camion, et ceux d'où il peut venir : [où, [[point, longueur du chemin]]]. La règle est celle du camion.
func _libres(P: Partie, c: Vector2, etroit := false) -> Array:
	var bouche := func(p: Vector2) -> bool:
		if P.terrain.falaise(p.x, p.y) >= 0.06: return true
		for o in P.objets(p, 130.0): if o.dur == 2 and o.r > 0.0 and o.p.distance_to(p) < o.r + 19.0: return true
		return false
	var a := Vector2.INF
	for i in 60:
		var p := c + Outil.hasard(40.0 + i * 8.0)
		if Carte.dedans(Carte.case_de(p)) and not bouche.call(p):
			a = (p / PAS).floor() * PAS + Vector2(PAS, PAS) / 2.0
			if not bouche.call(a): break
			a = Vector2.INF
	if a == Vector2.INF: return []
	var d := {Vector2i.ZERO: 0.0}
	var f := [Vector2i.ZERO]
	var t := 0
	while t < f.size() and t < 9000:
		var v: Vector2i = f[t]
		t += 1
		for q in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
			var w: Vector2i = v + q
			if d.has(w) or absi(w.x) > 48 or absi(w.y) > 48: continue
			if bouche.call(a + Vector2(w) * PAS): continue
			d[w] = d[v] + PAS
			f.append(w)
	if etroit:                     # les morceaux que l'ancienne grille croyait séparés
		var large := func(q: Vector2i) -> bool:
			var m := (Vector2(q) + Vector2(0.5, 0.5)) * 60.0
			if P.terrain.falaise(m.x, m.y) > 0.0: return false
			for v in [Vector2(20, 20), Vector2(-20, 20), Vector2(20, -20), Vector2(-20, -20)]:
				if P.terrain.falaise(m.x + v.x, m.y + v.y) > 0.06: return false
			return true
		var morceau := {}
		var parts := []
		for w in d:
			var g := Vector2i(((a + Vector2(w) * PAS) / 60.0).floor())
			if morceau.has(g) or not large.call(g): continue
			var ff := [g]
			morceau[g] = parts.size()
			var k := 0
			while k < ff.size() and k < 6000:
				for q in [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]:
					var w2: Vector2i = ff[k] + q
					if morceau.has(w2) or Vector2(w2).distance_to(a / 60.0) > 36.0 or not large.call(w2): continue
					morceau[w2] = parts.size()
					ff.append(w2)
				k += 1
			parts.append(ff.size())
		var bons := d.keys().filter(func(w):
			var g := Vector2i(((a + Vector2(w) * PAS) / 60.0).floor())
			return morceau.has(g) and parts[morceau[g]] >= 4 and parts[morceau[g]] < 400 and Vector2(w).length() < 22.0)
		if bons.is_empty(): return []
		var ici: Vector2i = bons.pick_random()
		var mien: int = morceau[Vector2i(((a + Vector2(ici) * PAS) / 60.0).floor())]
		var b := a + Vector2(ici) * PAS
		var ll := []
		for w in d:
			var p := a + Vector2(w) * PAS
			var g := Vector2i((p / 60.0).floor())
			if morceau.has(g) and morceau[g] != mien and p.distance_to(b) > 350.0 and p.distance_to(b) < 1100.0: ll.append([p, p.distance_to(b)])
		return [b, ll] if ll.size() > 100 else []
	var l := []
	for w in d:
		if Vector2(w).length() * PAS > 420.0 and Vector2(w).length() * PAS < 1350.0 and d[w] < 2600.0: l.append([a + Vector2(w) * PAS, a.distance_to(a + Vector2(w) * PAS) * 0.5 + d[w] * 0.5])
	return [a, l] if l.size() > 200 else []
