extends Node
## Joue dans le hub avec de vraies touches et de vrais clics, et prend des photos :
##   godot --path godot res://essais/hub.tscn -- [sortie=DOSSIER] [photos]

var j
var rates := 0
var o := {}


func ok(bon: bool, quoi: String) -> void:
	print(("OK     " if bon else "ECHEC  ") + quoi)
	if not bon: rates += 1


func images(n: int) -> void:
	for i in n: await get_tree().process_frame


func touche(k: Key) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.keycode = k
		e.pressed = b
		Input.parse_input_event(e)
		await images(2)


func clique(c: Control) -> void:
	var p := get_viewport().get_screen_transform() * c.get_global_rect().get_center()
	for b in [true, false]:
		var q := InputEventMouseButton.new()
		q.button_index = MOUSE_BUTTON_LEFT
		q.pressed = b
		q.position = p
		q.global_position = p
		Input.parse_input_event(q)
		await images(2)


func photo(n: String) -> void:
	if not o.has("sortie"): return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/hub_%s.png" % [o.sortie, n])


func va(p: Vector2, a := 0.0) -> void:
	j.P.cab.p = p
	j.P.cab.a = a
	j.P.cab.v = 0.0
	j.P.path.clear()
	for i in range(420, 0, -1): j.P.path.append(p - j.P.cab.dir() * i * j.P.PAS)
	j.P.cam = p
	j.rendu.branche(j.P)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		o[q[0]] = q[1] if q.size() > 1 else "1"
	get_window().size = Vector2i(1600, 900)
	get_window().position = Vector2i(-4000, 0)
	j = load("res://principal.tscn").instantiate()
	j.essai = true
	j.garage.garde = false
	add_child(j)
	await images(4)
	j.garage.acquis = {}
	j.garage.remorque = ""
	j.garage.argent = 0
	j._action("aventure")
	await images(5)
	ok(j.P.hub != null and j.P.mode == "jeu", "« Aventure » ouvre le hub")
	ok(j.P.hub.gens.size() == 8, "les huit personnes sont là (%d)" % j.P.hub.gens.size())
	for q in j.P.hub.gens: ok(j.P.hub.falaise(j.P.hub.gens[q].p.x, j.P.hub.gens[q].p.y) == 0.0, "%s n'est pas dans la roche" % j.ui.dessus.noms[q])
	await images(30)
	await photo("depart")
	if o.has("photos"):
		va(j.P.hub.sortie + Vector2(-330, 0))
		await images(60)
		await photo("porte")
		j._action("pause")
		await images(20)
		await photo("pause")
		j._action("menu")
		await images(40)
		await photo("menu")
		j._action("hub")
		await images(5)
		for id in j.P.hub.gens:
			va(j.P.hub.gens[id].p + Vector2(-30, 170))
			await images(50)
			await photo(id)
			j._aborde(id)
			await images(90)
			await photo("parle_" + id)
			j._ferme()
		get_tree().quit()
		return
	await _joue()
	print("%d échec(s)" % rates)
	get_tree().quit(rates)


func _suite() -> void:
	for i in 40:
		if j.P.mode != "parle" or j.ui.parole.reponses.get_child_count(): return
		await touche(KEY_ENTER)


func _joue() -> void:
	va(j.P.hub.gens.fla.p + Vector2(0, 120))
	Input.action_release("ui_accept")
	await images(6)
	ok(j.P.proche == "fla" and j.ui.txt.b_parle.visible, "près de Chalumeau, on peut lui parler")
	await touche(KEY_E)
	ok(j.P.mode == "parle" and j.ui.parole.nom.text == "Chalumeau", "E ouvre le dialogue")
	ok(j.ui.parole.gens.texture != null and j.ui.parole.fond.texture != null, "son dessin et son décor sont là")
	await _suite()
	var n: int = j.ui.parole.choix.size()
	ok(n == 4, "deux questions, son arme, au revoir (%d réponses)" % n)
	await touche(KEY_1)
	ok(j.ui.parole.phrases == j.texte.questions[0][1], "1 pose la première question")
	await _suite()
	ok(j.ui.parole.choix.size() == 3, "la question posée disparaît")
	await clique(j.ui.parole.reponses.get_child(1))
	ok(j.P.rem.size() == 1 and j.P.rem[0].id == "fla" and j.garage.acquis.has("fla"), "Chalumeau donne le lance-flammes")
	await photo("cadeau")
	await _suite()
	await clique(j.ui.parole.reponses.get_child(j.ui.parole.reponses.get_child_count() - 1))
	await _suite()
	await touche(KEY_1)
	ok(j.P.mode == "jeu", "au revoir ferme le dialogue")
	var avant: Vector2 = j.P.cab.p
	await images(40)
	ok(j.P.ens.is_empty(), "pas d'ennemis dans le hub")
	va(j.P.hub.sortie + Vector2(-60, 0))
	await images(6)
	ok(j.P.mode == "sortie" and j.ui.ecrans.sortie.visible, "la porte demande où aller")
	await photo("sortie")
	await touche(KEY_ESCAPE)
	await images(10)
	ok(j.P.mode == "jeu" and j.P.hub != null, "Échap : on reste au hub")
	va(Vector2(j.P.hub.depart.x, j.P.hub.depart.y))
	await images(6)
	va(j.P.hub.sortie + Vector2(-60, 0))
	await images(6)
	j._action("route_hub")
	await images(5)
	ok(j.P.mode == "jeu" and j.P.hub == null and not j.P.aventure and j.P.rem.size() == 1 and j.P.rem[0].id == "fla", "« La route » part avec le lance-flammes")
	j._action("hub")
	await images(5)
	ok(j.P.hub != null and j.P.rem.size() == 1, "retour au hub, le wagon est toujours là")
	j._action("desert_hub")
	await images(5)
	ok(j.P.aventure and j.P.rem.size() == 1, "« Le grand désert » part aussi avec")
	j._action("menu")
	await images(3)
