@tool
extends Control
## L'éditeur du hub : on peint le sol, on pose les bâtiments, les gens et le décor, et on écrit ce que les gens disent.
## Marche comme onglet de l'Atelier dans Godot, ou depuis le menu du jeu, ou tout seul (editeur_hub.tscn, F6).
## Tout est enregistré dans hub/hub.json et hub/dialogues/*.txt.

signal essaie                            # dans Godot : l'extension lance le jeu dans le hub

const Vue := preload("vue_hub.gd")
const Mini := preload("mini.gd")
const Arbo := preload("arbo.gd")
const SOLS := [[".", "d9a35c"], ["r", "4a4038"], ["b", "e6c285"], ["#", "9a4a2a"], ["n", "e8b873"], ["g", "cfe4ee"], ["a", "a6e01a"]]
const FAMILLES := {"Personnages": ["gens"], "Bâtiments": ["lieux", "aventure"], "Vie": ["vie"], "Décor": ["decor", "objets"], "Véhicules": ["ennemis"], "Zombies": ["zombies"]}
const PRISES := ["camion", "wagons", "tourelles", "ennemis", "boss", "decor", "objets", "icones", "zombies", "aventure", "lieux", "gens", "vie", "scenes"]
const AIDE := "Clic : choisir   ·   Tirer : déplacer   ·   Clic droit tiré : bouger la vue   ·   Molette : zoom   ·   R : tourner   ·   + et - : taille   ·   Suppr : enlever"
const TOUCHES := "OBJETS
Clic sur une image à gauche, puis clic sur la carte : poser
Clic sur un objet : le choisir (Ctrl ou Maj : plusieurs)
Tirer un objet : le déplacer
Tirer dans le vide : un rectangle pour choisir plusieurs objets
R : tourner de 15 degrés (Maj+R : dans l'autre sens)
+ et - (ou Ctrl+molette) : plus grand, plus petit
Alt+clic : prendre une seule moitié d'un bateau
Flèches : pousser un peu (Maj : beaucoup)
Ctrl+D : copier      Suppr : enlever      Échap : lâcher

SOL
Choisis une matière à gauche, puis peins avec le clic
Maj+clic : une ligne droite depuis le dernier point (pour les routes)
[ et ] : pinceau plus petit, plus grand

VUE
Clic droit tiré : bouger      Molette : zoom      F : aller sur l'objet choisi

Ctrl+Z, Ctrl+Y : annuler, refaire      Ctrl+S : enregistrer"

var hub: Hub
var chemin := Hub.FICHIER
var dossier_textes := Dialogues.DOSSIER
var vue: Vue
var mini: Mini
var pret := false
var suivant := 0                         # prochaine clé d'objet
var choix: Array = []                    # clés des objets choisis
var en_main := ""                        # modèle qu'on va poser
var cap_main := 0.0
var taille_main := 1.0
var matiere := ""                        # lettre du sol qu'on peint
var rayon := 2.0                         # rayon du pinceau, en carrés
var passe: Array = []
var futur: Array = []
var propre := {}                         # l'état enregistré
var textes := {}                         # personnage -> texte changé, pas encore enregistré
var geste := ""                          # "peint", "tire", "lasso"
var depuis := Vector2.ZERO               # début du geste, sur la carte
var depuis_ecran := Vector2.ZERO
var avant := {}                          # places des objets au début du geste
var etat0 := {}                          # état au début du geste
var dernier := Vector2.INF               # dernier point peint
var zone := Rect2i()                     # carrés à refaire à la prochaine image

var message: Label
var b_enreg: Button
var b_defaire: Button
var b_refaire: Button
var b_vue: Button
var boutons_sol := {}
var glisse_rayon: HSlider
var famille: OptionButton
var cherche: LineEdit
var liste: ItemList
var images := {}
var titre_fiche: Label
var fiche: VBoxContainer
var c_x: SpinBox
var c_y: SpinBox
var c_a: SpinBox
var c_t: SpinBox
var ligne_t: HBoxContainer
var bloc_texte: VBoxContainer
var ecrit: TextEdit
var c_large: SpinBox
var c_haut: SpinBox
var avis: Label
var _calme := false


func _ready() -> void:
	if is_visible_in_tree(): _construit()
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree(): _construit())


# ---------------- écran ----------------
func _construit() -> void:
	if pret: return
	pret = true
	hub = Hub.new(chemin)
	_numerote()
	var fond := PanelContainer.new()
	fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fond)
	var tout := VBoxContainer.new()
	fond.add_child(tout)
	var haut := HBoxContainer.new()
	tout.add_child(haut)
	b_enreg = _bouton(haut, "Enregistrer", enregistre, "Ctrl+S")
	b_defaire = _bouton(haut, "Annuler", defait, "Ctrl+Z")
	b_refaire = _bouton(haut, "Refaire", refait, "Ctrl+Y")
	_bouton(haut, "Essayer le hub", _essaie, "Enregistre, puis lance le jeu directement dans le hub")
	haut.add_child(VSeparator.new())
	b_vue = _bouton(haut, "Vue de dessus", func() -> void:
		vue.incline = 58.0 if vue.incline > 80.0 else 89.9
		b_vue.text = "Vue du jeu" if vue.incline > 80.0 else "Vue de dessus"
		vue.camera(), "Change l'angle de la caméra")
	_bouton(haut, "Toute la carte", func() -> void: vue.cadre_tout(), "Voir toute la carte")
	_bouton(haut, "Touches", func() -> void:
		var d := AcceptDialog.new()
		d.title = "Souris et clavier"
		d.dialog_text = TOUCHES
		add_child(d)
		d.popup_centered()
		d.visibility_changed.connect(d.queue_free), TOUCHES)
	if not Engine.is_editor_hint():
		_bouton(haut, "Retour au jeu", func() -> void: _quitte("res://principal.tscn"), "Revenir au menu du jeu")
	message = Label.new()
	message.size_flags_horizontal = SIZE_EXPAND_FILL
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	message.clip_text = true
	haut.add_child(message)
	var milieu := HSplitContainer.new()
	milieu.size_flags_vertical = SIZE_EXPAND_FILL
	tout.add_child(milieu)
	milieu.add_child(_palette())
	var droite := HSplitContainer.new()
	droite.size_flags_horizontal = SIZE_EXPAND_FILL
	milieu.add_child(droite)
	droite.add_child(_panneau_vue())
	droite.add_child(_panneau_fiche())
	mini = Mini.new()
	mini.prete.connect(_image)
	add_child(mini)
	vue.montre(hub)
	propre = _etat()
	_remplit()
	_choisit([])
	_maj()
	await get_tree().process_frame
	vue.cadre_tout()


func _bouton(ou: Control, t: String, f: Callable, aide := "") -> Button:
	var b := Button.new()
	b.text = t
	b.tooltip_text = aide
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(f)
	ou.add_child(b)
	return b


func _titre(ou: Control, t: String) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Color("ffc56b"))
	ou.add_child(l)
	return l


func _palette() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 292
	_titre(v, "Peindre le sol")
	var g := GridContainer.new()
	g.columns = 2
	v.add_child(g)
	for q in SOLS:
		var b := _bouton(g, "  " + Hub.SORTES[q[0]], func() -> void: _prend_sol(q[0]), "Peindre : " + Hub.SORTES[q[0]])
		var im := Image.create(18, 18, false, Image.FORMAT_RGBA8)
		im.fill(Color(q[1]))
		b.icon = ImageTexture.create_from_image(im)
		b.toggle_mode = true
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.custom_minimum_size.x = 140
		boutons_sol[q[0]] = b
	var h := HBoxContainer.new()
	v.add_child(h)
	var l := Label.new()
	l.text = "Pinceau"
	h.add_child(l)
	glisse_rayon = HSlider.new()
	glisse_rayon.min_value = 0.5
	glisse_rayon.max_value = 12
	glisse_rayon.step = 0.5
	glisse_rayon.value = rayon
	glisse_rayon.size_flags_horizontal = SIZE_EXPAND_FILL
	glisse_rayon.size_flags_vertical = SIZE_SHRINK_CENTER
	glisse_rayon.focus_mode = Control.FOCUS_NONE
	glisse_rayon.value_changed.connect(func(x: float) -> void: rayon = x)
	h.add_child(glisse_rayon)
	_bouton(v, "Falaise tout autour", entoure, "Ferme la carte avec une falaise. La route garde ses ouvertures.")
	v.add_child(HSeparator.new())
	_titre(v, "Poser un objet")
	famille = OptionButton.new()
	for f in FAMILLES: famille.add_item(f)
	famille.add_item("Repères")
	famille.add_item("Mes modèles")
	famille.focus_mode = Control.FOCUS_NONE
	famille.item_selected.connect(func(_i: int) -> void:
		cherche.text = ""
		_remplit())
	v.add_child(famille)
	cherche = LineEdit.new()
	cherche.placeholder_text = "Chercher partout"
	cherche.clear_button_enabled = true
	cherche.text_changed.connect(func(_t: String) -> void: _remplit())
	v.add_child(cherche)
	liste = ItemList.new()
	liste.size_flags_vertical = SIZE_EXPAND_FILL
	liste.icon_mode = ItemList.ICON_MODE_TOP
	liste.max_columns = 0
	liste.fixed_column_width = 84
	liste.fixed_icon_size = Vector2i(Mini.COTE, Mini.COTE)
	liste.max_text_lines = 2
	liste.same_column_width = true
	liste.focus_mode = Control.FOCUS_NONE
	liste.add_theme_font_size_override("font_size", 11)
	liste.item_clicked.connect(func(i: int, _p: Vector2, b: int) -> void:
		if b == MOUSE_BUTTON_LEFT: prend(liste.get_item_metadata(i)))
	v.add_child(liste)
	return v


func _panneau_vue() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	var c := Control.new()
	c.size_flags_vertical = SIZE_EXPAND_FILL
	c.custom_minimum_size = Vector2(300, 250)
	c.clip_contents = true
	v.add_child(c)
	vue = Vue.new()
	vue.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	c.add_child(vue)
	c.add_child(vue.lasso)
	vue.presse.connect(_presse)
	vue.bouge.connect(_bouge)
	vue.relache.connect(_relache)
	vue.clic_droit.connect(_lache)
	vue.touche.connect(_touche)
	vue.grandit.connect(func(plus: bool) -> void: agrandit(1.1 if plus else 1.0 / 1.1))
	var l := Label.new()
	l.text = AIDE
	l.add_theme_font_size_override("font_size", 12)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	return v


func _panneau_fiche() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 330
	titre_fiche = _titre(v, "")
	titre_fiche.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fiche = VBoxContainer.new()
	v.add_child(fiche)
	var g := GridContainer.new()
	g.columns = 2
	fiche.add_child(g)
	c_x = _nombre(g, "Gauche / droite", 0, 6000, func(_v: float) -> void: _champs())
	c_y = _nombre(g, "Haut / bas", 0, 6000, func(_v: float) -> void: _champs())
	c_a = _nombre(g, "Angle", -360, 720, func(_v: float) -> void: _champs())
	ligne_t = HBoxContainer.new()
	fiche.add_child(ligne_t)
	c_t = _nombre(ligne_t, "Taille", Hub.PETIT * 100, Hub.GRAND * 100, func(v: float) -> void:
		if not _calme and choix.size(): agrandit(v / 100.0 / _objet(choix[0]).get("t", 1.0)))
	c_t.suffix = "%"
	c_t.step = 5
	_bouton(ligne_t, " - ", agrandit.bind(1.0 / 1.1), "Plus petit : touche -")
	_bouton(ligne_t, " + ", agrandit.bind(1.1), "Plus grand : touche +")
	var h := HBoxContainer.new()
	fiche.add_child(h)
	_bouton(h, "Tourner", tourne.bind(15.0), "R")
	_bouton(h, "Copier", copie, "Ctrl+D")
	_bouton(h, "Enlever", enleve, "Suppr")
	bloc_texte = VBoxContainer.new()
	bloc_texte.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(bloc_texte)
	_titre(bloc_texte, "Ce qu'il dit")
	var l := Label.new()
	l.text = "Une ligne = une bulle.  « == » commence une partie : bonjour, une question au choix, arme, au revoir."
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", 12)
	bloc_texte.add_child(l)
	ecrit = TextEdit.new()
	ecrit.size_flags_vertical = SIZE_EXPAND_FILL
	ecrit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	ecrit.add_theme_font_size_override("font_size", 14)
	ecrit.text_changed.connect(func() -> void:
		if _calme or choix.size() != 1: return
		textes[_objet(choix[0]).id] = ecrit.text
		_maj())
	ecrit.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and e.is_command_or_control_pressed() and e.keycode == KEY_S:
			enregistre()
			ecrit.accept_event())
	bloc_texte.add_child(ecrit)
	var bas := VBoxContainer.new()
	v.add_child(bas)
	bas.add_child(HSeparator.new())
	_titre(bas, "La carte")
	g = GridContainer.new()
	g.columns = 2
	bas.add_child(g)
	c_large = _nombre(g, "Largeur (carrés)", 40, Hub.MAXI, func(_v: float) -> void: _taille())
	c_haut = _nombre(g, "Hauteur (carrés)", 30, Hub.MAXI, func(_v: float) -> void: _taille())
	avis = Label.new()
	avis.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	avis.custom_minimum_size = Vector2(300, 0)
	avis.add_theme_color_override("font_color", Color("ff9d6e"))
	bas.add_child(avis)
	return v


func _nombre(ou: Control, t: String, a: float, b: float, f: Callable) -> SpinBox:
	var l := Label.new()
	l.text = t
	l.size_flags_horizontal = SIZE_EXPAND_FILL
	ou.add_child(l)
	var s := SpinBox.new()
	s.min_value = a
	s.max_value = b
	s.custom_minimum_size.x = 120
	s.value_changed.connect(f)
	ou.add_child(s)
	return s


# ---------------- palette ----------------
func nom_de(id: String) -> String:
	if id == "depart": return "Départ du camion"
	if id == "sortie": return "Sortie du hub"
	if id == "reprise": return "Retour du camion"
	if id == "controle": return "Contrôle des drones"
	if Hub.personne(id): return Dialogues.de(id).nom
	if id.begins_with("roc") and id.substr(3).is_valid_int(): return "Rocher %d" % (id.substr(3).to_int() + 1)
	return Arbo.NOMS.get(id.get_file(), Arbo.joli(id))


func _modeles(dossiers: Array) -> Array:
	var l := []
	for d in dossiers:
		for f in DirAccess.get_files_at("res://modeles/" + d):
			if f.ends_with(".vox"): l.append(f.trim_suffix(".vox") if d in PRISES else d + "/" + f.trim_suffix(".vox"))
	return l


func _remplit() -> void:
	liste.clear()
	var f := famille.get_item_text(famille.selected)
	var l := []
	if cherche.text.strip_edges() != "":
		for k in FAMILLES: l.append_array(_modeles(FAMILLES[k]))
		l.append_array(Hub.REPERES)
		var c := cherche.text.strip_edges().to_lower()
		l = l.filter(func(i: String) -> bool: return i.contains(c) or nom_de(i).to_lower().contains(c))
	elif f == "Repères": l = Hub.REPERES.duplicate()
	elif f == "Mes modèles": l = _modeles(Array(DirAccess.get_directories_at("res://modeles")).filter(func(d: String) -> bool: return not d in PRISES))
	else: l = _modeles(FAMILLES[f])
	for id: String in l:
		var i := liste.add_item(nom_de(id), images.get(id))
		liste.set_item_metadata(i, id)
		liste.set_item_tooltip(i, nom_de(id))
		if not images.has(id) and id != "sortie" and not mini.file.has(id): mini.file.append("cab0" if id == "depart" else "cab" if id == "reprise" else "controle_drones" if id == "controle" else id)
	if l.is_empty(): liste.add_item("Rien ici pour l'instant", null, false)


func _image(id: String, t: Texture2D) -> void:
	images[id] = t
	if id == "cab": images["reprise"] = t
	if id == "cab0": images["depart"] = t
	for i in liste.item_count:
		if liste.get_item_metadata(i) == id or (id == "cab" and liste.get_item_metadata(i) == "reprise") or (id == "cab0" and liste.get_item_metadata(i) == "depart"): liste.set_item_icon(i, t)


## Prend un modèle en main : le prochain clic le pose.
func prend(id: Variant) -> void:
	if id == null: return
	_lache()
	_choisit([])
	en_main = id
	cap_main = 0.0
	taille_main = 1.0
	vue.habille(vue.fantome, id)
	vue.fantome.show()
	vue.fantome.position.y = -1000
	_dit("Clique sur la carte pour poser : %s.  R : tourner, + et - : taille, clic droit : lâcher." % nom_de(id))


func _prend_sol(l: String) -> void:
	var deja := matiere == l
	_lache()
	if deja: return
	_choisit([])
	matiere = l
	boutons_sol[l].button_pressed = true
	_dit("Peins avec le clic.  Maj+clic : ligne droite.  Clic droit : arrêter.")


func _lache() -> void:
	en_main = ""
	matiere = ""
	dernier = Vector2.INF
	for b in boutons_sol.values(): b.set_pressed_no_signal(false)
	vue.fantome.hide()
	vue.pinceau(Vector2.ZERO, 0)
	_dit("")


# ---------------- objets ----------------
func _numerote() -> void:
	for q in hub.objets:
		if not q.has("k"):
			q.k = suivant
			suivant += 1


func _objet(k: int) -> Dictionary:
	for q in hub.objets:
		if q.k == k: return q
	return {}


func unique(id: String) -> bool:
	return id in Hub.REPERES or Hub.personne(id)


func pose(id: String, p: Vector2, a := 0.0, t := 1.0) -> int:
	_retient()
	if unique(id):                       # il n'y en a qu'un : on le déplace
		for q in hub.objets.filter(func(o: Dictionary) -> bool: return o.id == id):
			hub.objets.erase(q)
			vue.enleve(q.k)
	p = p.clamp(Vector2.ZERO, hub.taille())
	var q := {"id": id, "x": roundf(p.x), "y": roundf(p.y), "a": a, "k": suivant}
	if t != 1.0 and not unique(id): q.t = t
	suivant += 1
	hub.objets.append(q)
	vue.ajoute(q)
	_maj()
	return q.k


func _choisit(l: Array) -> void:
	choix = l
	vue.encadre(choix)
	_fiche()


func enleve() -> void:
	if choix.is_empty(): return
	_retient()
	for k in choix:
		hub.objets.erase(_objet(k))
		vue.enleve(k)
	_choisit([])
	_maj()


func copie() -> void:
	var l := choix.map(_objet).filter(func(q: Dictionary) -> bool: return not unique(q.id))
	if l.is_empty(): return
	_retient()
	var n := []
	for q in l:
		var c: Dictionary = q.duplicate()
		c.x += 48.0
		c.y += 48.0
		c.k = suivant
		suivant += 1
		hub.objets.append(c)
		vue.ajoute(c)
		n.append(c.k)
	_choisit(n)
	_maj()


## Tourne les objets choisis, autour de leur milieu s'il y en a plusieurs.
func tourne(d: float) -> void:
	if choix.is_empty(): return
	_retient()
	var l := choix.map(_objet)
	var m := Vector2.ZERO
	for q in l: m += Vector2(q.x, q.y) / l.size()
	for q in l:
		var p := m + (Vector2(q.x, q.y) - m).rotated(deg_to_rad(d))
		if l.size() > 1:
			q.x = p.x
			q.y = p.y
		q.a = fposmod(q.a + d, 360.0)
		vue.place(q)
	_fiche()
	_maj()


## Agrandit k fois ce qu'on tient, ou les objets choisis. Plusieurs objets s'écartent aussi, pour rester bien placés.
func agrandit(k: float) -> void:
	if en_main != "":
		if not unique(en_main):
			taille_main = clampf(snappedf(taille_main * k, 0.01), Hub.PETIT, Hub.GRAND)
			vue.fantome.scale = Vector3.ONE * taille_main
			_dit("Taille : %d %%" % roundi(taille_main * 100))
		return
	var l := choix.map(_objet).filter(func(q: Dictionary) -> bool: return not unique(q.id))
	if l.is_empty():
		if choix.size(): _dit("Les personnages, le départ et la sortie gardent leur taille.")
		return
	for q in l: k = clampf(k, Hub.PETIT / q.get("t", 1.0), Hub.GRAND / q.get("t", 1.0))      # tous ensemble, ou pas du tout
	if absf(k - 1.0) < 0.004:
		_dit("C'est la taille maximum." if l[0].get("t", 1.0) > 1.0 else "C'est la taille minimum.")
		return _fiche()
	_retient()
	var m := Vector2.ZERO
	for q in l: m += Vector2(q.x, q.y) / l.size()
	for q in l:
		q.t = q.get("t", 1.0) * k
		if absf(q.t - 1.0) < 0.006: q.erase("t")
		var p := (m + (Vector2(q.x, q.y) - m) * k).clamp(Vector2.ZERO, hub.taille()) if l.size() > 1 else Vector2(q.x, q.y)
		q.x = p.x
		q.y = p.y
		vue.place(q)
	_dit("Taille : %d %%" % roundi(l[0].get("t", 1.0) * 100))
	_fiche()
	_maj()


## Un bateau est en deux morceaux : on prend toujours les deux ensemble.
func _moitie(k: int) -> Array:
	var q := _objet(k)
	var autre: String = {"cargo_avant": "cargo_arriere", "cargo_arriere": "cargo_avant", "petrolier_avant": "petrolier_arriere", "petrolier_arriere": "petrolier_avant"}.get(q.id, "")
	for o in hub.objets:
		if o.id == autre and Vector2(o.x, o.y).distance_to(Vector2(q.x, q.y)) < 230.0 * q.get("t", 1.0): return [k, o.k]
	return [k]


func pousse(d: Vector2) -> void:
	if choix.is_empty(): return
	_retient()
	for q in choix.map(_objet):
		q.x = clampf(q.x + d.x, 0, hub.taille().x)
		q.y = clampf(q.y + d.y, 0, hub.taille().y)
		vue.place(q)
	_fiche()
	_maj()


func _fiche() -> void:
	_calme = true
	fiche.visible = not choix.is_empty()
	var q: Dictionary = _objet(choix[0]) if choix.size() == 1 else {}
	titre_fiche.text = nom_de(q.id) if q else ("Le bateau (ses deux moitiés)" if choix.size() == 2 and _moitie(choix[0]).size() == 2 and choix.has(_moitie(choix[0])[1]) else "%d objets choisis" % choix.size() if choix.size() else "Rien de choisi")
	fiche.get_child(0).visible = not q.is_empty()
	var tailles := choix.map(_objet).filter(func(o: Dictionary) -> bool: return not unique(o.id))
	ligne_t.visible = not tailles.is_empty()
	if tailles.size(): c_t.value = tailles[0].get("t", 1.0) * 100.0
	if q:
		c_x.value = q.x
		c_y.value = q.y
		c_a.value = q.a
	var parle: bool = not q.is_empty() and Hub.personne(q.id)
	bloc_texte.visible = parle
	if parle:
		ecrit.text = textes.get(q.id, FileAccess.get_file_as_string(dossier_textes + q.id + ".txt"))
		titre_fiche.text += ", donne : " + ("le boost" if q.id == Hub.MECANO else Reglages.REM[Hub.wagon_de(q.id)].nom)
	c_large.value = hub.largeur
	c_haut.value = hub.hauteur
	_calme = false


func _champs() -> void:
	if _calme or choix.size() != 1: return
	_retient()
	var q := _objet(choix[0])
	q.x = c_x.value
	q.y = c_y.value
	q.a = fposmod(c_a.value, 360.0)
	vue.place(q)
	_maj()


# ---------------- sol ----------------
func peint(p: Vector2) -> void:
	var l := matiere.unicode_at(0)
	var c := p / Hub.CARRE
	var r := rayon
	var z := Rect2i(Vector2i((c - Vector2(r, r)).floor()), Vector2i.ONE * (ceili(r * 2.0) + 1)).intersection(Rect2i(0, 0, hub.largeur, hub.hauteur))
	for j in range(z.position.y, z.end.y):
		for i in range(z.position.x, z.end.x):
			if (Vector2(i + 0.5, j + 0.5) - c).length() <= maxf(r, 0.72): hub.cases[i + j * hub.largeur] = l
	zone = z if zone.size == Vector2i.ZERO else zone.merge(z)


func _trait(a: Vector2, b: Vector2) -> void:
	var n := maxi(1, ceili(a.distance_to(b) / (Hub.CARRE * maxf(0.4, rayon * 0.5))))
	for i in range(1, n + 1): peint(a.lerp(b, i / float(n)))


## Le sol a changé dans cette zone : pentes, morceaux du sol, et hauteur des objets posés dessus.
func _refait_sol(z: Rect2i) -> void:
	hub.adoucit(z)
	var r := Rect2(Vector2(z.position) * Hub.CARRE, Vector2(z.size) * Hub.CARRE).grow(Hub.CARRE * (Hub.ECART + 2))
	vue.sol.refait(r)
	for q in hub.objets:
		if r.has_point(Vector2(q.x, q.y)): vue.place(q)


func _process(_dt: float) -> void:
	if pret and zone.size != Vector2i.ZERO:
		var z := zone
		zone = Rect2i()
		_refait_sol(z)


func entoure() -> void:
	_retient()
	for j in hub.hauteur:
		for i in hub.largeur:
			var e := mini(mini(i, hub.largeur - 1 - i), mini(j, hub.hauteur - 1 - j))
			var l := hub.lettre(Vector2i(i, j))
			if e < 4 + (posmod(hash(Vector2i(i / 5, j / 5)), 3)) and l != "r" and l != "b": hub.cases[i + j * hub.largeur] = "#".unicode_at(0)
	hub.adoucit(Rect2i(0, 0, hub.largeur, hub.hauteur))
	vue.terrain_entier()
	for q in hub.objets: vue.place(q)
	_maj()


func _taille() -> void:
	if _calme: return
	_retient()
	var n := Vector2i(int(c_large.value), int(c_haut.value))
	var c := PackedByteArray()
	c.resize(n.x * n.y)
	c.fill(".".unicode_at(0))
	for j in mini(n.y, hub.hauteur):
		for i in mini(n.x, hub.largeur): c[i + j * n.x] = hub.cases[i + j * hub.largeur]
	hub.largeur = n.x
	hub.hauteur = n.y
	hub.cases = c
	for q in hub.objets:                 # personne ne reste dehors
		q.x = clampf(q.x, 0, hub.taille().x)
		q.y = clampf(q.y, 0, hub.taille().y)
	hub.adoucit(Rect2i(0, 0, n.x, n.y))
	vue.terrain_entier()
	for q in hub.objets: vue.place(q)
	_maj()


# ---------------- annuler, refaire ----------------
func _etat() -> Dictionary:
	return {"l": hub.largeur, "h": hub.hauteur, "c": hub.cases.duplicate(), "o": hub.objets.duplicate(true)}


func _pareil(a: Dictionary, b: Dictionary) -> bool:
	return a.l == b.l and a.h == b.h and a.c == b.c and a.o == b.o


func _retient(e := {}) -> void:
	passe.append(e if not e.is_empty() else _etat())
	if passe.size() > 120: passe.pop_front()
	futur.clear()


func _remet(e: Dictionary) -> void:
	var sol: bool = hub.cases != e.c or hub.largeur != e.l
	var z := Rect2i()
	if sol and hub.largeur == e.l and hub.hauteur == e.h:      # seulement ce qui a changé
		for i in hub.cases.size():
			if hub.cases[i] != e.c[i]:
				var r := Rect2i(i % hub.largeur, i / hub.largeur, 1, 1)
				z = r if z.size == Vector2i.ZERO else z.merge(r)
	hub.largeur = e.l
	hub.hauteur = e.h
	hub.cases = e.c.duplicate()
	hub.objets = e.o.duplicate(true)
	if sol and z.size != Vector2i.ZERO: _refait_sol_seul(z)
	elif sol:
		hub.adoucit(Rect2i(0, 0, hub.largeur, hub.hauteur))
		vue.terrain_entier()
	vue.objets()
	_choisit(choix.filter(func(k: int) -> bool: return not _objet(k).is_empty()))
	_maj()


func _refait_sol_seul(z: Rect2i) -> void:
	hub.adoucit(z)
	vue.sol.refait(Rect2(Vector2(z.position) * Hub.CARRE, Vector2(z.size) * Hub.CARRE).grow(Hub.CARRE * (Hub.ECART + 2)))


func defait() -> void:
	if passe.is_empty(): return
	futur.append(_etat())
	_remet(passe.pop_back())


func refait() -> void:
	if futur.is_empty(): return
	passe.append(_etat())
	_remet(futur.pop_back())


# ---------------- souris ----------------
func _presse(p: Vector2, e: InputEventMouseButton) -> void:
	if matiere != "":
		_retient()
		geste = "peint"
		if e.shift_pressed and dernier != Vector2.INF: _trait(dernier, p)
		else: peint(p)
		dernier = p
		return
	if en_main != "":
		var k := pose(en_main, p, cap_main, taille_main)
		if not e.shift_pressed and unique(en_main):
			_lache()
			_choisit([k])
		return
	var k := vue.sous(e.position)
	var plus: bool = e.ctrl_pressed or e.shift_pressed or e.meta_pressed
	depuis = p
	depuis_ecran = e.position
	if k < 0:
		geste = "lasso"
		if not plus: _choisit([])
		return
	if plus:
		_choisit(choix.filter(func(c: int) -> bool: return c != k) if choix.has(k) else choix + [k])
	elif e.alt_pressed: _choisit([k])
	elif not choix.has(k): _choisit(_moitie(k))
	if choix.has(k):
		geste = "tire"
		etat0 = _etat()
		avant.clear()
		for c in choix: avant[c] = Vector2(_objet(c).x, _objet(c).y)


func _bouge(p: Vector2, e: InputEventMouseMotion) -> void:
	if matiere != "":
		vue.pinceau(p, rayon * Hub.CARRE)
		if geste == "peint":
			_trait(dernier, p)
			dernier = p
	elif en_main != "":
		vue._met(vue.fantome, {"x": p.x, "y": p.y, "a": cap_main, "t": taille_main})
	elif geste == "tire":
		if e.position.distance_to(depuis_ecran) < 4.0 and _objet(choix[0]).x == avant[choix[0]].x: return
		for k in avant:
			var q := _objet(k)
			var n: Vector2 = (avant[k] + p - depuis).clamp(Vector2.ZERO, hub.taille()).round()
			q.x = n.x
			q.y = n.y
			vue.place(q)
	elif geste == "lasso":
		var r := Rect2(depuis_ecran, e.position - depuis_ecran).abs()
		vue.lasso.visible = r.size.length() > 6.0
		vue.lasso.position = r.position
		vue.lasso.size = r.size


func _relache(_p: Vector2) -> void:
	match geste:
		"tire":
			if not _pareil(etat0, _etat()): _retient(etat0)
			_fiche()
		"lasso":
			if vue.lasso.visible:
				var r := Rect2(vue.lasso.position, vue.lasso.size)
				var l := choix.duplicate()
				for q in hub.objets:
					if r.has_point(vue.a_l_ecran(Vector2(q.x, q.y))) and not l.has(q.k): l.append(q.k)
				_choisit(l)
			vue.lasso.hide()
	geste = ""
	_maj()


func _touche(e: InputEventKey) -> void:
	var c: bool = e.ctrl_pressed or e.meta_pressed
	var pas := 24.0 if e.shift_pressed else 4.0
	match e.keycode:
		KEY_S when c: enregistre()
		KEY_Z when c:
			if e.shift_pressed: refait()
			else: defait()
		KEY_Y when c: refait()
		KEY_D when c: copie()
		KEY_A when c: _choisit(hub.objets.map(func(q: Dictionary) -> int: return q.k))
		KEY_DELETE, KEY_BACKSPACE: enleve()
		KEY_ESCAPE:
			_lache()
			_choisit([])
		KEY_R:
			var d := -15.0 if e.shift_pressed else 15.0
			if en_main != "":
				cap_main = fposmod(cap_main + d, 360.0)
				vue.fantome.rotation.y = -deg_to_rad(cap_main) - PI
			else: tourne(d)
		KEY_F:
			if choix.size():
				var q := _objet(choix[0])
				vue.cible = Vector2(q.x, q.y)
				vue.dist = 1100
				vue.camera()
		KEY_LEFT: pousse(Vector2(-pas, 0))
		KEY_RIGHT: pousse(Vector2(pas, 0))
		KEY_UP: pousse(Vector2(0, -pas))
		KEY_DOWN: pousse(Vector2(0, pas))
		KEY_PLUS, KEY_EQUAL, KEY_KP_ADD: agrandit(1.1)
		KEY_MINUS, KEY_KP_SUBTRACT: agrandit(1.0 / 1.1)
		KEY_BRACKETLEFT: glisse_rayon.value -= 0.5
		KEY_BRACKETRIGHT: glisse_rayon.value += 0.5
		_: return
	vue.accept_event()


# ---------------- enregistrer, essayer ----------------
func non_enregistre() -> bool:
	return pret and (not textes.is_empty() or not _pareil(propre, _etat()))


func _dit(t: String) -> void:
	message.text = t


func _maj() -> void:
	b_enreg.disabled = not non_enregistre()
	b_defaire.disabled = passe.is_empty()
	b_refaire.disabled = futur.is_empty()
	var m := []
	for id in Lieux.TOUS:
		if not hub.objets.any(func(q: Dictionary) -> bool: return q.id == Lieux.TOUS[id].gens): m.append(nom_de(Lieux.TOUS[id].gens))
	var t := []
	if m.size(): t.append("Pas sur la carte : " + ", ".join(m) + ".")
	if not hub.objets.any(func(q: Dictionary) -> bool: return q.id == Hub.MECANO): t.append("Pas sur la carte : le mécano. Sans lui, pas de boost.")
	for q in ["depart", "sortie"]:
		if not hub.objets.any(func(o: Dictionary) -> bool: return o.id == q): t.append("Il manque : " + nom_de(q) + ".")
	for q in hub.objets:
		if (unique(q.id)) and hub.falaise(q.x, q.y) > 0.06: t.append(nom_de(q.id) + " est dans la falaise.")
	var gens := hub.objets.filter(func(o: Dictionary) -> bool: return o.id != "sortie" and unique(o.id))
	for q in hub.objets:                 # un bâtiment agrandi peut recouvrir quelqu'un
		if unique(q.id): continue
		var k: float = q.get("t", 1.0)
		for mur in Formes.murs(q.id):
			var c := Vector2(q.x, q.y) + Vector2(mur[0], mur[1]).rotated(deg_to_rad(q.a)) * k
			for o in gens:
				if c.distance_to(Vector2(o.x, o.y)) < mur[2] * k + 6.0:
					var s := "%s est dans : %s. Éloigne-le." % [nom_de(o.id), nom_de(q.id)]
					if not t.has(s): t.append(s)
	avis.text = "\n".join(t.slice(0, 5))
	avis.visible = not t.is_empty()


func enregistre() -> bool:
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f == null:
		_dit("Impossible d'écrire " + chemin)
		return false
	f.store_string(hub.texte())
	f.close()
	for id in textes:
		f = FileAccess.open(dossier_textes + id + ".txt", FileAccess.WRITE)
		if f == null:
			_dit("Impossible d'écrire le texte de " + id)
			return false
		f.store_string(textes[id].strip_edges(false, true) + "\n")
		f.close()
	textes.clear()
	propre = _etat()
	_maj()
	_dit("Enregistré.")
	return true


func _essaie() -> void:
	if not enregistre(): return
	if Engine.is_editor_hint(): essaie.emit()
	else: get_tree().change_scene_to_file("res://atelier/essai_hub.tscn")


func _quitte(scene: String) -> void:
	if not non_enregistre():
		get_tree().change_scene_to_file(scene)
		return
	var d := ConfirmationDialog.new()
	d.title = "Pas encore enregistré"
	d.dialog_text = "Tes changements ne sont pas enregistrés."
	d.ok_button_text = "Enregistrer et partir"
	d.cancel_button_text = "Rester"
	d.add_button("Partir sans enregistrer", true, "part")
	d.custom_action.connect(func(_a: StringName) -> void: get_tree().change_scene_to_file(scene))
	d.confirmed.connect(func() -> void:
		if enregistre(): get_tree().change_scene_to_file(scene))
	add_child(d)
	d.popup_centered()
