extends SceneTree
## Mesure la difficulté de l'aventure : un robot qui peut mourir joue plusieurs déserts.
##   godot --headless --path godot --script res://essais/defi.gd -- graines=1,2 [garage=0.5] [combat]
## garage : part des améliorations achetées (0 à 1). combat : il ne meurt pas, et on mesure le Léviathan.

func _init() -> void:
	var opt := {"graines": "1", "garage": "0", "duree": "600"}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		opt[q[0]] = q[1] if q.size() > 1 else "1"
	for g in opt.graines.split(","): _joue(int(g), float(opt.garage), opt.has("combat"), float(opt.duree))
	quit()


func _joue(graine: int, part: float, combat: bool, duree: float) -> void:
	seed(graine)
	var P := Partie.new("jeu", false, true, false, graine)
	var G := Garage.new()
	G.garde = false
	for id in Garage.LISTE: G.niveaux[id] = roundi(Garage.LISTE[id][3] * part)
	G.equipe(P)
	P.depart = true
	P.choix_a_faire.connect(func():
		while P.attente or P.coffre:
			Choix.propose(P).pick_random().f.call()
			if P.attente: P.attente -= 1
			else: P.coffre -= 1)
	Choix.propose(P).pick_random().f.call()
	P.depart = false
	var robot = load("res://essais/robot.gd")
	var R := {"but": []}
	var boss := []                  # [début, durée, dégâts reçus]
	var debut := Time.get_ticks_msec()
	var pas := 0
	var suivi := {"pas": 0, "loin": 0, "roche": 0, "arret": 0, "retours": -1, "charge": 0, "sonne": 0, "et": "", "p": Vector2.ZERO}
	var foule := 0
	var campe := 0
	while P.t < duree and P.mode == "jeu" and Time.get_ticks_msec() - debut < 50000:
		robot.suit(P, R)
		P.cmd_nitro = fmod(P.t, 9.0) < 1.5
		if combat:
			if not P.boss.is_empty() and not boss.is_empty(): boss[-1][2] += P.cab.maxi - P.cab.hp
			P.cab.hp = P.cab.maxi
		var la := not P.boss.is_empty()
		P.maj(1.0 / 30.0)
		pas += 1
		foule = maxi(foule, P.ens.size())
		campe += int(P.hostiles.campe > 0.0)
		if not la and not P.boss.is_empty(): boss.append([P.t, 0.0, 0.0])
		if not P.boss.is_empty():
			var h: Engin = P.boss.head
			var d := h.p.distance_to(P.cab.p)
			suivi.pas += 1
			suivi.loin += int(d > P.vue_r)
			suivi.roche += int(P.terrain.falaise(h.p.x, h.p.y) > 0.3)
			suivi.arret += int(h.v > 60.0 and h.p.distance_to(suivi.p) < 0.8)
			if h.p.distance_to(suivi.p) > 200.0: suivi.retours += 1
			if P.boss.et != suivi.et and P.boss.et in ["charge", "sonne"]: suivi[P.boss.et] += 1
			suivi.et = P.boss.et
			suivi.p = h.p
		if not P.boss.is_empty(): boss[-1][1] = P.t - boss[-1][0]
	print("graine %d : %s, niveau %d, %d wagons, %d épaves, Léviathans abattus %d %s %s, foule %d, %.1f ms par pas, tourne en rond %d %% du temps" % [graine, Outil.duree(P.t), P.lvl, P.rem.size(), P.kills, P.cycle, boss.map(func(b): return "à %s pendant %d s, dégâts %d" % [Outil.duree(b[0]), b[1], b[2]]), "" if P.mode != "jeu" else "(vivant)", foule, (Time.get_ticks_msec() - debut) / float(pas), 100 * campe / pas])
	if suivi.pas: print("   Léviathan : loin %d %% du temps, dans la roche %d %%, bloqué %d %%, revenu %d fois, %d charges, %d contre une falaise" % [100 * suivi.loin / suivi.pas, 100 * suivi.roche / suivi.pas, 100 * suivi.arret / suivi.pas, suivi.retours, suivi.charge, suivi.sonne])
	P.libere()
