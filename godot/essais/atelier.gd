extends Node
## Essai de l'atelier avec de vrais clics et de vraies touches. Crée un modèle et une brique d'essai, puis les efface.
##   godot --path godot res://essais/atelier.tscn -- sortie=DOSSIER

var a: Control
var rates := 0
var sortie := ""


func _ready() -> void:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("sortie="):
			sortie = x.substr(7)
	get_window().size = Vector2i(1600, 900)
	get_window().position = Vector2i(-4000, 0)            # hors de l'écran : la vraie souris ne gêne pas
	a = load("res://atelier/atelier.tscn").instantiate()
	add_child(a)
	await _attend(5)
	while a.occupe:
		await _attend(1)
	await _essais()
	print("ATELIER : ", "tout est bon" if rates == 0 else "%d ratés" % rates)
	get_tree().quit(rates)


func _attend(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _ok(quoi: String, bon: bool, detail: Variant = "") -> void:
	if not bon:
		rates += 1
	print("%5.1f " % (Time.get_ticks_msec() / 1000.0), "  ok   " if bon else "  RATE ", quoi, "" if bon else "  -> " + str(detail))


func _photo(n: String) -> void:
	if sortie:
		await _attend(2)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(sortie + "/atelier_" + n + ".png")


func _souris(p: Vector2, bouton := 0, bas := false, tient := 0) -> void:
	p = get_viewport().get_final_transform() * p          # les clics simulés sont en pixels de fenêtre
	var e: InputEventMouse
	if bouton:
		e = InputEventMouseButton.new()
		e.button_index = bouton
		e.pressed = bas
	else:
		e = InputEventMouseMotion.new()
		e.button_mask = tient
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)
	Input.flush_buffered_events()


func _clic(p: Vector2, bouton := 1) -> void:
	_souris(p)
	_souris(p, bouton, true)
	_souris(p, bouton, false)
	await _attend(2)


func _touche(k: Key, ctrl := false) -> void:
	for bas in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.pressed = bas
		e.ctrl_pressed = ctrl
		Input.parse_input_event(e)
	Input.flush_buffered_events()
	await _attend(2)


func _ecran(p: Vector3) -> Vector2:
	return a.vue.global_position + a.vue.ecran(p)


func _dans_biblio(n: String) -> Vector2:
	for i in a.biblio.item_count:
		if a.biblio.get_item_metadata(i) == n:
			a.biblio.select(i)
			a.biblio.ensure_current_is_visible()
			await _attend(2)
			var r: Rect2 = a.biblio.get_item_rect(i)
			return a.biblio.global_position + r.get_center() - Vector2(0, a.biblio.get_v_scroll_bar().value)
	return Vector2.ZERO


func _essais() -> void:
	var f: RefCounted = a.f
	var avant_tout := _empreintes()
	_ok("tous les modèles sont à jour au départ", f.rec.keys().all(func(n: String) -> bool: return f.fabrique(n) == "pareil"))
	_ok("wagon incendie ouvert", a.nom == "wagons/fla1")
	await _photo("1_ouvert")
	# nouveau modèle qui suit le wagon incendie
	a.cree("wagons/essai_atelier", 0)
	await _attend(2)
	var n0: int = f.pieces(a.nom).size()
	_ok("le nouveau modèle reprend toutes les pièces", n0 == f.pieces("wagons/fla1").size() and n0 > 8, n0)
	# prendre une brique dans la liste et la poser sur le dessus du réservoir
	a.cherche.text = "phare"
	a._filtre()
	await _attend(2)
	await _clic(await _dans_biblio("lumieres/phare"))
	_ok("la brique est en main", a.main_.get("brique", "") == "lumieres/phare", a.main_)
	var haut := _ecran(Vector3(6, 14, 25))
	_souris(haut)
	await _attend(2)
	await _photo("2_en_main")
	await _clic(haut)
	var p: Dictionary = f.rec[a.nom].pieces.back() if f.rec[a.nom].pieces.size() else {}
	_ok("posée sur le réservoir", not p.is_empty() and p.brique == "lumieres/phare" and p.pos[2] in [24, 25] and absi(p.pos[0] - 6) <= 2, p)
	_ok("symétrique", _symetrique(a.vue.plan))
	# clavier : monter, tourner, miroir
	var z: int = p.pos[2]
	await _touche(KEY_PAGEUP)
	_ok("Page haut monte d'un voxel", a._entree(a.sel).p.pos[2] == z + 1)
	await _touche(KEY_R)
	_ok("R tourne", a._entree(a.sel).p.get("axes", []) == [-2, 1, 3], a._entree(a.sel).p)
	for i in 3:
		await _touche(KEY_R)
	_ok("quatre tours : comme au début", not a._entree(a.sel).p.has("axes"))
	await _touche(KEY_M)
	_ok("M enlève le miroir", a._entree(a.sel).p.get("miroir", true) == false and not _symetrique(a.vue.plan))
	await _touche(KEY_Z, true)
	_ok("Ctrl+Z le remet", a._entree(a.sel).p.get("miroir", true) == true)
	await _photo("3_posee")
	# tirer la pièce ailleurs à la souris
	var b: Array = a._boites(a._entree(a.sel).p)[0]
	var q := _ecran((Vector3(b[0]) + Vector3(b[1])) * 0.5 + Vector3(0, 0, 1.4))
	var but := _ecran(Vector3(0, -22, 13))
	_souris(q)
	_souris(q, 1, true)
	_souris(q + Vector2(9, 3), 0, false, 1)
	await _attend(1)
	_souris(but, 0, false, 1)
	await _attend(2)
	_souris(but, 1, false)
	await _attend(2)
	p = f.rec[a.nom].pieces.back()
	_ok("tirée à la souris vers l'avant", p.pos[1] < -15 and p.pos[2] in [13, 14, 15] and p.brique == "lumieres/phare" and a.main_.is_empty(), p)
	# pièce commune : seulement ici, puis partout
	var roue: Array = f.pieces("wagons/base").filter(func(e: Dictionary) -> bool: return e.p.brique == "roues/roue_wagon")
	a.sel = roue[0].p.id
	a._refait()
	await _attend(2)
	a.portee.select(1)
	a.bouge(0, 3)
	_ok("changer seulement ici ne touche pas la base", not a.modifie("wagons/base") and f.rec[a.nom].sans == [int(roue[0].p.id)])
	a.defait()
	a.sel = roue[0].p.id
	a._refait()
	a.portee.select(0)
	a.bouge(0, 3)
	_ok("changer partout change la base", a.modifie("wagons/base") and f.dependants("wagons/base").size() >= 48)
	await _photo("4_partout")
	a.defait()
	_ok("annulé", not a.modifie("wagons/base"))
	await _clic(_ecran(Vector3(-15, 0, 8)))
	_ok("clic sur une pièce la choisit", a._entree(a.sel).get("origine", "") == "wagons/base", a.sel)
	if a.nom != "wagons/essai_atelier" or f.rec.keys().filter(a.modifie) != [a.nom]:
		_ok("seul le modèle d'essai a changé, on peut enregistrer", false, a.nom)      # sinon on n'écrit rien
		return
	# enregistrer, puis modifier une brique comme le ferait MagicaVoxel
	a.variante("lumieres/phare", "phare_essai")
	for e: Dictionary in f.rec[a.nom].pieces:
		e.brique = "lumieres/phare_essai"
	await _touche(KEY_S, true)
	while a.occupe:
		await _attend(1)
	var m := "res://modeles/wagons/essai_atelier.vox"
	_ok("Ctrl+S fabrique le modèle", FileAccess.file_exists(m) and not a.non_enregistre())
	var avant := FileAccess.get_md5(m)
	var v := "res://briques/lumieres/phare_essai.vox"
	await get_tree().create_timer(2.1).timeout
	var w := FileAccess.open(v, FileAccess.WRITE)
	w.store_buffer(FileAccess.get_file_as_bytes("res://briques/blocs/bloc_8.vox"))
	w.close()
	await get_tree().create_timer(3.5).timeout
	_ok("la brique changée sur le disque refait le modèle toute seule", FileAccess.get_md5(m) != avant, [a.occupe, a.encore, a.horloge, a.message.text, a.dates.get("blumieres/phare_essai"), FileAccess.get_modified_time(v), f.rec[a.nom].pieces, a.nom])
	await _photo("5_brique_changee")
	# modèle final retouché à la main : on n'y touche pas
	w = FileAccess.open(m, FileAccess.WRITE)
	w.store_buffer(FileAccess.get_file_as_bytes(v))
	w.close()
	_ok("un modèle retouché à la main est gardé", f.fabrique("wagons/essai_atelier") == "retouche")
	for x: String in [m, m + ".import", v, "res://assemblages/wagons/essai_atelier.json"]:
		if FileAccess.file_exists(x):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(x))
	f.rec.erase("wagons/essai_atelier")
	f.journal.erase("wagons/essai_atelier")
	f.ecrit_journal()
	_ok("rien d'autre n'a bougé sur le disque", _empreintes() == avant_tout)
	_ok("MagicaVoxel trouvé", a._trouve_magica() != "")
	print("  ", a._trouve_magica())
	a.ouvre("wagons/_niveau5")
	await _photo("6_niveau5")
	a.ouvre("camion/cab")
	await _photo("7_camion")
	a._ouvre_menu()
	await get_tree().create_timer(2).timeout
	await _photo("8_menu")
	a.menu.hide()
	a.cherche.text = ""
	a._filtre()
	a._dialogue_nouveau()
	await _photo("9_nouveau")


func _symetrique(r: Dictionary) -> bool:
	var g := {}
	for i in range(0, r.vox.size(), 4):
		g[Vector3i(r.vox[i], r.vox[i + 1], r.vox[i + 2])] = r.vox[i + 3]
	for c: Vector3i in g:
		if g.get(Vector3i(r.taille.x - 1 - c.x, c.y, c.z), 0) != g[c]:
			return false
	return true


func _empreintes() -> Dictionary:
	var r := {}
	for d: Array in [["res://briques/", "vox"], ["res://assemblages/", "json"], ["res://modeles/", "vox"]]:
		for n in a.Fabrique.liste(d[0], d[1]):
			r[d[0] + n] = FileAccess.get_md5(d[0] + n + "." + d[1])
	return r
