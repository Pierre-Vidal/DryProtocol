extends Node
## Joue toute seule et prend des photos : godot --path godot res://essais/photos.tscn -- scene=menu|jeu|boss|choix|tempete|aventure|carte|garage|depart|lieu|parle (qui=azo...) t=60 sortie=C:/x

func _ready() -> void:
	var o := {"scene": "jeu", "t": "60", "sortie": "user://", "graine": "1", "n": "3", "remorques": ""}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		o[q[0]] = q[1]
	var j = load("res://principal.tscn").instantiate()
	add_child(j)
	j.essai = true
	j.set_process(false)
	j.sons.muet = true
	seed(int(o.graine))
	j.garage.garde = false
	if o.scene in ["garage", "depart"]:
		if o.scene == "depart": j.lance()
		else:
			j.garage.argent = 540
			j.garage.niveaux = {"bli": 3, "v8": 1, "lv": 2}
			j._action("garage")
		for i in 30: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png("%s/%s.png" % [o.sortie, o.scene])
		get_tree().quit()
		return
	if o.scene != "menu":
		j.lance(false, o.scene in ["aventure", "carte", "lieu", "parle"])
		j.cartes[0].f.call()
		j.P.depart = false
		j.P.mode = "jeu"
		j.ui.montre("")
		if o.remorques != "":
			j.P.rem.clear()
			for r in o.remorques.split("+"): j.P.ajoute(r.substr(0, 3), int(r.substr(3)), true)
	var P: Partie = j.P
	if o.scene in ["lieu", "parle"]:
		await _lieux(j, o)
		return
	P.bot = true
	if o.scene == "boss":
		P.t = 238
		P.hostiles.evt = 6
	elif float(o.t) > 0 and o.scene != "menu":
		P.t = float(o.t) - 14
		for q in [2, 60, 115, 155, 195, 232]: if P.t > q: P.hostiles.evt += 1
	if o.scene == "tempete": P.tempete = 99
	var route := []
	if P.aventure:             # roule sur la route
		P.bot = false
		var k: Carte = P.terrain
		for c in k.route.keys().slice(0, 6): route.append_array(Array(k.route[c]))
		route = route.slice(int(o.get("de", "16")))
		P.cab.p = route.pop_front()
		P.cab.a = (route[0] - P.cab.p).angle()
		P.path.clear()
		for i in range(420, 0, -1): P.path.append(P.cab.p - P.cab.dir() * i * P.PAS)
		P.cam = P.cab.p
		j.rendu.branche(P)
	var vise := P.t + (22.0 if o.scene == "boss" else 14.0)
	var temps := []
	for i in int(o.n):
		var fin := P.rt + (14.0 if i == 0 else 2.5)
		while P.rt < fin:
			if P.mode == "choix": j._prend(0); if P.mode == "choix": P.mode = "jeu"; P.attente = 0; P.coffre = 0; j.ui.montre("")
			if P.mode != "menu": P.cab.hp = maxf(P.cab.hp, P.cab.maxi * 0.6)
			P.cmd_tourne = 0
			while route.size() > 1 and P.cab.p.distance_to(route[0]) < 130.0: route.pop_front()
			if not route.is_empty(): P.cmd_vise = route[0]
			var u := Time.get_ticks_usec()
			if fin - P.rt < 1.2:
				j.avance(1.0 / 60.0)
				temps.append(Time.get_ticks_usec() - u)
				await get_tree().process_frame
			else:
				P.maj(1.0 / 60.0)
		if o.scene == "carte":
			if P.mode == "choix": P.mode = "jeu"; P.attente = 0; j.ui.montre("")
			P.missions.accepte("azo")
			P.missions.etat.sci = Missions.FINIE
			for v in 16:
				var q: Vector2i = P.vues.keys()[-1]
				var l = P.terrain.passages(q).filter(func(x): return not P.vues.has(x.vers))
				if not l.is_empty(): P.vues[l.pick_random().vers] = true
			j.carte()
			for k in 20: await get_tree().process_frame
		if o.scene == "choix":
			P.attente = 1
			j.ouvre_choix()
			for k in 20: await get_tree().process_frame
		elif o.scene == "fin":
			P.gagne = true; P.mode = "fin"; j.ui.ouvre_fin(P, true)
			for k in 5: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s_%d.png" % [o.sortie, o.scene, o.graine, i])
	temps.sort()
	print("%s : code %.1f ms par image (médiane), %.1f (pire 5 %%), %d ennemis, %d particules, %d img/s" % [o.scene, temps[temps.size() / 2] / 1000.0, temps[int(temps.size() * 0.95)] / 1000.0, P.ens.size(), P.part.size(), Engine.get_frames_per_second()])
	get_tree().quit()


## Une photo de chaque lieu demandé (qui=azo+dro+...), mission=1 pour lancer sa mission.
func _lieux(j, o: Dictionary) -> void:
	var P: Partie = j.P
	for id in (Lieux.TOUS.keys() if not o.has("qui") else o.qui.split("+")):
		if o.has("mission"): P.missions.accepte(id)
		for q in P.missions.loin: P.missions.loin[q] = false
		P.cab.p = Lieux.centre(id) + Vector2(-60, 330)
		P.cab.a = 0.0
		P.path.clear()
		for i in range(420, 0, -1): P.path.append(P.cab.p - P.cab.dir() * i * P.PAS)
		P.cam = Lieux.centre(id) + Vector2(0, 110)
		P.ens.clear()
		j.rendu.branche(P)
		j.rendu.cam_h = 0.0
		for i in 60:
			P.cab.p = Lieux.centre(id) + Vector2(-60, 330)
			P.missions._ambiance(1.0 / 60.0)
			P._particules(1.0 / 60.0)
			P.rt += 1.0 / 60.0
			P.cam = Lieux.centre(id) + Vector2(0, 110)
			P.vues[Lieux.TOUS[id].case] = true
			j.rendu.maj(1.0 / 60.0)
			j.ui.maj(P, 1.0 / 60.0)
			await get_tree().process_frame
		if o.scene == "parle":
			if o.has("fini"):
				P.missions.accepte(id)
				P.missions.etat[id] = Missions.A_RENDRE
			j._rencontre(id)
			for i in 20: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [o.sortie, o.scene, id])
	get_tree().quit()
