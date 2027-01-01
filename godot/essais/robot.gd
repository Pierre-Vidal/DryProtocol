extends SceneTree
## Joue des parties sans affichage pour repérer les erreurs :
##   godot --headless --path godot --script res://essais/robot.gd -- graine=1 duree=300 [toutes] [physique] [aventure] [mortel]

func _init() -> void:
	var opt := {"graine": "1", "duree": "300"}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		opt[q[0]] = q[1] if q.size() > 1 else "1"
	seed(int(opt.graine))
	var P := Partie.new("jeu", opt.has("physique"), opt.has("aventure"))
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
	var lents := []
	var pas := 0
	var vus := 0                    # ennemis en vie, additionnés à chaque pas
	var nez := 0                    # dont le nez contre une falaise
	var pres := 0                   # dont près du camion
	while P.t < float(opt.duree) and P.mode == "jeu" and Time.get_ticks_msec() - debut < 45000:
		if opt.has("aventure"): _suit_piste(P)
		# tourne en grands cercles, fonce de temps en temps, et ne meurt pas
		else: P.cmd_tourne = 1.0 if fmod(P.t, 24.0) < 3.0 else 0.25 if fmod(P.t, 7.0) < 4.0 else -0.3
		P.cmd_nitro = fmod(P.t, 9.0) < 1.5
		if not opt.has("mortel"): P.cab.hp = P.cab.maxi
		var u := Time.get_ticks_usec()
		P.maj(1.0 / 30.0)
		u = Time.get_ticks_usec() - u
		if u > 25000: lents.append("%.1f s : %d ms" % [P.t, u / 1000])
		pire = maxi(pire, u)
		pas += 1
		if P.aventure:
			for e in P.ens:
				var q := e.p + e.dir() * (e.r + 6.0)
				vus += 1
				if P.terrain.falaise(q.x, q.y) > 0.06: nez += 1
				if e.p.distance_to(P.cab.p) < 350.0: pres += 1
	var ms := (Time.get_ticks_msec() - debut) / float(pas)
	print("graine %s : %s jouées, mode %s, gagné %s, niveau %d, %d remorques, %d épaves, %d choix, %.2f ms par pas (pire %.1f)" % [opt.graine, Outil.duree(P.t), P.mode, P.gagne, P.lvl, P.rem.size(), P.kills, etat.choix, ms, pire / 1000.0])
	if not lents.is_empty(): print("   pas lents : ", ", ".join(lents))
	print("   ", ", ".join(etat.ban), ", argent ", roundi(P.argent))
	if P.aventure: print("   découvertes : ", P.decouvertes.keys())
	if P.aventure: print("   cases : ", ", ".join(P.vues.keys().map(func(c): return Carte.nom(c))), ", dans la roche : %d pas, bloqué : %d pas" % [roche, bloque])
	if vus: print("   ennemis : %.1f en moyenne, nez contre une falaise %.1f %% du temps, près du camion %.0f %%" % [vus / float(pas), 100.0 * nez / vus, 100.0 * pres / vus])
	print("   combos : ", ", ".join(P.connus.keys()))
	print("   dégâts : ", P.degats_par.keys())
	P.libere()
	quit()


# ---------------- aventure : va de passage en passage en suivant les pistes ----------------
var R := {"but": []}
var roche := 0
var bloque := 0
var avant := Vector2.ZERO

func _suit_piste(P: Partie) -> void:
	suit(P, R)
	var k: Carte = P.terrain
	if k.falaise(P.cab.p.x, P.cab.p.y) > 0.3: roche += 1
	if P.cab.p.distance_to(avant) < 1.0: bloque += 1
	avant = P.cab.p


## Conduit le camion. R.but : les points par où il doit passer.
static func suit(P: Partie, r: Dictionary) -> void:
	var k: Carte = P.terrain
	var but: Array = r.but
	if but.is_empty():
		var c := P.ici
		var l := k.passages(c)
		var neufs := l.filter(func(q): return not P.vues.has(q.vers))
		var q: Dictionary = (l if neufs.is_empty() else neufs).pick_random()
		var t := k.trace(c, q, 12)
		t.reverse()
		but.append_array(Array(t))
		for z in P.missions.petites.liste:      # il fait un détour par ce qu'il y a à découvrir
			if not z.fait and Carte.case_de(z.p) == c: but.push_front(z.p)
		but.append(q.p - q.n * 200.0)
		for s in k.passages(q.vers):
			if s.p.distance_to(q.p) < 1.0:
				but.append_array(Array(k.trace(q.vers, s, 12)))
	while not but.is_empty() and P.cab.p.distance_to(but[0]) < 130.0: but.pop_front()
	P.cmd_tourne = 0.0
	P.cmd_vise = but[0] if not but.is_empty() else Vector2.INF
