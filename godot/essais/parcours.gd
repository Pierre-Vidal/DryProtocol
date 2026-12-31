extends Node
## Joue comme une vraie personne (clics et touches simulés), puis mesure la fluidité et la mémoire.
##   godot --path godot res://essais/parcours.tscn

var j
var rates := 0


func verifie(ok: bool, quoi: String) -> void:
	print(("OK     " if ok else "ECHEC  ") + quoi)
	if not ok: rates += 1


func images(n: int) -> void:
	for i in n: await get_tree().process_frame


func bouton(t: String) -> Button:
	for b in j.ui.racine.find_children("*", "Button", true, false):
		if b.is_visible_in_tree() and b.text.begins_with(t): return b
	return null


func clique(c: Control) -> void:
	var p := get_viewport().get_screen_transform() * c.get_global_rect().get_center()
	for e in [true, false]:
		var q := InputEventMouseButton.new()
		q.button_index = MOUSE_BUTTON_LEFT
		q.pressed = e
		q.position = p
		q.global_position = p
		Input.parse_input_event(q)
		await images(2)


func touche(k: Key, bas: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = bas
	Input.parse_input_event(e)


## Fonce tout droit dans une falaise, sous plusieurs angles : on ne doit jamais la traverser.
func _parois() -> void:
	var k: Carte = j.P.terrain
	var pire := 0.0
	var c := Engin.new()
	for i in 40:
		c.p = Carte.coin(Vector2i(3, 2)) + Vector2(Carte.CASE / 2.0, 300.0 + i * 50.0)
		c.a = i * TAU / 40.0
		if k.falaise(c.p.x, c.p.y) > 0: continue
		for q in 700:
			c.p += c.dir() * 8.0
			k.repousse(c)
			pire = maxf(pire, k.falaise(c.p.x, c.p.y))
	verifie(pire < 0.35, "les falaises arrêtent les véhicules (enfoncement %.2f)" % pire)
	var portes := 0
	for x in Carte.COLS:
		for y in Carte.LIGNES:
			var l := k.passages(Vector2i(x, y))
			if l.is_empty() or l.any(func(q): return k.falaise(q.p.x, q.p.y) > 0.05): portes += 1
	verifie(portes == 0, "chaque case a au moins un passage, et tous sont ouverts (%d ratés)" % portes)


## Le camion est d'un côté d'une falaise, l'ennemi juste de l'autre : il doit trouver le passage.
func _contourne() -> void:
	var arrives := 0
	var pire := 0.0
	var total := 0
	for x in [1, 2, 3, 4, 5]:
		var Q := Partie.new("jeu", false, true)
		var k: Carte = Q.terrain
		var c := Vector2i(x, [2, 1, 2][x % 3])
		var q: Dictionary
		var ici := Vector2.ZERO
		var la := Vector2.ZERO
		k.prepare(Rect2(k.passages(c)[0].p, Vector2.ZERO).grow(3400.0))      # comme en jeu : la carte est dessinée autour du camion
		for essai in 400:              # deux endroits libres, face à face, que la falaise sépare
			q = k.passages(c).pick_random()
			var t: Vector2 = q.n.orthogonal() * randf_range(-900.0, 900.0)
			ici = q.p + q.n * 560.0 + t
			la = q.p - q.n * 560.0 + t
			var w := Chemin.new(k, ici) if k.falaise(ici.x, ici.y) == 0.0 and k.falaise(la.x, la.y) == 0.0 else null
			if w and not w.voit(ici, la) and w.loin(la) < 60.0: break
		Q.cab.p = ici
		Q.hostiles.chemin = Chemin.new(k, Q.cab.p)
		for id in ["moto", "jeep", "kami", "brute", "mort"]:
			total += 1
			var e: Engin = Q.hostiles.cree(id, la)
			var s := 0.0
			while s < 30.0 and e.p.distance_to(Q.cab.p) > 200.0 and (e.p.distance_to(Q.cab.p) > 420.0 or not Q.hostiles.chemin.voit(e.p, Q.cab.p)):
				e.pre = 0.0
				Q.hostiles.chemin.maj(Q.cab.p)
				Q.hostiles._conduit(e, 1.0 / 30.0)
				s += 1.0 / 30.0
			if s < 30.0: arrives += 1
			pire = maxf(pire, s)
		Q.libere()
	verifie(arrives == total, "les ennemis contournent les falaises : %d sur %d arrivent, le plus lent en %.0f s" % [arrives, total, pire])


## On rencontre Frigo, on prend sa mission, on la finit, il donne son wagon.
func _gens() -> void:
	var P: Partie = j.P
	P.ens.clear()
	P.cab.p = Lieux.place("azo") + Vector2(0, 150)
	await images(4)
	verifie(P.mode == "parle" and j.ui.ecrans.parle.visible and j.ui.parole.nom.text == "Frigo", "s'approcher de Frigo ouvre la conversation")
	await get_tree().create_timer(0.4).timeout
	touche(KEY_ESCAPE, true); touche(KEY_ESCAPE, false)
	await images(4)
	verifie(P.mode == "jeu" and P.missions.active == "", "Échap remet à plus tard, sans reposer la question tout de suite")
	P.missions.loin.azo = true
	P.cab.p = Lieux.place("azo") + Vector2(0, 150)
	await images(4)
	await get_tree().create_timer(0.4).timeout
	for i in 6: j.ui.parole.avance()
	await images(3)
	await clique(j.ui.parole.reponses.get_child(0))
	verifie(P.mode == "jeu" and P.missions.active == "azo" and P.missions.points.size() == 3, "« J'accepte » lance la mission des trois voleurs")
	for q in P.missions.points: q.fait = true
	P.missions.loin.azo = true
	P.cab.p = Lieux.place("azo") + Vector2(0, 600)
	P.cab.hp = P.cab.maxi
	P.attente = 0
	await images(6)
	if P.mode == "choix": P.attente = 0; P.coffre = 0; P.mode = "jeu"; j.ui.montre("")
	verifie(P.missions.etat.azo == Missions.A_RENDRE, "les trois bonbonnes retrouvées, il faut retourner le voir")
	P.cab.p = Lieux.place("azo") + Vector2(0, 150)
	await images(4)
	await get_tree().create_timer(0.4).timeout
	for i in 2:
		touche(KEY_ENTER, true); touche(KEY_ENTER, false)
		await images(4)
	verifie(P.rem.any(func(r): return r.id == "azo") and j.garage.acquis.has("azo"), "Entrée : Frigo donne le canon à azote, gardé pour les parties suivantes")
	var Q := Partie.new("jeu", false, true)
	verifie(not Choix.remorques(Q).has("azo"), "sans la mission, pas de canon à azote")
	j.garage.equipe(Q)
	verifie(Choix.remorques(Q).has("azo") and not Choix.remorques(Q).has("tes"), "une nouvelle aventure le propose dès le départ")
	Q.libere()


func _ready() -> void:
	j = load("res://principal.tscn").instantiate()
	add_child(j)
	j.essai = true
	j.garage.garde = false      # ne touche pas à la vraie cagnotte
	j.garage.argent = 0
	j.garage.niveaux = {}
	j.sons.muet = true
	await images(20)
	verifie(j.P.mode == "menu", "le menu s'affiche")
	await clique(bouton("Partie rapide"))
	verifie(j.P.mode == "choix" and j.ui.cartes.get_child_count() == 12, "« Partie rapide » propose les 12 armes")
	verifie(not Reglages.REM.has("har"), "le harpon n'existe plus")
	await get_tree().create_timer(0.4).timeout
	var c = j.ui.cartes.get_children().filter(func(q): return not q.is_queued_for_deletion())
	await clique(c[1])
	verifie(j.P.mode == "jeu" and j.P.rem.size() == 1, "un clic sur une carte accroche la remorque")
	var a: float = j.P.cab.a
	touche(KEY_D, true)
	await images(25)
	touche(KEY_D, false)
	verifie(j.P.cab.a > a + 0.2, "D tourne à droite")
	a = j.P.cab.a
	touche(KEY_LEFT, true)
	await images(40)
	touche(KEY_LEFT, false)
	verifie(j.P.cab.a < a - 0.2, "flèche gauche tourne à gauche")
	touche(KEY_SPACE, true)
	await images(40)
	verifie(j.P.sur_nitro and j.P.nitro < 0.9, "Espace lance la nitro")
	touche(KEY_SPACE, false)
	touche(KEY_S, true)
	await get_tree().create_timer(1.3).timeout
	verifie(j.P.cab.v < 140, "S freine")
	touche(KEY_S, false)
	var m := InputEventMouseMotion.new()
	m.position = Vector2(500, 200)
	m.global_position = m.position
	m.relative = Vector2(20, 5)
	Input.parse_input_event(m)
	await images(3)
	verifie(j.souris and j.P.cmd_vise != Vector2.INF, "la souris guide le camion")
	touche(KEY_ESCAPE, true); touche(KEY_ESCAPE, false)
	await images(3)
	var t: float = j.P.t
	await images(10)
	verifie(j.P.mode == "pause" and j.P.t == t, "Échap met en pause")
	await clique(bouton("Reprendre"))
	verifie(j.P.mode == "jeu", "« Reprendre » relance")
	j.P.attente = 1
	await images(20)
	verifie(j.P.mode == "choix", "un niveau gagné ouvre le choix")
	await get_tree().create_timer(0.3).timeout
	touche(KEY_1, true); touche(KEY_1, false)
	await images(3)
	verifie(j.P.mode == "jeu", "la touche 1 prend la première carte")
	j.P.cab.hp = 1
	j.P.sh = 0
	j.P.encaisse(j.P.cab, 50)
	await get_tree().create_timer(3.4).timeout
	verifie(j.P.mode == "fin" and bouton("Repartir") != null, "cabine détruite : écran de fin")
	verifie(j.garage.argent == int(j.P.argent), "l'argent de la partie va au garage")
	await clique(bouton("Menu"))
	verifie(j.P.mode == "menu", "retour au menu")
	# le garage
	j.garage.argent = 200
	j.garage.boost = false
	await clique(bouton("Garage"))
	verifie(j.P.hub != null and j.P.mode == "jeu" and not j.P.boost, "sans boost, « Garage » nous met sur la route du mécano")
	j.menu()
	await images(3)
	j.garage.boost = true
	await clique(bouton("Garage"))
	verifie(j.ui.ecrans.garage.visible and j.P.hub != null, "le garage s'ouvre, chez le mécano")
	await clique(j.ui.achats.bli.b)
	await clique(j.ui.achats.v8.b)
	verifie(j.garage.niveau("bli") == 1 and j.garage.niveau("v8") == 1 and j.garage.argent == 20, "deux achats payés au bon prix")
	await clique(j.ui.achats.gun.b)
	verifie(j.garage.niveau("gun") == 0 and j.garage.argent == 20, "pas assez d'argent : pas d'achat")
	# l'aventure
	await clique(bouton("C'est bon, je repars"))
	verifie(j.P.hub != null and j.P.mode == "jeu" and j.P.cab.maxi == 135 and j.P.m.spd < 1.05, "on ressort du garage avec le camion amélioré, une seule fois")
	j._sors_garage()
	verifie(j.P.cab.maxi == 135 and j.P.m.spd < 1.05, "ressortir deux fois n'améliore pas deux fois")
	j.P.cab.p = j.P.hub.sortie
	await images(4)
	await clique(bouton("Le grand désert"))
	verifie(j.P.aventure and j.P.mode == "choix", "sans wagon accroché, le grand désert propose une première remorque")
	verifie(j.cartes.size() == 4 and j.cartes.all(func(q): return not Lieux.TOUS.has(q.mod)), "seules les armes de base sont proposées (%d)" % j.cartes.size())
	verifie(j.P.cab.maxi == 135 and j.P.m.spd > 1.03, "le camion part avec ses améliorations")
	await get_tree().create_timer(0.3).timeout
	touche(KEY_2, true); touche(KEY_2, false)
	await images(5)
	verifie(j.P.mode == "jeu" and j.ui.txt.temps.text == "B1", "on part de la case B1")
	touche(KEY_TAB, true); touche(KEY_TAB, false)
	await images(5)
	verifie(j.P.mode == "pause" and j.ui.ecrans.carte.visible, "Tab ouvre la carte")
	touche(KEY_TAB, true); touche(KEY_TAB, false)
	await images(5)
	verifie(j.P.mode == "jeu" and not j.ui.ecrans.carte.visible, "Tab la referme")
	await _gens()
	_parois()
	_contourne()
	j.P.argent = 57.0
	touche(KEY_ESCAPE, true); touche(KEY_ESCAPE, false)
	await images(3)
	await clique(bouton("Menu"))
	verifie(j.P.mode == "menu" and j.garage.argent == 77, "abandonner garde l'argent gagné")
	# mémoire : dix parties de suite ne doivent rien laisser derrière elles
	var avant := 0
	for i in 10:
		j.lance(true)
		j.cartes[0].f.call()
		j.P.depart = false
		j.P.mode = "jeu"
		for k in 90:
			j.P.maj(0.033)
			if j.P.mode == "choix": j.P.attente = 0; j.P.mode = "jeu"
		j.menu()
		await images(4)
		if i == 2: avant = int(Performance.get_monitor(Performance.OBJECT_COUNT))
	var gain := int(Performance.get_monitor(Performance.OBJECT_COUNT)) - avant
	verifie(gain < 150, "mémoire stable après 7 parties de plus (%d objets d'écart)" % gain)
	# fluidité sans limite d'écran, pleine bagarre
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	j._nouvelle("jeu")
	for r in ["gat5", "fla5", "roq5", "tes5", "dro5", "can4", "sci4", "bar3", "gaz3", "azo3"]: j.P.ajoute(r.substr(0, 3), int(r.substr(3)), true)
	j.P.t = 215
	j.P.hostiles.evt = 5
	j.P.bot = true
	j.ui.montre("")
	var l := []
	var d := Time.get_ticks_usec()
	var fin := d + 8000000
	while d < fin:
		j.P.cab.hp = j.P.cab.maxi
		j.P.attente = 0
		if j.P.mode == "choix": j.P.mode = "jeu"; j.P.coffre = 0; j.ui.montre("")
		await get_tree().process_frame
		var n := Time.get_ticks_usec()
		l.append((n - d) / 1000.0)
		d = n
	l = l.slice(30)
	l.sort()
	verifie(l[l.size() / 2] < 16.6, "fluidité : %.0f img/s en moyenne, %.0f dans les pires 1 %% (%d ennemis)" % [1000.0 / l[l.size() / 2], 1000.0 / l[int(l.size() * 0.99)], j.P.ens.size()])
	print("%d échec(s)" % rates)
	get_tree().quit(rates)
