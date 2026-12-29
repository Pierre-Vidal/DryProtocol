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


## Tire une poignée (0 à 2) de n voxels, comme à la souris.
func _tire(k: int, n: int, lache := true) -> void:
	var g: Node3D = a.vue.fleches
	var u: Vector3 = g.DIR[k]
	var ou := func(p: Vector3) -> Vector2: return a.vue.global_position + a.vue.cam.unproject_position(p) * a.vue.size / Vector2(a.vue.vue.size)
	var p0 := g.position + u * g.scale.x * 0.8
	_souris(ou.call(p0))
	await _attend(1)
	_ok("la poignée %d s'allume" % k, g.survol == k, g.survol)
	_souris(ou.call(p0), 1, true)
	for i in 4:
		_souris(ou.call(p0 + u * n * (i + 1) / 4.0), 0, false, 1)
		await _attend(1)
	if lache:
		_souris(ou.call(p0 + u * n), 1, false)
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
	await _clic(await _dans_biblio("pieces/lumieres/phare"))
	_ok("la brique est en main", a.main_.get("brique", "") == "pieces/lumieres/phare", a.main_)
	var haut := _ecran(Vector3(6, 14, 25))
	_souris(haut)
	await _attend(2)
	await _photo("2_en_main")
	await _clic(haut)
	var p: Dictionary = f.rec[a.nom].pieces.back() if f.rec[a.nom].pieces.size() else {}
	_ok("posée sur le réservoir", not p.is_empty() and p.brique == "pieces/lumieres/phare" and p.pos[2] in [24, 25] and absi(p.pos[0] - 6) <= 2, p)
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
	var q := _ecran((Vector3(b[0]) + Vector3(b[1])) * 0.5)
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
	_ok("tirée à la souris vers l'avant", p.pos[1] < -15 and p.pos[2] in [13, 14, 15] and p.brique == "pieces/lumieres/phare" and a.main_.is_empty(), p)
	# les flèches
	var etapes: int = a.passe.size()
	for k in 3:
		var de: Array = a._entree(a.sel).p.pos.duplicate()
		await _tire(k, 7 if k else 4)
		var fin: Array = a._entree(a.sel).p.pos
		var veut := de.duplicate()
		veut[k] += 7 if k else 4
		_ok("la flèche %d déplace juste sur son axe" % k, fin == veut, [de, fin])
	_ok("une étape d'annulation par flèche tirée", a.passe.size() == etapes + 3, a.passe.size() - etapes)
	await _photo("3b_fleches")
	var la: Array = a._entree(a.sel).p.pos.duplicate()
	await _tire(2, 9, false)
	await _photo("3c_en_tirant")
	await _touche(KEY_ESCAPE)
	_souris(Vector2(10, 10), 1, false)
	_ok("Échap annule la flèche", a._entree(a.sel).p.pos == la and a.tirees.is_empty() and a.passe.size() == etapes + 3)
	for v: Array in [[0.0, 0.0], [PI / 2, 0.0], [0.0, 1.55]]:
		a.vue.regarde(v[0], v[1], true)
		var c: Vector2 = _ecran(Vector3(-15, -4, 10)) - a.vue.global_position
		_ok("vue droite : le point visé est le bon", a.vue.ecran(a.vue.vise(c).point).distance_to(c) < 1.5)
	await _photo("3d_dessus")
	a.vue.regarde(0.7, 0.45, false)
	# taille
	var t0: Vector3i = a._boites(a._entree(a.sel).p)[0][1] - a._boites(a._entree(a.sel).p)[0][0]
	a.agrandit(2)
	var t1: Vector3i = a._boites(a._entree(a.sel).p)[0][1] - a._boites(a._entree(a.sel).p)[0][0]
	_ok("taille × 2", (t1 - t0 * 2).length() < 1.8, [t0, t1])
	_ok("toujours symétrique", _symetrique(a.vue.plan))
	a.agrandit(1)
	_ok("taille × 1 : comme avant", not a._entree(a.sel).p.has("taille"))
	# plusieurs pièces d'un coup
	var seul: int = a.sel
	a.double()
	a._pose([0, 20, 40])
	a._choisie(a.l.map(func(e: Dictionary) -> int: return e.p.id).find(seul), true)
	_ok("deux pièces choisies", a.choix.size() == 2, a.choix)
	var za: Array = a._choisies().map(func(e: Dictionary) -> int: return e.p.pos[2])
	await _tire(2, 5)
	_ok("la flèche les déplace ensemble", a._choisies().map(func(e: Dictionary) -> int: return e.p.pos[2] - 5) == za, za)
	await _photo("3e_deux_pieces")
	a.copie()
	var np: int = f.rec[a.nom].pieces.size()
	a.colle()
	_ok("copier-coller", f.rec[a.nom].pieces.size() == np + 2)
	a.enleve()
	a.choix.assign([f.rec[a.nom].pieces.back().id])
	a.enleve()
	_ok("enlevées", f.rec[a.nom].pieces.size() == 1, f.rec[a.nom].pieces)
	# les arbres
	_ok("tous les modèles sont dans l'arbre", a.i_modeles.size() == f.rec.size())
	_ok("le modèle ouvert est choisi dans l'arbre", a.modeles.get_selected() == a.i_modeles[a.nom])
	_ok("toutes les briques servent ou sont rangées", a._tous(a.dossiers.get_root()).size() > 25)
	var chemins := {}
	for n: String in f.rec:
		chemins["/".join(a.Arbo.chemin(n, f.rec))] = n
	_ok("aucun nom en double dans l'arbre", chemins.size() == f.rec.size(), f.rec.keys().filter(func(n: String) -> bool: return not chemins.values().has(n)))
	for n: String in f.rec:
		_manque(n, f)
	# un seul tonneau pour tout le jeu
	var tonneaux: Array = f.utilisateurs("chargement/tonneaux/tonneau")
	_ok("le même tonneau partout", ["wagons/bar1", "tourelles/tbar1", "ennemis/kami", "decor/baril", "objets/fut", "icones/i_cad"].all(func(n: String) -> bool: return tonneaux.has(n)), tonneaux)
	# pièce commune : seulement ici, puis partout
	var roue: Array = f.pieces("wagons/base").filter(func(e: Dictionary) -> bool: return e.p.brique == "pieces/roues/roue_wagon")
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
	_ok("changer partout change la base", a.modifie("wagons/base") and f.dependants("wagons/base").size() >= 45)
	await _photo("4_partout")
	a.defait()
	_ok("annulé", not a.modifie("wagons/base"))
	await _clic(_ecran(Vector3(-15, 0, 8)))
	_ok("clic sur une pièce la choisit", a._entree(a.sel).get("origine", "") == "wagons/base", a.sel)
	if a.nom != "wagons/essai_atelier" or f.rec.keys().filter(a.modifie) != [a.nom]:
		_ok("seul le modèle d'essai a changé, on peut enregistrer", false, a.nom)      # sinon on n'écrit rien
		return
	# enregistrer, puis modifier une brique comme le ferait MagicaVoxel
	a.variante("pieces/lumieres/phare", "pieces/lumieres/phare_essai")
	for e: Dictionary in f.rec[a.nom].pieces:
		e.brique = "pieces/lumieres/phare_essai"
	await _touche(KEY_S, true)
	while a.occupe:
		await _attend(1)
	var m := "res://modeles/wagons/essai_atelier.vox"
	_ok("Ctrl+S fabrique le modèle", FileAccess.file_exists(m) and not a.non_enregistre())
	var avant := FileAccess.get_md5(m)
	var v := "res://briques/pieces/lumieres/phare_essai.vox"
	await get_tree().create_timer(2.1).timeout
	var w := FileAccess.open(v, FileAccess.WRITE)
	w.store_buffer(FileAccess.get_file_as_bytes("res://briques/blocs/bloc_8.vox"))
	w.close()
	await get_tree().create_timer(3.5).timeout
	_ok("la brique changée sur le disque refait le modèle toute seule", FileAccess.get_md5(m) != avant, [a.occupe, a.encore, a.horloge, a.message.text, a.dates.get("bpieces/lumieres/phare_essai"), FileAccess.get_modified_time(v), f.rec[a.nom].pieces, a.nom])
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
	a._remplit_modeles()
	f.ecrit_journal()
	_ok("rien d'autre n'a bougé sur le disque", _empreintes() == avant_tout)
	_ok("MagicaVoxel trouvé", a._trouve_magica() != "")
	print("  ", a._trouve_magica())
	a.ouvre("wagons/_niveau5")
	await _photo("6_niveau5")
	a.ouvre("camion/cab")
	await _photo("7_camion")
	a.ouvre("ennemis/kami")
	a.montre_brique("chargement/tonneaux/tonneau")
	for i in 300:
		if a.vign.file.is_empty(): break
		await _attend(1)
	await _photo("8_kamikaze")
	a._dialogue_nouveau()
	await _photo("9_nouveau")


func _manque(n: String, f: RefCounted) -> void:
	if f.manquantes(n).size():
		_ok("briques présentes : " + n, false, f.manquantes(n))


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
