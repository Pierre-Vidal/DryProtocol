extends SceneTree
## Un robot qui triche : il tourne en rond au même endroit sans jamais partir. Combien de temps tient-il ?
##   godot --headless --path godot --script res://essais/rond.gd -- [graines=1,2] [garage=0.5] [rayon=230]

func _init() -> void:
	var opt := {"graines": "1", "garage": "0.5", "rayon": "230"}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		opt[q[0]] = q[1] if q.size() > 1 else "1"
	for g in opt.graines.split(","): _joue(int(g), float(opt.garage), float(opt.rayon))
	quit()


func _joue(graine: int, part: float, R: float) -> void:
	seed(graine)
	var P := Partie.new("jeu", false, true, false, graine)
	var G := Garage.new()
	G.garde = false
	for id in Garage.LISTE: G.niveaux[id] = roundi(Garage.LISTE[id][3] * part)
	G.equipe(P)
	P.choix_a_faire.connect(func():
		while P.attente or P.coffre:
			Choix.propose(P).pick_random().f.call()
			if P.attente: P.attente -= 1
			else: P.coffre -= 1)
	P.depart = true
	Choix.propose(P).pick_random().f.call()
	P.depart = false
	var k: Carte = P.terrain
	var cases := k.noeuds.keys().filter(func(c): return not k.lieux.has(c) and c != Carte.DEPART and k.loin_de(Carte.DEPART, c) <= 3)
	cases.sort()
	var m: Vector2 = k.noeuds[cases[graine % cases.size()]]
	P.pose_camion(Vector3(m.x + R, m.y, PI / 2.0))
	P.ici = Carte.case_de(P.cab.p)
	var debut := Time.get_ticks_msec()
	while P.mode == "jeu" and P.t < 400.0 and Time.get_ticks_msec() - debut < 26000:
		P.cmd_vise = m + Outil.cap((P.cab.p - m).angle() + 0.5) * R
		P.maj(1.0 / 30.0)
	print("graine %d : en rond pendant %s%s, %d épaves" % [graine, Outil.duree(P.t), " (toujours vivant)" if P.mode == "jeu" else "", P.kills])
