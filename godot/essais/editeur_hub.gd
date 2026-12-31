extends Node
## Essaie l'éditeur du hub avec de vrais clics, sur une copie de la carte :
##   godot --path godot res://essais/editeur_hub.tscn -- [sortie=DOSSIER]

const COPIE := "user://essai_hub.json"
const TEXTES := "user://essai_textes/"

var E
var rates := 0
var sortie := ""


func ok(bon: bool, quoi: String) -> void:
	print(("OK     " if bon else "ECHEC  ") + quoi)
	if not bon: rates += 1


func images(n: int) -> void:
	for i in n: await get_tree().process_frame


func photo(n: String) -> void:
	if sortie == "": return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/ed_%s.png" % [sortie, n])


func ecran(p: Vector2) -> Vector2:       # un point de la carte -> un point de la fenêtre
	return E.vue.get_global_rect().position + E.vue.a_l_ecran(p)


func souris(p: Vector2, bas: bool, b := MOUSE_BUTTON_LEFT, maj := false, ctrl := false) -> void:
	var q := InputEventMouseButton.new()
	q.button_index = b
	q.pressed = bas
	q.shift_pressed = maj
	q.ctrl_pressed = ctrl
	q.position = get_viewport().get_screen_transform() * p
	q.global_position = q.position
	Input.parse_input_event(q)
	await images(2)


func glisse(a: Vector2, b: Vector2) -> void:
	for i in range(1, 9):
		var q := InputEventMouseMotion.new()
		q.position = get_viewport().get_screen_transform() * a.lerp(b, i / 8.0)
		q.global_position = q.position
		q.relative = (b - a) / 8.0
		q.button_mask = MOUSE_BUTTON_MASK_LEFT
		Input.parse_input_event(q)
		await images(1)


func clique(p: Vector2, maj := false, ctrl := false) -> void:
	await souris(p, true, MOUSE_BUTTON_LEFT, maj, ctrl)
	await souris(p, false, MOUSE_BUTTON_LEFT, maj, ctrl)


func touche(k: Key, ctrl := false, maj := false) -> void:
	for b in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.ctrl_pressed = ctrl
		e.shift_pressed = maj
		e.pressed = b
		Input.parse_input_event(e)
		await images(2)


func trouve(id: String) -> Dictionary:
	for q in E.hub.objets:
		if q.id == id: return q
	return {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("sortie="): sortie = a.substr(7)
	get_window().size = Vector2i(1600, 900)
	get_window().position = Vector2i(-4000, 0)
	DirAccess.make_dir_recursive_absolute(TEXTES)
	DirAccess.copy_absolute(Hub.FICHIER, COPIE)
	for f in DirAccess.get_files_at(Dialogues.DOSSIER): DirAccess.copy_absolute(Dialogues.DOSSIER + f, TEXTES + f)
	var t0 := Time.get_ticks_msec()
	E = load("res://atelier/editeur_hub.tscn").instantiate()
	E.chemin = COPIE
	E.dossier_textes = TEXTES
	add_child(E)
	await images(4)
	print("ouverture : %d ms" % (Time.get_ticks_msec() - t0))
	ok(E.hub.objets.size() > 100 and E.vue.noeuds.size() == E.hub.objets.size(), "la carte s'ouvre avec ses objets (%d)" % E.hub.objets.size())
	ok(E.b_enreg.disabled and not E.non_enregistre(), "rien à enregistrer au départ")
	ok(E.hub.texte() == FileAccess.get_file_as_string(COPIE) or JSON.parse_string(E.hub.texte()) == JSON.parse_string(FileAccess.get_file_as_string(COPIE)), "relire puis réécrire ne change rien")
	await images(120)
	await photo("tout")
	var tm := Time.get_ticks_usec()
	E.vue.place(trouve("frigo"))
	print("vérifier la carte : %.1f ms" % ((Time.get_ticks_usec() - tm) / 1000.0))
	# choisir et tirer
	var f := trouve("frigo")
	E.vue.cible = Vector2(f.x, f.y)
	E.vue.dist = 1300
	E.vue.camera()
	await images(3)
	var a := ecran(Vector2(f.x, f.y)) - Vector2(0, 12)
	await clique(a)
	ok(E.choix == [f.k], "un clic choisit Frigo")
	ok(E.bloc_texte.visible and E.ecrit.text.contains("nom:"), "ses phrases s'affichent")
	await photo("frigo")
	var p0 := Vector2(f.x, f.y)
	await souris(a, true)
	await glisse(a, a + Vector2(120, 60))
	await souris(a + Vector2(120, 60), false)
	ok(Vector2(f.x, f.y).distance_to(p0) > 60.0, "on le déplace en le tirant")
	await touche(KEY_R)
	ok(trouve("frigo").a == 15.0, "R le tourne")
	await touche(KEY_Z, true)
	await touche(KEY_Z, true)
	f = trouve("frigo")
	ok(Vector2(f.x, f.y) == p0 and f.a == 0.0, "Ctrl+Z deux fois le remet")
	await touche(KEY_Y, true)
	ok(Vector2(trouve("frigo").x, trouve("frigo").y) != p0, "Ctrl+Y refait")
	await touche(KEY_Z, true)
	# poser
	var n: int = E.hub.objets.size()
	E.prend("cactus")
	var lieu := Vector2(p0.x + 150, p0.y + 200)
	await clique(ecran(lieu))
	ok(E.hub.objets.size() == n + 1 and Vector2(E.hub.objets[-1].x, E.hub.objets[-1].y).distance_to(lieu) < 6.0, "un clic pose un cactus au bon endroit")
	await souris(ecran(lieu), true, MOUSE_BUTTON_RIGHT)
	await souris(ecran(lieu), false, MOUSE_BUTTON_RIGHT)
	ok(E.en_main == "", "clic droit : on lâche")
	await clique(ecran(lieu) - Vector2(0, 8))
	await touche(KEY_D, true)
	ok(E.hub.objets.size() == n + 2, "Ctrl+D copie")
	await touche(KEY_DELETE)
	ok(E.hub.objets.size() == n + 1, "Suppr enlève")
	# une personne est unique
	E.prend("frigo")
	await clique(ecran(p0 + Vector2(60, 60)))
	ok(E.hub.objets.filter(func(q): return q.id == "frigo").size() == 1 and E.en_main == "", "il n'y a toujours qu'un seul Frigo")
	await touche(KEY_Z, true)
	# rectangle
	await touche(KEY_ESCAPE)
	var r: Rect2 = E.vue.get_global_rect()
	await souris(r.position + Vector2(8, r.size.y - 12), true)
	await glisse(r.position + Vector2(8, r.size.y - 12), r.position + Vector2(r.size.x - 12, 8))
	await photo("rectangle")
	await souris(r.position + Vector2(r.size.x - 12, 8), false)
	ok(E.choix.size() > 3, "le rectangle choisit plusieurs objets (%d)" % E.choix.size())
	await touche(KEY_ESCAPE)
	# peindre
	E._prend_sol("#")
	var c := p0 + Vector2(-60, 220)
	var h0: float = E.hub.sol(c.x, c.y).x
	t0 = Time.get_ticks_msec()
	await souris(ecran(c), true)
	await glisse(ecran(c), ecran(c + Vector2(180, 40)))
	await souris(ecran(c + Vector2(180, 40)), false)
	print("un coup de pinceau : %d ms" % (Time.get_ticks_msec() - t0))
	ok(E.hub.lettre(E.hub.carre(c)) == "#" and E.hub.sol(c.x + 90, c.y + 20).x > h0 + 20.0, "peindre fait monter une falaise")
	await photo("falaise")
	await touche(KEY_Z, true)
	ok(E.hub.sol(c.x, c.y).x == h0, "Ctrl+Z l'enlève")
	E._lache()
	E._prend_sol("r")
	await clique(ecran(c))
	await clique(ecran(c + Vector2(300, 0)), true)
	ok(E.hub.lettre(E.hub.carre(c + Vector2(150, 0))) == "r", "Maj+clic trace une route droite")
	E._lache()
	# agrandir
	f = trouve("givree")
	E.hub.objets.filter(func(q): return q.id == "frigo")[0].merge({"x": f.x, "y": f.y + 90}, true)      # Frigo est juste devant
	f.t = 1.0
	await clique(ecran(Vector2(f.x, f.y)) - Vector2(0, 20))
	ok(E.choix == [f.k] and E.ligne_t.visible, "un clic choisit la maison givrée")
	for i in 3: await touche(KEY_KP_ADD)
	ok(absf(f.t - 1.331) < 0.01 and absf(E.vue.noeuds[f.k].scale.x - f.t) < 0.001, "+ trois fois : elle est plus grande (%d %%)" % roundi(f.t * 100))
	E.c_t.value = 200
	ok(absf(trouve("givree").t - 2.0) < 0.001, "la case Taille la met à 200 %")
	ok(E.avis.visible and E.avis.text.contains("Frigo est dans"), "l'éditeur prévient que Frigo est dans la maison")
	await photo("grande")
	E.c_t.value = 400
	await touche(KEY_KP_ADD)
	ok(trouve("givree").t <= Hub.GRAND + 0.001, "elle ne dépasse pas 400 %")
	E.c_t.value = 200
	var ca := trouve("cargo_avant")
	var cb := trouve("cargo_arriere")
	var ecart := Vector2(ca.x, ca.y).distance_to(Vector2(cb.x, cb.y))
	E._choisit(E._moitie(ca.k))
	ok(E.choix.size() == 2, "un bateau se prend en entier")
	E.agrandit(1.5)
	ok(absf(Vector2(ca.x, ca.y).distance_to(Vector2(cb.x, cb.y)) - ecart * 1.5) < 2.0 and ca.t == cb.t, "agrandi, ses deux moitiés restent collées")
	# écrire et enregistrer
	E.c_t.value = 100
	trouve("frigo").y += 160
	E.vue.place(trouve("frigo"))
	await clique(ecran(Vector2(trouve("frigo").x, trouve("frigo").y)) - Vector2(0, 12))
	E.ecrit.text = "nom: Frigo\nlieu: Ici\n\n== bonjour\nSalut toi !\n\n== Ça va ?\nNon.\n"
	E.ecrit.text_changed.emit()
	ok(E.non_enregistre(), "il y a quelque chose à enregistrer")
	E.vue.grab_focus()
	await touche(KEY_S, true)
	ok(not E.non_enregistre(), "Ctrl+S enregistre")
	var h := Hub.new(COPIE)
	ok(h.objets.size() == E.hub.objets.size() and h.lettre(h.carre(c + Vector2(150, 0))) == "r", "le fichier contient la route et le cactus")
	var d := Dialogues.lis(FileAccess.get_file_as_string(TEXTES + "frigo.txt"), "frigo")
	ok(d.bonjour == ["Salut toi !"] and d.questions.size() == 1 and d.questions[0][0] == "Ça va ?", "les nouvelles phrases sont enregistrées")
	ok(h.objets.any(func(q): return q.id == "givree" and absf(q.get("t", 1.0) - 2.0) < 0.01) and h.rmax > 60.0, "la taille est enregistrée, et les murs ont grandi avec")
	ok(JSON.parse_string(FileAccess.get_file_as_string(Hub.FICHIER)).objets.size() == n, "la vraie carte n'a pas bougé")
	# taille
	var large: int = E.hub.largeur
	E.c_large.value = 230 if large != 230 else 220
	await images(3)
	ok(E.hub.largeur != large and E.hub.cases.size() == E.hub.largeur * E.hub.hauteur, "on agrandit la carte")
	await touche(KEY_Z, true)
	ok(E.hub.largeur == large, "Ctrl+Z la remet")
	E.cherche.text = "cargo"
	E.cherche.text_changed.emit("cargo")
	await images(20)
	ok(E.liste.item_count >= 2, "la recherche trouve le cargo")
	await photo("fin")
	for i in E.famille.item_count:      # chaque famille montre ses modèles
		E.famille.select(i)
		E.famille.item_selected.emit(i)
		await images(45)
		var f0: String = E.famille.get_item_text(i)
		var vides := range(E.liste.item_count).filter(func(k): return E.liste.get_item_icon(k) == null).map(func(k): return E.liste.get_item_text(k))
		print("       %s : %d modèles, sans image : %s" % [f0, E.liste.item_count, vides])
		await photo("fam%d" % i)
	print("%d échec(s)" % rates)
	get_tree().quit(rates)
