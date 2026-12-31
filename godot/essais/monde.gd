extends SceneTree
## Vérifie des grandes cartes tirées au sort, leurs endroits et leurs missions, sans affichage :
##   godot --headless --path godot --script res://essais/monde.gd -- 1 4      (graines 1 à 4)

const PAS := 60.0


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rates := 0
	var de := int(a[0]) if a.size() > 0 else 1
	var jusqua := int(a[1]) if a.size() > 1 else 4
	for g in range(de, jusqua + 1):
		seed(g * 7919)
		rates += _verifie(g)
	print("%d cartes, %d échec(s)" % [jusqua - de + 1, rates])
	quit(mini(rates, 1))


func _verifie(g: int) -> int:
	var pb := []
	var P := Partie.new("jeu", false, true, false, g * 7919)
	var k: Carte = P.terrain
	var M := P.missions
	var bout: Vector2i = Lieux.BOUTS[k.ia]
	print("graine ", g, " : ", " | ".join(k.chemins.map(func(t): return " ".join(t.map(func(c): return Carte.nom(c))))), "  IA en ", Carte.nom(bout))
	for t in k.chemins:
		for c in t: if k.lieux.has(c): pb.append("une route traverse " + Carte.nom(c))
	for id in Lieux.ENDROITS:
		var c := Lieux.centre(id)
		for q in Lieux.ENDROITS[id].decor:
			var p: Vector2 = c + Vector2(q[1], q[2])
			for i in 8:
				if k.falaise(p.x + cos(i * PI / 4) * 60.0, p.y + sin(i * PI / 4) * 60.0) > 0.0:
					pb.append("%s : %s dans la roche" % [id, q[0]])
					break
	# partout où le camion peut aller depuis la porte du hub
	var n := Vector2i(Vector2(Carte.COLS, Carte.LIGNES) * Carte.CASE / PAS)
	var vus := {}
	var la := func(p: Vector2) -> Vector2i: return Vector2i(((p - Carte.ORIGINE) / PAS).floor())
	var solide := {}
	for t in M.decor:
		for o: Objet in M.decor[t]:
			if o.dur != 2 or o.r <= 0.0: continue
			var r := o.r + 22.0
			for x in range(-ceili(r / PAS), ceili(r / PAS) + 1):
				for y in range(-ceili(r / PAS), ceili(r / PAS) + 1):
					var v: Vector2i = la.call(o.p) + Vector2i(x, y)
					if (Carte.ORIGINE + (Vector2(v) + Vector2(0.5, 0.5)) * PAS).distance_to(o.p) < r: solide[v] = true
	var f := [la.call(k.pose)]
	vus[f[0]] = true
	while f.size():
		var c: Vector2i = f.pop_back()
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var v: Vector2i = c + d
			if vus.has(v) or solide.has(v) or v.x < 0 or v.y < 0 or v.x >= n.x or v.y >= n.y: continue
			var p := Carte.ORIGINE + (Vector2(v) + Vector2(0.5, 0.5)) * PAS
			if k.falaise(p.x, p.y) > 0.0: continue
			vus[v] = true
			f.append(v)
	var pres := func(p: Vector2, r: float) -> bool:
		for x in range(-6, 7):
			for y in range(-6, 7):
				var v: Vector2i = la.call(p) + Vector2i(x, y)
				if vus.has(v) and (Carte.ORIGINE + (Vector2(v) + Vector2(0.5, 0.5)) * PAS).distance_to(p) < r: return true
		return false
	for id in Lieux.ENDROITS: if not pres.call(Lieux.centre(id) + Vector2(0, 300), 200.0): pb.append("impossible d'aller à " + id)
	for c in [Carte.DEPART] + Lieux.BOUTS: if not pres.call(k.portes[c] + Vector2(0, 110), 150.0): pb.append("porte bouchée en " + Carte.nom(c))
	if M.petites.liste.size() < 16: pb.append("seulement %d trouvailles" % M.petites.liste.size())
	for q in M.petites.liste: if not pres.call(q.p, 60.0): pb.append("trouvaille inaccessible : %s en %s" % [q.id, Carte.nom(Carte.case_de(q.p))])
	for id in Lieux.TOUS:
		M.commence(id)
		for q in M.points: if not pres.call(q.p, 60.0): pb.append("%s : point inaccessible" % id)
		if M.zone().z > 0 and not pres.call(Vector2(M.zone().x, M.zone().y), 230.0): pb.append("%s : zone inaccessible" % id)
		var l := k.chemin_vers(k.pose, M.but())
		if l.size() < 4 or l[-1].distance_to(M.but()) > 1.0: pb.append("%s : pas de tracé" % id)
		P.detache()
	P.libere()
	for q in pb: print("ECHEC  ", q)
	return pb.size()
