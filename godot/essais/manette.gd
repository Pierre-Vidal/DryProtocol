extends "res://essais/aventure.gd"
## Joue du menu jusqu'au désert sans clavier ni souris, rien qu'à la manette (simulée) :
##   godot --path godot res://essais/manette.tscn -- [sortie=DOSSIER]


func appuie(b: int) -> void:
	for v in [true, false]:
		var e := InputEventJoypadButton.new()
		e.button_index = b
		e.pressed = v
		Input.parse_input_event(e)
		await images(3)


func axe(a: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.axis = a
	e.axis_value = v
	Input.parse_input_event(e)


func stick(v: Vector2) -> void:
	axe(JOY_AXIS_LEFT_X, v.x)
	axe(JOY_AXIS_LEFT_Y, v.y)


func attend(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _film() -> void:
	pret()
	j.garage.argent = 500
	j.menu()
	await images(3)
	await appuie(JOY_BUTTON_DPAD_UP)
	await attend(0.5)
	ok(Manette.active and j.manette.vise != null and j.manette.vise.text == "Jouer" and j.manette.vise.has_focus(), "au menu, « Jouer » est choisi")
	await appuie(JOY_BUTTON_DPAD_RIGHT)
	ok(j.manette.vise.text == "Garage", "la croix va au bouton d'à côté")
	await photo("m_menu")
	stick(Vector2(-1, 0))
	await images(3)
	stick(Vector2.ZERO)
	await images(3)
	ok(j.manette.vise.text == "Jouer", "le stick aussi")
	await appuie(JOY_BUTTON_A)
	ok(j.P.hub != null and j.P.mode == "jeu", "A : on est au hub")
	# conduire
	var P: Partie = j.P
	for q in [[Vector2(0, 1), PI / 2.0, "bas"], [Vector2(1, 0), 0.0, "droite"]]:
		va(P.hub.sortie + Vector2(0, -700), -0.8)
		stick(q[0])
		await attend(1.3)
		ok(absf(Outil.ecart(P.cab.a, q[1])) < 0.25 and P.cab.v > 90.0, "stick vers %s : le camion y va" % q[2])
	axe(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await attend(0.4)
	ok(P.sur_nitro, "RT : boost")
	axe(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	stick(Vector2.ZERO)
	await attend(2.0)
	ok(P.cab.v < 12.0, "on lâche le stick : au hub, il s'arrête")
	# parler
	va(P.hub.gens.fla.p + Vector2(0, 120))
	await attend(0.3)
	ok("(A)" in j.ui.txt.b_parle.text, "le bouton dit : " + j.ui.txt.b_parle.text)
	await photo("m_hub")
	await appuie(JOY_BUTTON_A)
	ok(P.mode == "parle", "A : on lui parle")
	for i in 30:
		if j.ui.parole.reponses.get_child_count() > 0: break
		await appuie(JOY_BUTTON_A)
	await images(4)
	ok(j.manette.vise != null and j.manette.vise == j.ui.parole.reponses.get_child(0), "la première réponse est choisie")
	while j.manette.vise != j.ui.parole.reponses.get_child(j.ui.parole.fort): await appuie(JOY_BUTTON_DPAD_DOWN)
	await photo("m_parle")
	await appuie(JOY_BUTTON_A)
	for i in 30:
		if j.ui.parole.reponses.get_child_count() > 0: break
		await appuie(JOY_BUTTON_A)
	await images(4)
	await appuie(JOY_BUTTON_A)
	ok(j.garage.mission == "fla" and P.mode == "jeu", "la mission est prise")
	j.garage.acquis.fla = true                   # une arme gagnée : elle ne se choisit plus d'avance au hub
	P.acquis.fla = true
	j.garage.mission = ""
	j._aborde("fla")
	for i in 30:
		if j.ui.parole.reponses.get_child_count() > 0: break
		await appuie(JOY_BUTTON_A)
	ok(not j.ui.parole.choix.any(func(c): return "pars avec" in c), "au hub, on ne choisit pas de wagon d'avance : %s" % [j.ui.parole.choix])
	await appuie(JOY_BUTTON_B)
	ok(P.mode == "jeu", "B : on s'en va")
	# le garage
	j._ouvre_garage()
	await images(4)
	ok(j.manette.vise != null, "au garage, une amélioration est choisie")
	await photo("m_garage")
	var avant: int = j.garage.argent
	await appuie(JOY_BUTTON_A)
	ok(j.garage.argent < avant, "A : achetée")
	var vus := {}
	for d in [JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_RIGHT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_LEFT, JOY_BUTTON_DPAD_DOWN, JOY_BUTTON_DPAD_DOWN]:
		await appuie(d)
		vus[j.manette.vise] = true
	ok(vus.size() >= 4 and j.manette.vise.text.begins_with("C'est bon"), "la croix parcourt le garage, jusqu'au bouton du bas")
	await appuie(JOY_BUTTON_B)
	ok(P.mode == "jeu", "B : on repart")
	# partir
	j.garage.acquis = {"fla": true, "azo": true, "tes": true, "sci": true}
	va(P.hub.sortie + Vector2(0, -60), PI / 2.0)
	await images(12)
	ok(j.ui.ecrans.cartes.visible and j.manette.vise != null, "la grande porte demande la carte")
	await photo("m_cartes")
	await appuie(JOY_BUTTON_A)
	ok(j.P.film, "A : la porte s'ouvre")
	await appuie(JOY_BUTTON_A)
	await appuie(JOY_BUTTON_A)
	await images(4)
	P = j.P
	ok(P.aventure and P.mode == "choix" and P.depart and j.cartes.size() == 3, "dans le désert : trois armes au choix")
	await attend(0.4)
	await photo("m_choix")
	var tirages := {}
	var n: int = P.relances
	for i in n:
		tirages[",".join(j.cartes.map(func(c): return c.mod))] = true
		await appuie(JOY_BUTTON_A)
		await attend(0.3)
	ok(P.relances == 0 and tirages.size() > 1 and not j.ui.txt.relance.visible, "A : relance, %d fois, et les armes changent" % n)
	await appuie(JOY_BUTTON_A)
	ok(P.mode == "choix", "plus de relance : A ne fait rien")
	for q in [[JOY_BUTTON_X, 0, "X : la carte de gauche"], [JOY_BUTTON_Y, 1, "Y : celle du haut"], [JOY_BUTTON_B, 2, "B : celle de droite"]]:
		P.rem.clear()
		P.depart = true
		j.ouvre_choix()
		await attend(0.3)
		var id: String = j.cartes[q[1]].mod
		await appuie(q[0])
		ok(P.mode == "jeu" and P.rem.size() == 1 and P.rem[0].id == id, q[2])
	# en pleine route
	P.hostiles.vague = 9999.0
	P.attente = 1
	P.relances = 2
	stick(Vector2(0, 1))
	axe(JOY_AXIS_TRIGGER_RIGHT, 1.0)
	await attend(0.7)
	ok(P.mode == "choix" and P.relances == 2, "un niveau gagné ouvre le choix, sans rien prendre par accident")
	await photo("m_niveau")
	await appuie(JOY_BUTTON_Y)
	axe(JOY_AXIS_TRIGGER_RIGHT, 0.0)
	stick(Vector2.ZERO)
	_sans_choix()
	await images(3)
	await photo("m_route")
	await appuie(JOY_BUTTON_BACK)
	ok(j.ui.ecrans.carte.visible, "View : la carte")
	await appuie(JOY_BUTTON_B)
	await appuie(JOY_BUTTON_START)
	ok(P.mode == "pause" and j.manette.vise.text == "Reprendre", "Menu : la pause")
	await photo("m_pause")
	await appuie(JOY_BUTTON_START)
	ok(P.mode == "jeu", "Menu encore : on reprend")
	# retour au clavier
	await touche(KEY_F)
	ok(not Manette.active and "Espace" in j.ui.txt.nitro.text and "Tab" in j.ui.txt.b_carte.text, "une touche du clavier : tout redevient comme avant")
	P.attente = 1
	await attend(0.3)
	ok(P.mode == "choix" and j.ui.cles[0].text == "1", "les cartes ont de nouveau 1, 2, 3")
	await photo("m_clavier")
	Input.joy_connection_changed.emit(0, false)
	_sans_choix()
	await appuie(JOY_BUTTON_LEFT_STICK)
	Input.joy_connection_changed.emit(0, false)
	await images(2)
	ok(P.mode == "pause" and not Manette.active, "manette débranchée : pause")
