extends SceneTree
## Vérifie la carte du hub sans affichage : tout le monde est accessible, et le camion ne reste coincé nulle part.
##   godot --headless --path godot --script res://essais/hub_conduite.gd

func _init() -> void:
	seed(5)
	var rates := 0
	var P := Partie.new("jeu", false, false, true)
	var H := P.hub
	P.essaim = null                # sans les drones de la Reine, qui ont leur propre essai
	# partout où le camion peut aller depuis le départ
	const PAS := 24.0
	var n := Vector2i((H.taille() / PAS).floor())
	var libre := func(c: Vector2i) -> bool:
		if c.x < 1 or c.y < 1 or c.x >= n.x - 1 or c.y >= n.y - 1: return false
		var p := (Vector2(c) + Vector2(0.5, 0.5)) * PAS
		if H.falaise(p.x, p.y) > 0.0: return false
		for i in range(-1, 2):
			for j in range(-1, 2):
				for o in H.tuiles.get(Vector2i((p / Partie.TUILE).floor()) + Vector2i(i, j), []):
					if o.dur == 2 and not o.mort and o.p.distance_to(p) < o.r + 26.0: return false
		return true
	# avant de casser les planches : seulement le mécano
	var tour := func() -> Dictionary:
		var l := {}
		var f := [Vector2i((Vector2(H.depart.x, H.depart.y) / PAS).floor())]
		l[f[0]] = true
		while f.size():
			var c: Vector2i = f.pop_back()
			for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				if not l.has(c + d) and libre.call(c + d):
					l[c + d] = true
					f.append(c + d)
		return l
	var pres := func(l: Dictionary, p: Vector2, r: float) -> bool: return l.keys().any(func(c): return ((Vector2(c) + Vector2(0.5, 0.5)) * PAS).distance_to(p) < r)
	var debut_: Dictionary = tour.call()
	for id in H.gens.keys() + ["sortie"]:
		var p: Vector2 = H.sortie if id == "sortie" else H.gens[id].p
		if pres.call(debut_, p, 150.0) != (id == "mecano"):
			rates += 1
			print("ECHEC  derrière les planches, on ne doit voir que le mécano : ", id)
	H.casse(H.barriere())
	var vus: Dictionary = tour.call()
	for id in H.gens.keys() + ["sortie"]:
		var p: Vector2 = H.sortie if id == "sortie" else H.gens[id].p
		var r := Hub.RSORTIE * 0.7 if id == "sortie" else Hub.VOIX * 0.8
		var ok := vus.keys().any(func(c): return ((Vector2(c) + Vector2(0.5, 0.5)) * PAS).distance_to(p) < r)
		if not ok:
			rates += 1
			print("ECHEC  impossible d'aller voir : ", id)
	# fonce au hasard un peu partout
	var places := vus.keys()
	var coince := 0
	var dedans := 0
	var debut := Time.get_ticks_msec()
	var essais := 0
	while essais < 160 and Time.get_ticks_msec() - debut < 40000:
		essais += 1
		P.cab.p = (Vector2(places.pick_random()) + Vector2(0.5, 0.5)) * PAS
		P.cab.a = randf() * TAU
		P.cab.v = 100.0
		P.cmd_vise = Vector2.INF
		P.cmd_tourne = [0.0, 0.0, 0.4, -0.4].pick_random()
		P.path.clear()
		for i in range(420, 0, -1): P.path.append(P.cab.p - P.cab.dir() * i * P.PAS)
		var pose := 0
		var a := P.cab.p
		for i in 60 * 7:
			P.maj(1.0 / 60.0)
			P.mode = "jeu"
			if P.cab.p.distance_to(a) > 40.0:
				a = P.cab.p
				pose = 0
			else: pose += 1
			if pose == 180: break
			if H.falaise(P.cab.p.x, P.cab.p.y) >= 0.9 or not Rect2(Vector2.ZERO, H.taille()).has_point(P.cab.p): dedans += 1
		if pose >= 180:
			# un joueur, lui, tourne le volant : est-ce qu'il s'en sort ?
			var q0 := P.cab.p
			var sorti := false
			for sens in [1.0, -1.0]:
				for i in 60 * 3:
					P.cmd_tourne = sens
					P.maj(1.0 / 60.0)
					P.mode = "jeu"
					if P.cab.p.distance_to(q0) > 90.0: sorti = true
				if sorti: break
			if not sorti: coince += 1
			print("       arrêté vers ", q0.round(), ", sorti en tournant" if sorti else ", COINCÉ")
	print("%d cases accessibles, %d essais, %d coincés, %d pas dans la roche" % [vus.size(), essais, coince, dedans])
	if coince > 0 or dedans > 0: rates += 1
	print("%d échec(s)" % rates)
	quit(rates)
