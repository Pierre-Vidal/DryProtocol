extends SceneTree
## Vérifie beaucoup de cartes tirées au sort et leurs missions, sans affichage :
##   godot --headless --path godot --script res://essais/monde.gd -- 1 40      (graines 1 à 40)

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var rates := 0
	var routes := {}
	var de := int(a[0]) if a.size() > 0 else 1
	var jusqua := int(a[1]) if a.size() > 1 else 10
	for g in range(de, jusqua + 1):
		seed(g * 7919)
		rates += _verifie(g, routes)
	print("%d cartes, %d routes différentes, %d échec(s)" % [jusqua - de + 1, routes.size(), rates])
	quit(mini(rates, 1))


func _verifie(g: int, routes: Dictionary) -> int:
	var rates := 0
	var P := Partie.new("jeu", false, true)
	var k: Carte = P.terrain
	var M := P.missions
	routes[" ".join(k.etapes.map(func(c): return Carte.nom(c)))] = true
	for id in Lieux.TOUS:
		var l: Dictionary = Lieux.TOUS[id]
		var c := Lieux.centre(id)
		var pb := []
		if k.route.has(l.case): pb.append("la route passe dessus")
		if M._gene(Lieux.place(id), 60.0) and k.falaise(Lieux.place(id).x, Lieux.place(id).y) > 0: pb.append("personnage dans la roche")
		for q in l.decor + l.murs.map(func(m): return ["", m[0], m[1], 0, m[2], 2]):
			for i in 8:
				var p: Vector2 = c + Vector2(q[1], q[2]) + Outil.cap(i * PI / 4) * maxf(50.0, q[4])
				if k.falaise(p.x, p.y) > 0.0:
					pb.append("%s (%d, %d) dans la roche" % [q[0], q[1], q[2]])
					break
		M.accepte(id)
		for q in M.points:
			if k.falaise(q.p.x, q.p.y) > 0.0: pb.append("point %s dans la roche" % q.k)
			if k.loin_de(Carte.DEPART, l.case) > 9: pb.append("trop loin du départ")
			if k.loin_de(l.case, Carte.case_de(q.p)) > 4: pb.append("point à %d cases" % k.loin_de(l.case, Carte.case_de(q.p)))
		if pb: print("graine ", g, " %s %s %s : à %d cases du départ, %d passages, %d points (%s)  %s" % ["ECHEC " if pb else "OK    ", Carte.nom(l.case), l.nom, k.loin_de(Carte.DEPART, l.case), k.passages(l.case).size(), M.points.size(), ", ".join(M.points.map(func(q): return Carte.nom(Carte.case_de(q.p)))), ", ".join(pb)])
		rates += int(not pb.is_empty())
	P.libere()
	return rates
