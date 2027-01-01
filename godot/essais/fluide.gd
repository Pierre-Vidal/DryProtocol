extends "res://essais/aventure.gd"
## Mesure la fluidité à l'écran avec beaucoup d'ennemis :
##   godot --path godot res://essais/fluide.tscn -- [foule=70] [secondes=8]


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		o[q[0]] = q[1] if q.size() > 1 else "1"
	get_window().size = Vector2i(1600, 900)
	get_window().position = Vector2i(-4000, 0)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	j = load("res://principal.tscn").instantiate()
	j.essai = true
	j.garage.garde = false
	add_child(j)
	j.sons.muet = true
	await images(4)
	j.garage.recommence()
	seed(5)
	pret()
	j.garage.remorque = "gat"
	j.garage.acquis = {"gat": true}
	j._pars()
	await images(3)
	if j.P.mode == "choix":
		j.P.depart = false
		j._ferme()
	var P: Partie = j.P
	P.bot = false
	for id in ["fla", "can", "tes", "roq", "gaz"]: P.ajoute(id, 5, true)
	P.cycle = 2
	P.t = 200.0
	P.hostiles.boss_t = 9999.0
	P.hostiles.vague = 9999.0
	va(P.cab.p + Vector2(0, 700), PI / 2.0)
	j.set_process(false)
	var robot = load("res://essais/robot.gd")
	var R := {"but": []}
	var jeu := []
	var dessin := []
	var tout := []
	var avant := Time.get_ticks_usec()
	var fin := Time.get_ticks_msec() + int(float(o.get("secondes", "8")) * 1000)
	while Time.get_ticks_msec() < fin:
		P.cab.hp = P.cab.maxi
		P.attente = 0
		P.coffre = 0
		while P.ens.size() < int(o.get("foule", "70")): P.hostiles.cree(["moto", "moto", "jeep", "kami", "brute", "mort"].pick_random(), P.hostiles.bord(0.5)).hp *= 4.0
		robot.suit(P, R)
		var u := Time.get_ticks_usec()
		P.maj(1.0 / 60.0)
		jeu.append(Time.get_ticks_usec() - u)
		u = Time.get_ticks_usec()
		j.rendu.maj(1.0 / 60.0)
		j.ui.maj(P, 1.0 / 60.0)
		dessin.append(Time.get_ticks_usec() - u)
		await get_tree().process_frame
		u = Time.get_ticks_usec()
		tout.append(u - avant)
		avant = u
	for q in [["jeu", jeu], ["dessin (script)", dessin], ["image entière", tout]]:
		var l: Array = q[1].slice(30)
		var m: float = l.reduce(func(a, b): return a + b, 0.0) / l.size() / 1000.0
		l.sort()
		print("%-16s %.2f ms, 1 sur 20 au-dessus de %.1f, pire %.1f" % [q[0], m, l[int(l.size() * 0.95)] / 1000.0, l[-1] / 1000.0])
	var gros := range(30, jeu.size()).filter(func(i): return jeu[i] > 9000)
	print("pas de jeu au-dessus de 9 ms : ", gros.map(func(i): return "%d:%.0f" % [i, jeu[i] / 1000.0]), " sur ", jeu.size())
	print("%d ennemis, %d dessins, %d objets affichés" % [P.ens.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)])
	if o.has("detail"):
		for q in [["caméra", func(): j.rendu._camera(0.01)], ["véhicules", j.rendu._vehicules], ["décor", j.rendu._decor], ["missions", j.rendu._missions], ["au sol", j.rendu._au_sol], ["tirs", j.rendu._tirs], ["particules", j.rendu._particules], ["éclairs", j.rendu._eclairs], ["tableau", func(): j.ui.maj(P, 0.01)], ["par-dessus", func(): j.ui.dessus.queue_redraw()]]:
			var u := Time.get_ticks_usec()
			for i in 30:
				for l in [j.rendu.marques, j.rendu.cubes, j.rendu.voiles, j.rendu.traits] + j.rendu.lots.values(): l.n = 0
				q[1].call()
			print("   %-12s %.2f ms" % [q[0], (Time.get_ticks_usec() - u) / 30000.0])
		print("   particules %d, débris %d, xp %d, tirs %d, figures %d, décor %d" % [P.part.size(), P.deb.size(), P.gems.size(), P.bal.size() + P.eb.size(), j.rendu.figs.size(), j.rendu.decor.size()])
		for q in [["ombres", func(v): j.rendu.soleil.shadow_enabled = v], ["ssao", func(v): j.rendu.env.ssao_enabled = v], ["lueur", func(v): j.rendu.env.glow_enabled = v], ["cubes", func(v): j.rendu.cubes.visible = v], ["traces", func(v): j.rendu.traces.visible = v], ["marques", func(v): j.rendu.marques.visible = v], ["sol", func(v): j.rendu.sol.visible = v], ["décor", func(v): for m in j.rendu.decor.values(): m.visible = v], ["figures", func(v): for m in j.rendu.figs.values(): m.visible = v], ["interface", func(v): j.ui.racine.visible = v], ["rien", func(_v): pass]]:
			q[1].call(false)
			await images(6)
			var u := Time.get_ticks_usec()
			await images(40)
			print("   sans %-10s image %.2f ms" % [q[0], (Time.get_ticks_usec() - u) / 40000.0])
			q[1].call(true)
	_sans_choix()
	for i in 40:
		P.attente = 0
		P.cab.hp = P.cab.maxi
		robot.suit(P, R)
		P.maj(1.0 / 60.0)
		_sans_choix()
		j.rendu.maj(1.0 / 60.0)
		if i == 20:
			for q in 3: P.boum(P.cab.p + Vector2(-150 + 150 * q, -170), 70)
		await images(1)
	await photo("fluide")
	get_tree().quit()
