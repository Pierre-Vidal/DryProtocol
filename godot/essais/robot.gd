extends SceneTree
## Joue des parties sans affichage pour repérer les erreurs :
##   godot --headless --path godot --script res://essais/robot.gd -- graine=1 duree=300 [toutes] [physique]

func _init() -> void:
	var opt := {"graine": "1", "duree": "300"}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		opt[q[0]] = q[1] if q.size() > 1 else "1"
	seed(int(opt.graine))
	var P := Partie.new("jeu", opt.has("physique"))
	P.depart = true
	var etat := {"choix": 0, "ban": []}
	P.banniere.connect(func(a, _b): etat.ban.append("%s %s" % [Outil.duree(P.t), a]))
	P.choix_a_faire.connect(func():
		while P.attente or P.coffre:
			var l := Choix.propose(P)
			assert(l.size() == 3)
			l.pick_random().f.call()
			etat.choix += 1
			if P.attente: P.attente -= 1
			else: P.coffre -= 1)
	Choix.propose(P)[0].f.call()
	P.depart = false
	if opt.has("toutes"):
		var ids := Reglages.REM.keys()
		for i in ids.size():
			if i % 2 == int(opt.graine) % 2 and P.rem.size() < 12: P.ajoute(ids[i], 5)
		P.m.dust = 9.0
	var debut := Time.get_ticks_msec()
	var pire := 0
	var pas := 0
	while P.t < float(opt.duree) and P.mode == "jeu" and Time.get_ticks_msec() - debut < 45000:
		# tourne en grands cercles, fonce de temps en temps, et ne meurt pas
		P.cmd_tourne = 1.0 if fmod(P.t, 24.0) < 3.0 else 0.25 if fmod(P.t, 7.0) < 4.0 else -0.3
		P.cmd_nitro = fmod(P.t, 9.0) < 1.5
		if not opt.has("mortel"): P.cab.hp = P.cab.maxi
		var u := Time.get_ticks_usec()
		P.maj(1.0 / 30.0)
		pire = maxi(pire, Time.get_ticks_usec() - u)
		pas += 1
	var ms := (Time.get_ticks_msec() - debut) / float(pas)
	print("graine %s : %s jouées, mode %s, gagné %s, niveau %d, %d remorques, %d épaves, %d choix, %.2f ms par pas (pire %.1f)" % [opt.graine, Outil.duree(P.t), P.mode, P.gagne, P.lvl, P.rem.size(), P.kills, etat.choix, ms, pire / 1000.0])
	print("   ", ", ".join(etat.ban))
	print("   combos : ", ", ".join(P.connus.keys()))
	print("   dégâts : ", P.degats_par.keys())
	P.libere()
	quit()
