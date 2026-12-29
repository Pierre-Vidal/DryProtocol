@tool
extends Control
## L'atelier : on assemble des briques voxel pour faire les modèles du jeu.
## À gauche l'arbre des modèles et les pièces du modèle ouvert, au milieu la vue 3D, à droite les briques (les mêmes dossiers que dans MagicaVoxel) et la pièce choisie.
## Marche comme onglet de l'éditeur (addons/vox) ou tout seul (atelier.tscn, F6).

signal fichiers_ecrits(chemins: PackedStringArray)

const Fabrique := preload("fabrique.gd")
const Vue := preload("vue.gd")
const Vignettes := preload("vignettes.gd")
const Arbo := preload("arbo.gd")
const AIDE := "Tire une flèche pour déplacer sur son axe, un arc pour tourner   ·   Clic droit : tourner la vue, ou menu   ·   Molette : zoom"
const TOUCHES := "Clic : choisir une pièce (Ctrl ou Maj : plusieurs)
Tirer une flèche : déplacer sur cet axe
Cliquer un arc : un quart de tour
Tirer la pièce : la glisser sur le modèle
Clic droit : tourner la vue, ou le menu de la pièce
Molette : zoom, clic molette : glisser la vue

Flèches du clavier, Page haut / bas : un voxel (Maj : 5)
R, T, Y : tourner
M : miroir
F : zoomer sur la pièce
Ctrl+D : copier la pièce
Ctrl+C, Ctrl+V : copier d'un modèle à l'autre
Maj en posant une brique : en poser plusieurs
Suppr : enlever, Échap : lâcher
Ctrl+Z, Ctrl+Y : annuler, refaire
Ctrl+S : enregistrer"
const DEPLIES := ["Mes modèles", "Convoi", "Convoi/Wagons armés"]

var f: Fabrique
var nom := ""                                    # modèle ouvert
var choix: Array[int] = []                       # numéros (id) des pièces choisies, la dernière commande la fiche
var sel: int:                                    # la dernière choisie, ou -1
	get: return choix[-1] if choix.size() else -1
	set(v):
		choix.clear()
		if v != -1: choix.append(v)
var main_ := {}                                  # pièce en main : dictionnaire d'une pièce ; "id" >= 0 si on déplace une pièce existante
var tirees: Array[int] = []                      # pièces qu'on est en train de tirer avec une flèche
var l: Array = []                                # pièces montrées : [{p, origine}]
var presse: Array = []                           # pièces copiées avec Ctrl+C
var passe: Array = []
var futur: Array = []
var enregistrees := {}                           # nom -> texte de la recette sur le disque
var dates := {}
var empreintes := {}                             # brique -> md5, pour suivre un fichier déplacé ou renommé
var pret := false
var occupe := false
var signe_de_vie := 0
var encore := false
var forces: Array = []

var vue: Vue
var vign: Vignettes
var images := {}                                 # brique, ou "m:" + modèle -> petite image
var b_enreg: Button
var b_defaire: Button
var b_refaire: Button
var c_tourelle: CheckBox
var message: Label
var titre_modele: Label
var cherche_modele: LineEdit
var modeles: Tree
var i_modeles := {}                              # modèle -> sa ligne dans l'arbre
var plis := {}                                   # dossier -> plié ou non
var cherche: LineEdit
var dossiers: Tree
var dossier := ""                                # dossier de briques ouvert, "" : tous
var biblio: ItemList
var info_brique: Label
var b_utilisee: Button
var b_relie: Button
var parents: HFlowContainer
var peint: Array[ColorPickerButton] = []
var b_peint: Button
var arbre: Tree
var fiche: VBoxContainer
var vide_fiche: Label
var titre_piece: Label
var portee: OptionButton
var cotes: Array[SpinBox] = []
var c_taille: SpinBox
var c_miroir: CheckBox
var couleurs: HFlowContainer
var _calme := false                              # on remplit les champs : ne pas réagir
var _avant_couleur := {}
var horloge := 0.0


func _ready() -> void:
	f = Fabrique.new()
	_memorise()
	_note_dates()
	for n in Fabrique.liste(Fabrique.BRIQUES, "vox"):
		empreintes[n] = FileAccess.get_md5(Fabrique.BRIQUES + n + ".vox")
	if is_visible_in_tree():
		_construit()
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree(): _construit())


# ---------------- écran ----------------
func _construit() -> void:
	if pret:
		return
	pret = true
	var fond := PanelContainer.new()
	fond.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(fond)
	var tout := VBoxContainer.new()
	fond.add_child(tout)

	var haut := HBoxContainer.new()
	tout.add_child(haut)
	_bouton(haut, "Nouveau modèle…", _dialogue_nouveau, "Créer un modèle vide, une copie, ou un modèle qui suit celui qui est ouvert")
	b_enreg = _bouton(haut, "Enregistrer", enregistre, "Ctrl+S : enregistre et refait tous les modèles concernés")
	b_defaire = _bouton(haut, "Annuler", defait, "Ctrl+Z")
	b_refaire = _bouton(haut, "Refaire", refait, "Ctrl+Y")
	message = Label.new()
	message.size_flags_horizontal = SIZE_EXPAND_FILL
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	message.clip_text = true
	haut.add_child(message)

	var milieu := HSplitContainer.new()
	milieu.size_flags_vertical = SIZE_EXPAND_FILL
	tout.add_child(milieu)
	milieu.add_child(_panneau_modeles())
	var droite := HSplitContainer.new()
	droite.size_flags_horizontal = SIZE_EXPAND_FILL
	milieu.add_child(droite)
	droite.add_child(_panneau_vue())
	droite.add_child(_panneau_briques())

	vign = Vignettes.new()
	vign.f = f
	vign.prete.connect(_vignette)
	add_child(vign)
	_remplit_biblio()
	_remplit_modeles()
	ouvre("wagons/fla1" if f.rec.has("wagons/fla1") else (f.rec.keys()[0] if f.rec.size() else ""))
	_maj()


func _panneau_modeles() -> Control:
	var s := VSplitContainer.new()
	s.custom_minimum_size.x = 300
	var v := VBoxContainer.new()
	v.size_flags_vertical = SIZE_EXPAND_FILL
	v.size_flags_stretch_ratio = 1.5
	s.add_child(v)
	_titre(v, "Modèles")
	cherche_modele = LineEdit.new()
	cherche_modele.placeholder_text = "Chercher un modèle"
	cherche_modele.clear_button_enabled = true
	cherche_modele.text_changed.connect(func(_t: String) -> void: _remplit_modeles())
	v.add_child(cherche_modele)
	modeles = Tree.new()
	modeles.hide_root = true
	modeles.scroll_horizontal_enabled = false
	modeles.allow_rmb_select = true
	modeles.size_flags_vertical = SIZE_EXPAND_FILL
	modeles.item_selected.connect(func() -> void:
		var n: Variant = modeles.get_selected().get_metadata(0)
		if n and not _calme and n != nom:
			ouvre.call_deferred(n))
	modeles.item_collapsed.connect(func(i: TreeItem) -> void:
		if not _calme and cherche_modele.text == "":
			plis[i.get_tooltip_text(0)] = i.collapsed
			_images_modeles.call_deferred())
	modeles.item_activated.connect(func() -> void:
		var i := modeles.get_selected()
		if i and not i.get_metadata(0): i.collapsed = not i.collapsed)
	modeles.item_mouse_selected.connect(func(_p: Vector2, b: int) -> void:
		var n: Variant = modeles.get_selected().get_metadata(0) if modeles.get_selected() else null
		if b == MOUSE_BUTTON_RIGHT and n: _menu_modele(n))
	v.add_child(modeles)

	v = VBoxContainer.new()
	v.size_flags_vertical = SIZE_EXPAND_FILL
	s.add_child(v)
	_titre(v, "Pièces du modèle")
	parents = HFlowContainer.new()
	v.add_child(parents)
	arbre = Tree.new()
	arbre.hide_root = true
	arbre.scroll_horizontal_enabled = false
	arbre.select_mode = Tree.SELECT_MULTI
	arbre.custom_minimum_size.y = 120
	arbre.size_flags_vertical = SIZE_EXPAND_FILL
	arbre.multi_selected.connect(func(_i: TreeItem, _c: int, _s: bool) -> void:
		if not _calme: _choix_arbre.call_deferred())
	arbre.item_activated.connect(_remet)
	arbre.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventKey and e.pressed and e.keycode in [KEY_DELETE, KEY_BACKSPACE]:
			enleve()
			arbre.accept_event())
	v.add_child(arbre)
	return s


func _panneau_vue() -> Control:
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	var h := HBoxContainer.new()
	v.add_child(h)
	titre_modele = _titre(h, "")
	titre_modele.size_flags_horizontal = SIZE_EXPAND_FILL
	titre_modele.clip_text = true
	titre_modele.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	for i in 3:
		var t := Label.new()
		t.text = ["Couleur", "Liseré", "Finition"][i]
		h.add_child(t)
		var b := ColorPickerButton.new()
		b.custom_minimum_size = Vector2(40, 26)
		b.edit_alpha = false
		b.tooltip_text = ["Couleur du modèle", "Liseré du modèle", "Finition du modèle : l'or du niveau 5"][i]
		b.picker_created.connect(func() -> void: b.get_popup().about_to_popup.connect(_retient))
		b.color_changed.connect(func(c: Color) -> void: _peint(i, c))
		b.popup_closed.connect(_fin_couleur)
		h.add_child(b)
		peint.append(b)
	b_peint = _bouton(h, "Reprendre", func() -> void:
		_retient_etape()
		f.rec[nom].erase("peinture")
		_refait(), "Reprendre les couleurs du modèle commun")
	h = HBoxContainer.new()
	v.add_child(h)
	for q: Array in [["Libre", 0.7, 0.45, false], ["Face", 0.0, 0.0, true], ["Côté", PI / 2, 0.0, true], ["Dessus", 0.0, 1.55, true]]:
		_bouton(h, q[0], func() -> void: vue.regarde(q[1], q[2], q[3]), "Vue " + q[0].to_lower())
	_bouton(h, "Centrer", func() -> void: vue.cadre_tout(), "Tout le modèle à l'écran (F : seulement la pièce choisie)")
	_bouton(h, "Touches", _dialogue_touches, TOUCHES)
	c_tourelle = CheckBox.new()
	c_tourelle.text = "Voir la tourelle"
	c_tourelle.button_pressed = true
	c_tourelle.toggled.connect(func(_o: bool) -> void: _tourelle())
	h.add_child(c_tourelle)
	var centre := Control.new()
	centre.size_flags_vertical = SIZE_EXPAND_FILL
	centre.custom_minimum_size = Vector2(300, 250)
	centre.clip_contents = true
	v.add_child(centre)
	vue = Vue.new()
	vue.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	centre.add_child(vue)
	centre.add_child(vue.repere)
	centre.add_child(vue.bulle)
	vue.repere.text = AIDE
	vue.repere.add_theme_font_size_override("font_size", 12)
	vue.repere.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	vue.pose.connect(_pose)
	vue.choisie.connect(_choisie)
	vue.saisie.connect(_saisie)
	vue.lachee.connect(_lachee)
	vue.touche.connect(_touche)
	vue.fleche.connect(_tire)
	vue.survolee.connect(_survole)
	vue.menu.connect(_menu_piece)
	return v


func _panneau_briques() -> Control:
	var s := VSplitContainer.new()
	s.custom_minimum_size.x = 372                         # assez large pour ne pas bouger quand la fiche apparaît
	var v := VBoxContainer.new()
	v.size_flags_vertical = SIZE_EXPAND_FILL
	s.add_child(v)
	var h := HBoxContainer.new()
	v.add_child(h)
	_titre(h, "Briques").size_flags_horizontal = SIZE_EXPAND_FILL
	b_relie = _bouton(h, "Relier à MagicaVoxel", relie, "Montre le dossier des briques dans MagicaVoxel, à gauche dans Project > DryProtocol")
	_bouton(h, "Nouvelle…", _dialogue_brique.bind(false), "Une brique toute neuve, à dessiner dans MagicaVoxel")
	cherche = LineEdit.new()
	cherche.placeholder_text = "Chercher une brique"
	cherche.clear_button_enabled = true
	cherche.text_changed.connect(func(_t: String) -> void: _filtre())
	v.add_child(cherche)
	var deux := VSplitContainer.new()
	deux.size_flags_vertical = SIZE_EXPAND_FILL
	v.add_child(deux)
	dossiers = Tree.new()
	dossiers.scroll_horizontal_enabled = false
	dossiers.custom_minimum_size.y = 120
	dossiers.size_flags_vertical = SIZE_EXPAND_FILL
	dossiers.size_flags_stretch_ratio = 0.7
	dossiers.item_selected.connect(func() -> void:
		if not _calme:
			dossier = dossiers.get_selected().get_metadata(0)
			cherche.text = ""
			_filtre())
	deux.add_child(dossiers)
	biblio = ItemList.new()
	biblio.size_flags_vertical = SIZE_EXPAND_FILL
	biblio.custom_minimum_size.y = 130
	biblio.icon_mode = ItemList.ICON_MODE_TOP
	biblio.max_columns = 0
	biblio.fixed_column_width = 80
	biblio.fixed_icon_size = Vector2i(Vignettes.COTE, Vignettes.COTE)
	biblio.max_text_lines = 2
	biblio.same_column_width = true
	biblio.add_theme_font_size_override("font_size", 11)
	biblio.item_clicked.connect(func(i: int, _p: Vector2, b: int) -> void:
		var n: String = biblio.get_item_metadata(i)
		if b == MOUSE_BUTTON_LEFT: prend(n)
		elif b == MOUSE_BUTTON_RIGHT:
			_info(n)
			_menu_brique(n))
	deux.add_child(biblio)
	info_brique = Label.new()
	info_brique.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(info_brique)
	h = HBoxContainer.new()
	v.add_child(h)
	_bouton(h, "Modifier", func() -> void: _magica(_brique_visee()), "Ouvre la brique dans MagicaVoxel. Enregistre là-bas : tous les modèles qui s'en servent se mettent à jour ici.")
	_bouton(h, "Variante…", _dialogue_brique.bind(true), "Copie la brique sous un autre nom, pour la changer sans toucher aux autres modèles")
	b_utilisee = _bouton(h, "Utilisée par", func() -> void: _menu_utilisee(_brique_visee()), "Les modèles qui contiennent cette brique")
	_bouton(h, "Dossier", func() -> void: OS.shell_open(ProjectSettings.globalize_path(Fabrique.BRIQUES + dossier)), "Dépose ici n'importe quel .vox : il devient une brique")

	var bas := ScrollContainer.new()
	bas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bas.custom_minimum_size.y = 282
	s.add_child(bas)
	v = VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	bas.add_child(v)
	titre_piece = _titre(v, "Pièce choisie")
	titre_piece.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vide_fiche = Label.new()
	vide_fiche.text = "Clique une pièce sur le modèle pour la régler, ou une brique au-dessus pour l'ajouter."
	vide_fiche.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(vide_fiche)
	fiche = VBoxContainer.new()
	v.add_child(fiche)
	portee = OptionButton.new()
	portee.add_item("Changer partout")
	portee.add_item("Changer seulement ici")
	portee.tooltip_text = "Cette pièce vient d'un modèle commun : la changer partout, ou en faire une copie rien que pour ce modèle"
	fiche.add_child(portee)
	var g := GridContainer.new()
	g.columns = 4
	fiche.add_child(g)
	for i in 4:
		var t := Label.new()
		t.text = ["Côté", "Avant/arr.", "Hauteur", "Taille"][i]
		if i < 3:
			t.add_theme_color_override("font_color", Vue.Fleches.COULEURS[i])
		g.add_child(t)
	for k in 3:
		var b := SpinBox.new()
		b.min_value = 0 if k == 2 else -128
		b.max_value = 200 if k == 2 else 128
		b.size_flags_horizontal = SIZE_EXPAND_FILL
		b.value_changed.connect(func(x: float) -> void:
			if not _calme: bouge(k, int(x), true))
		g.add_child(b)
		cotes.append(b)
	c_taille = SpinBox.new()
	c_taille.min_value = 0.2
	c_taille.max_value = 5
	c_taille.step = 0.01
	c_taille.custom_arrow_step = 0.1
	c_taille.prefix = "×"
	c_taille.tooltip_text = "Agrandit ou rétrécit cette pièce, sans toucher à la brique"
	c_taille.value_changed.connect(func(x: float) -> void:
		if not _calme: agrandit(x))
	g.add_child(c_taille)
	h = HBoxContainer.new()
	fiche.add_child(h)
	_bouton(h, "Tourner", tourne.bind(2), "R : autour de la verticale")
	_bouton(h, "Basculer", tourne.bind(0), "T : vers l'avant")
	_bouton(h, "Coucher", tourne.bind(1), "Y : sur le côté")
	_bouton(h, "Retourner", retourne, "L'avant passe derrière")
	c_miroir = CheckBox.new()
	c_miroir.text = "Copier de l'autre côté (symétrie)"
	c_miroir.toggled.connect(func(_o: bool) -> void:
		if not _calme: miroir())
	fiche.add_child(c_miroir)
	couleurs = HFlowContainer.new()
	fiche.add_child(couleurs)
	h = HBoxContainer.new()
	fiche.add_child(h)
	_bouton(h, "Copier", double, "Ctrl+D : une deuxième pièce pareille")
	_bouton(h, "Enlever", enleve, "Suppr")
	_bouton(h, "Remplacer", remplace, "Met à sa place la brique choisie dans la liste")
	_bouton(h, "Au-dessus", au_dessus, "Passe devant les pièces qu'elle touche")
	return s


static func _titre(ou: Control, t: String) -> Label:
	var x := Label.new()
	x.text = t
	x.add_theme_font_size_override("font_size", 17)
	x.add_theme_color_override("font_color", Color("ffc46b"))
	ou.add_child(x)
	return x


func _bouton(ou: Control, texte: String, quoi: Callable, aide := "") -> Button:
	var b := Button.new()
	b.text = texte
	b.tooltip_text = aide
	b.pressed.connect(quoi)
	ou.add_child(b)
	return b


static func joli(n: String) -> String:
	return Arbo.joli(n)


func titre(n: String) -> String:
	return Arbo.titre(n, f.rec)


## Petit menu sous la souris : [[texte, action], ...], [] pour un trait.
func _menu(choses: Array) -> void:
	var m := PopupMenu.new()
	for i in choses.size():
		if choses[i].is_empty():
			m.add_separator()
			continue
		m.add_item(choses[i][0], i)
		m.set_item_disabled(m.item_count - 1, not (choses[i][1] as Callable).is_valid())
	m.id_pressed.connect(func(i: int) -> void: choses[i][1].call_deferred())
	m.popup_hide.connect(func() -> void: m.queue_free())
	add_child(m)
	m.position = Vector2i(get_screen_position() + get_local_mouse_position())
	m.reset_size()
	m.popup()


func dit(t: String) -> void:
	if message:
		message.text = t
		message.tooltip_text = t


# ---------------- arbre des modèles ----------------
func _remplit_modeles() -> void:
	_calme = true
	modeles.clear()
	i_modeles = {}
	var racine := modeles.create_item()
	var noeuds := {"": racine}
	var t := cherche_modele.text.to_lower()
	var tous := []
	for n: String in f.rec:
		var c := Arbo.chemin(n, f.rec)
		if t == "" or t in " ".join(c).to_lower() or t in n:
			tous.append([_cle(c, n), c, n])
	tous.sort_custom(func(a: Array, b: Array) -> bool: return a[0].naturalnocasecmp_to(b[0]) < 0)
	for x: Array in tous:
		var c: Array = x[1]
		var d := ""
		for i in c.size() - 1:
			var q := d.path_join(c[i])
			if not noeuds.has(q):
				var e := modeles.create_item(noeuds[d])
				e.set_text(0, c[i])
				e.set_tooltip_text(0, q)
				e.set_custom_color(0, Color("ffc46b") if d == "" else Color("e8dccb"))
				e.collapsed = t == "" and plis.get(q, not q in DEPLIES)
				noeuds[q] = e
			d = q
		var i := modeles.create_item(noeuds[d])
		i.set_metadata(0, x[2])
		i.set_icon_max_width(0, 30)
		i.custom_minimum_height = 32
		i.set_icon(0, images.get("m:" + x[2]))
		i_modeles[x[2]] = i
	_marque_modeles()
	if i_modeles.has(nom):
		i_modeles[nom].select(0)
	_calme = false
	_images_modeles()


## Pour ranger : l'ordre d'Arbo d'abord, le commun avant le reste, les niveaux dans l'ordre.
func _cle(c: Array, n: String) -> String:
	var r := "%02d" % (Arbo.ORDRE.find(c[0]) if c[0] in Arbo.ORDRE else 99)
	for i in range(1, c.size()):
		r += "/" + ("0" if c[i].begins_with("Commun") or c[i].begins_with("Base") or c[i] == "Camion" else ("1" if i < c.size() - 1 or c[i].begins_with("Wagon niveau") else "2")) + c[i]
	return r + n


func _marque_modeles() -> void:
	for n: String in i_modeles:
		var u := 0 if Arbo.chemin(n, f.rec).size() == 4 else f.dependants(n).size()
		i_modeles[n].set_text(0, Arbo.chemin(n, f.rec)[-1] + ("   (%d modèles)" % u if u > 1 else "") + ("   •" if modifie(n) else ""))
		i_modeles[n].set_tooltip_text(0, n)


func _montre_modele_ouvert() -> void:
	var i: TreeItem = i_modeles.get(nom)
	if i == null:
		return
	_calme = true
	var p := i.get_parent()
	while p and p != modeles.get_root():
		p.collapsed = false
		plis[p.get_tooltip_text(0)] = false
		p = p.get_parent()
	i.select(0)
	modeles.scroll_to_item(i)
	_calme = false
	_images_modeles()


## On ne dessine que les images des modèles qu'on voit.
func _images_modeles() -> void:
	var l2: Array = []
	for n: String in i_modeles:
		if images.has("m:" + n):
			continue
		var p: TreeItem = i_modeles[n].get_parent()
		while p and not p.collapsed:
			p = p.get_parent()
		if p == null:
			l2.append("m:" + n)
	vign.demande(l2, true)


func _menu_modele(n: String) -> void:
	var a_moi: bool = f.rec[n].get("libre", false)
	_menu([["Nouveau modèle à partir de celui-ci…", func() -> void:
			ouvre(n)
			_dialogue_nouveau()],
		["Montrer le fichier", func() -> void: OS.shell_show_in_file_manager(ProjectSettings.globalize_path(Fabrique.MODELES + n + ".vox"))],
		[],
		["Supprimer…" if a_moi else "Supprimer (seulement tes modèles)", _dialogue_supprime.bind(n) if a_moi else Callable()]])


func _dialogue_supprime(n: String) -> void:
	var suit := f.rec.keys().filter(func(m: String) -> bool: return m != n and f.descend(m, n))
	if suit.size():
		dit("Impossible : %s le suit" % titre(suit[0]))
		return
	var d := ConfirmationDialog.new()
	d.title = "Supprimer"
	d.dialog_text = "Mettre « %s » à la corbeille ?" % titre(n)
	d.ok_button_text = "Supprimer"
	d.cancel_button_text = "Annuler"
	d.confirmed.connect(supprime.bind(n))
	_montre_dialogue(d)


func supprime(n: String) -> void:
	if not f.rec.get(n, {}).get("libre", false):
		return
	for x: String in [Fabrique.RECETTES + n + ".json", Fabrique.MODELES + n + ".vox", Fabrique.MODELES + n + ".vox.import"]:
		if FileAccess.file_exists(x):
			OS.move_to_trash(ProjectSettings.globalize_path(x))
	f.rec.erase(n)
	f.journal.erase(n)
	f.ecrit_journal()
	enregistrees.erase(n)
	passe.clear()
	futur.clear()
	_note_dates()
	if nom == n:
		nom = ""
		ouvre("wagons/fla1" if f.rec.has("wagons/fla1") else f.rec.keys()[0])
	_remplit_modeles()
	dit("Supprimé (il est dans la corbeille)")


# ---------------- arbre des briques ----------------
func _remplit_biblio() -> void:
	_calme = true
	var plies := {}
	for q: TreeItem in _tous(dossiers.get_root()):
		plies[q.get_metadata(0)] = q.collapsed
	dossiers.clear()
	var noms := Fabrique.liste(Fabrique.BRIQUES, "vox")
	var combien := {}
	for n in noms:
		var d := n.get_base_dir()
		while d != "":
			combien[d] = combien.get(d, 0) + 1
			d = d.get_base_dir()
	var racine := dossiers.create_item()
	racine.set_text(0, "Toutes les briques   (%d)" % noms.size())
	racine.set_metadata(0, "")
	_dossier(racine, "", combien, plies)
	if dossiers.get_selected() == null:
		dossier = ""
		racine.select(0)
	_calme = false
	_filtre()
	vign.demande(Array(noms).filter(func(n: String) -> bool: return not images.has(n)))
	b_relie.visible = _trouve_magica() != "" and not est_relie()


func _dossier(ou: TreeItem, chemin: String, combien: Dictionary, plies: Dictionary) -> void:
	for d in DirAccess.get_directories_at(Fabrique.BRIQUES + chemin):
		var q := chemin + d
		var i := dossiers.create_item(ou)
		i.set_text(0, "%s   (%d)" % [joli(d), combien.get(q, 0)])
		i.set_tooltip_text(0, "Dans MagicaVoxel : DryProtocol/" + q)
		i.set_metadata(0, q)
		_dossier(i, q + "/", combien, plies)
		i.collapsed = plies.get(q, true)
		if q == dossier:
			i.select(0)


func _tous(i: TreeItem) -> Array:
	var r := []
	if i:
		r.append(i)
		for c in i.get_children():
			r.append_array(_tous(c))
	return r


func _filtre() -> void:
	var t := cherche.text.to_lower()
	biblio.clear()
	for n in Fabrique.liste(Fabrique.BRIQUES, "vox"):
		if (n.begins_with(dossier + "/") or dossier == "") if t == "" else (t in n.replace("_", " ") or t in joli(n).to_lower()):
			var i := biblio.add_item(joli(n), images.get(n))
			biblio.set_item_metadata(i, n)
			biblio.set_item_tooltip(i, n)
	vign.demande(range(biblio.item_count).map(func(i: int) -> String: return biblio.get_item_metadata(i)).filter(func(n: String) -> bool: return not images.has(n)), true)


func _vignette(n: String, i: Texture2D) -> void:
	images[n] = i
	if n.begins_with("m:"):
		if i_modeles.has(n.substr(2)):
			i_modeles[n.substr(2)].set_icon(0, i)
		return
	for k in biblio.item_count:
		if biblio.get_item_metadata(k) == n:
			biblio.set_item_icon(k, i)
	for q: TreeItem in _tous(arbre.get_root()):
		if q.get_tooltip_text(0) == n:
			q.set_icon(0, i)


## Ouvre le bon dossier et choisit cette brique dans la liste.
func montre_brique(n: String) -> void:
	cherche.text = ""
	for q: TreeItem in _tous(dossiers.get_root()):
		if q.get_metadata(0) == n.get_base_dir():
			var p := q.get_parent()
			while p:
				p.collapsed = false
				p = p.get_parent()
			q.select(0)
			dossiers.scroll_to_item(q)
	dossier = n.get_base_dir()
	_filtre()
	for i in biblio.item_count:
		if biblio.get_item_metadata(i) == n:
			biblio.select(i)
			biblio.ensure_current_is_visible()
	_info(n)


func _menu_brique(n: String) -> void:
	_menu([["Modifier dans MagicaVoxel", _magica.bind(n)], ["Variante…", _dialogue_brique.bind(true)], ["Utilisée par…", _menu_utilisee.bind(n)],
		["Montrer le fichier", func() -> void: OS.shell_show_in_file_manager(ProjectSettings.globalize_path(Fabrique.BRIQUES + n + ".vox"))]])


func _menu_utilisee(n: String) -> void:
	if n == "":
		dit("Choisis d'abord une brique")
		return
	var u := f.utilisateurs(n)
	if u.is_empty():
		dit("Aucun modèle ne s'en sert")
		return
	_menu(u.slice(0, 40).map(func(m: String) -> Array: return [titre(m), ouvre.bind(m)]) + ([["… et %d autres" % (u.size() - 40), Callable()]] if u.size() > 40 else []))


## Brique dont parlent les boutons de gauche : celle de la liste, sinon celle de la pièce choisie.
func _brique_visee() -> String:
	if biblio.is_anything_selected():
		return biblio.get_item_metadata(biblio.get_selected_items()[0])
	var e := _entree(sel)
	return "" if e.is_empty() else e.p.brique


func _info(n: String) -> void:
	b_utilisee.disabled = n == ""
	if n == "":
		info_brique.text = "Clique une brique, puis pose-la sur le modèle."
		return
	var u := f.utilisateurs(n).size()
	info_brique.text = "%s : %s" % [joli(n), "pas encore utilisée" if u == 0 else "dans %d modèle%s. La modifier les change tous." % [u, "s" if u > 1 else ""]]


# ---------------- modèle ouvert ----------------
func ouvre(n: String) -> void:
	if not f.rec.has(n):
		return
	lache()
	nom = n
	sel = -1
	titre_modele.text = titre(n)
	_info("")
	_refait()
	_montre_modele_ouvert()
	vue.cadre_tout()


func _liste() -> Array:
	var r: Array = []
	var s: String = f.rec[nom].get("sur", "")
	for e: Dictionary in f.pieces(s):
		r.append({"p": e.p, "origine": ""})                # décor : montré, jamais choisi
	r.append_array(f.pieces(nom))
	return r


## Remontre le modèle ; la pièce qu'on déplace est montrée à part.
func _refait(seulement_vue := false) -> void:
	if not pret or nom == "":
		return
	l = _liste()
	if main_.get("id", -1) >= 0:
		l = l.filter(func(e: Dictionary) -> bool: return e.p.id != main_.id)
	if tirees.size():
		l = l.filter(func(e: Dictionary) -> bool: return e.origine == "" or not tirees.has(e.p.id))
	vue.montre(f.assemble(l, f.peinture(nom)))
	_tourelle()
	_encadre()
	if not seulement_vue:
		_remplit_droite()
		_marque_modeles()


func _tourelle() -> void:
	var t := {"camion/cab": ["camion/tgun", Vector3(0, 34, 9)], "boss/bosswg": ["boss/tboss", Vector3(0, 34, 0)], "boss/bosswf": ["boss/tboss", Vector3(0, 40, 0)]}
	var q: Array = t.get(nom, ["tourelles/t" + nom.get_file(), Vector3(0, 17, -4)] if nom.begins_with("wagons/") else ["", Vector3.ZERO])
	c_tourelle.visible = f.rec.has(q[0])
	vue.ajout.mesh = Vue.Maillage.maille(f.modele(q[0]), 1.0) if f.rec.has(q[0]) and c_tourelle.button_pressed else null
	vue.ajout.position = q[1]


func _entree(id: int) -> Dictionary:
	for e: Dictionary in _liste() if nom != "" else []:
		if e.p.id == id and e.origine != "":
			return e
	return {}


func _boites(p: Dictionary) -> Array:
	var b := f.forme(p)
	if b.vox.is_empty():
		return []
	var o := Fabrique.origine(p, b.taille)
	var r := [[o + b.bas, o + b.haut]]
	if p.get("miroir", true) and o.x + b.bas.x != 1 - (o.x + b.haut.x):    # la case 0 est au milieu : son reflet est elle-même
		r.append([Vector3i(1 - (o.x + b.haut.x), o.y + b.bas.y, o.z + b.bas.z), Vector3i(1 - (o.x + b.bas.x), o.y + b.haut.y, o.z + b.haut.z)])
	return r


func _choisies() -> Array:
	return choix.map(_entree).filter(func(e: Dictionary) -> bool: return not e.is_empty())


func _encadre(d := Vector3i.ZERO) -> void:
	var b := []
	var tout := []                                         # autour des pièces, sans leur reflet : les flèches vont au milieu
	for e: Dictionary in _choisies() if main_.is_empty() else []:
		var q: Dictionary = e.p
		if d != Vector3i.ZERO:
			q = q.duplicate()
			q.pos = [q.pos[0] + d.x, q.pos[1] + d.y, q.pos[2] + d.z]
		var c := _boites(q)
		b.append_array(c)
		if c.size():
			tout = c[0].duplicate() if tout.is_empty() else [_moins(tout[0], c[0][0]), -_moins(-tout[1], -c[0][1])]
	vue.encadre(b)
	vue.poignees(tout)


static func _moins(a: Vector3i, b: Vector3i) -> Vector3i:
	return Vector3i(mini(a.x, b.x), mini(a.y, b.y), mini(a.z, b.z))


func _survole(rang: int) -> void:
	if rang < 0 or rang >= l.size() or l[rang].origine == "":
		vue.montre_survol([])
		vue.dit("")
		return
	var p: Dictionary = l[rang].p
	vue.montre_survol([] if choix.has(p.id) else _boites(p))
	vue.dit(joli(p.brique), vue.get_local_mouse_position())


func _remplit_droite() -> void:
	_calme = true
	_vide(parents)
	var t := Label.new()
	var r: Dictionary = f.rec[nom]
	var nb := f.dependants(nom).size()
	t.text = "Suit :" if r.get("parents", []).size() else ("Commun à %d modèles" % nb if nb > 1 or not Fabrique.est_modele(nom) else "Modèle à part")
	parents.add_child(t)
	for q: String in r.get("parents", []):
		_bouton(parents, titre(q), ouvre.bind(q), "Ouvrir ce modèle : ce qu'on y change change aussi ici")
	var c := f.peinture(nom)
	for i in 3:
		peint[i].color = Color((c[i] if c[i] else Fabrique.PEINTURE[i]).get_slice("+", 0))
	b_peint.visible = r.has("peinture") and r.get("parents", []).size() > 0
	arbre.clear()
	var racine := arbre.create_item()
	var groupes := {nom: {}}                               # d'où vient la pièce -> brique -> numéros
	for e: Dictionary in f.pieces(nom):
		if not groupes.has(e.origine):
			groupes[e.origine] = {}
		if not groupes[e.origine].has(e.p.brique):
			groupes[e.origine][e.p.brique] = []
		groupes[e.origine][e.p.brique].append(e.p.id)
	for o: String in groupes:
		var g := arbre.create_item(racine)
		g.set_text(0, ("Dans ce modèle" if groupes[o].size() else "Rien en plus dans ce modèle") if o == nom else "Vient de : " + titre(o))
		g.set_custom_color(0, Color("ffc46b"))
		g.set_selectable(0, false)
		for b: String in groupes[o]:
			var ids: Array = groupes[o][b]
			var i := _ligne_piece(g, joli(b) + ("   × %d" % ids.size() if ids.size() > 1 else ""), b, ids)
			if ids.size() == 1:
				continue
			for k in ids.size():
				_ligne_piece(i, "%s %d" % [joli(b), k + 1], b, [ids[k]])
			i.collapsed = choix.size() != 1 or not ids.has(sel)
	var sans: Array = r.get("sans", [])
	if not sans.is_empty():
		var g := arbre.create_item(racine)
		g.set_text(0, "Enlevé ici (double clic : remettre)")
		g.set_selectable(0, false)
		for q: String in r.get("parents", []):
			for e: Dictionary in f.pieces(q):
				if sans.has(e.p.id):
					arbre.create_item(g).set_text(0, joli(e.p.brique))
					g.get_child(-1).set_metadata(0, -e.p.id - 2)
	_montre_choix()
	_remplit_fiche()
	b_defaire.disabled = passe.is_empty()
	b_refaire.disabled = futur.is_empty()
	var m := f.rec.keys().filter(modifie)
	b_enreg.disabled = m.is_empty()
	b_enreg.text = "Enregistrer" + (" •" if m.size() else "")
	if m.size():
		var touches := {}
		for n: String in m:
			for d: String in f.dependants(n):
				touches[d] = true
		dit("Enregistrer mettra à jour %d modèle%s" % [touches.size(), "s" if touches.size() > 1 else ""])
	_calme = false


static func _vide(ou: Control) -> void:
	for c in ou.get_children():
		ou.remove_child(c)
		c.queue_free()


func _ligne_piece(ou: TreeItem, t: String, b: String, ids: Array) -> TreeItem:
	var i := arbre.create_item(ou)
	i.set_text(0, t)
	i.set_tooltip_text(0, b)
	i.set_metadata(0, ids)
	i.set_icon_max_width(0, 24)
	i.custom_minimum_height = 26
	i.set_icon(0, images.get(b))
	return i


## Dans la liste des pièces, surligne celles qui sont choisies.
func _montre_choix() -> void:
	var garde := _calme
	_calme = true
	arbre.deselect_all()
	for i: TreeItem in _tous(arbre.get_root()):
		var m: Variant = i.get_metadata(0)
		if m is Array and m.all(func(x: int) -> bool: return choix.has(x)) and not (i.get_parent().is_selected(0)):
			i.select(0)
			if m.has(sel) and not (m.size() > 1 and i.collapsed and choix.size() == 1):
				arbre.scroll_to_item(i)
	_calme = garde


func _remplit_fiche() -> void:
	var e := _entree(sel)
	fiche.visible = not e.is_empty()
	vide_fiche.visible = e.is_empty()
	titre_piece.text = "Pièce choisie"
	if e.is_empty():
		return
	var p: Dictionary = e.p
	var hors := _choisies().filter(func(x: Dictionary) -> bool: return x.origine != nom)
	titre_piece.text = ("%d pièces" % choix.size() if choix.size() > 1 else joli(p.brique)) + ("" if hors.is_empty() else "   (vient de : %s)" % titre(hors[-1].origine))
	portee.visible = hors.size() > 0
	if hors.size():
		portee.set_item_text(0, "Changer partout (%d modèles)" % f.dependants(hors[-1].origine).size())
	for k in 3:
		cotes[k].set_value_no_signal(p.pos[k])
	c_taille.set_value_no_signal(p.get("taille", 1.0))
	c_miroir.set_pressed_no_signal(p.get("miroir", true))
	_vide(couleurs)
	var vues := {}
	var b := f.brique(p.brique)
	var pc := f.peinture(nom)
	for c: String in b.noms.values():
		var cle := f.cle(c)
		if vues.has(cle):
			continue
		vues[cle] = true
		var q := ColorPickerButton.new()
		q.custom_minimum_size = Vector2(30, 26)
		q.edit_alpha = false
		q.color = Color(f.couleur(c, p, pc).get_slice("+", 0))
		q.tooltip_text = "Changer cette couleur, sur cette pièce seulement" + (" (suit la couleur du modèle)" if cle in Fabrique.PEINTURES else "")
		q.picker_created.connect(func() -> void: q.get_popup().about_to_popup.connect(_retient))
		q.color_changed.connect(func(x: Color) -> void: _recolore(cle, x))
		q.popup_closed.connect(_fin_couleur)
		couleurs.add_child(q)
	if p.has("couleurs"):
		_bouton(couleurs, "Couleurs d'origine", func() -> void:
			for n: Dictionary in _a_changer_tous():
				n.erase("couleurs")
			_refait())


func _choix_arbre() -> void:
	var ids: Array[int] = []
	var i := arbre.get_next_selected(null)
	while i:
		var m: Variant = i.get_metadata(0)
		for x: int in m if m is Array else []:
			if not ids.has(x):
				ids.append(x)
		i = arbre.get_next_selected(i)
	if ids == choix:
		return
	lache()
	choix = ids
	_apres_choix()


func _apres_choix() -> void:
	biblio.deselect_all()
	_info(_brique_visee())
	_encadre()
	_calme = true
	_remplit_fiche()
	_calme = false


func _remet() -> void:
	var i := arbre.get_selected()
	var m: Variant = i.get_metadata(0) if i else null
	if m is int and m <= -2:
		_retient_etape()
		f.rec[nom].sans.erase(-m - 2)
		sel = -m - 2
		_refait()


# ---------------- changer les pièces ----------------
func modifie(n: String) -> bool:
	return f.rec.has(n) and Fabrique.texte(f.rec[n]) != enregistrees.get(n, "")


func _memorise() -> void:
	enregistrees = {}
	for n: String in f.rec:
		enregistrees[n] = Fabrique.texte(f.rec[n])


func _retient_etape() -> void:
	passe.append({"rec": f.rec.duplicate(true), "sel": sel, "nom": nom})
	if passe.size() > 100:
		passe.pop_front()
	futur.clear()


func defait() -> void: _voyage(passe, futur)
func refait() -> void: _voyage(futur, passe)


func _voyage(de: Array, vers: Array) -> void:
	lache()
	if de.is_empty():
		return
	vers.append({"rec": f.rec.duplicate(true), "sel": sel, "nom": nom})
	var e: Dictionary = de.pop_back()
	f.rec = e.rec
	sel = e.sel
	var autre: bool = e.nom != nom or not f.rec.has(nom)
	if autre:
		var s := sel
		ouvre(e.nom)
		sel = s
	_refait()


## Les pièces choisies, prêtes à être changées : les originales (partout), ou des copies rien que pour ce modèle.
func _a_changer_tous(retient := true) -> Array:
	if _choisies().is_empty():
		return []
	if retient:
		_retient_etape()
	var r := []
	var neufs: Array[int] = []
	for e: Dictionary in _choisies():
		var p: Dictionary = e.p
		if e.origine != nom and portee.selected != 0:
			p = p.duplicate(true)
			_cache_ici(p.id)
			p.id = f.numero_libre()
			f.rec[nom].pieces.append(p)
		r.append(p)
		neufs.append(p.id)
	choix = neufs
	return r


func _cache_ici(id: int) -> void:
	var r: Dictionary = f.rec[nom]
	if not r.has("sans"):
		r.sans = []
	r.sans.append(id)


func bouge(axe: int, v: int, absolu := false) -> void:
	var e := _entree(sel)
	if not main_.is_empty() or e.is_empty():
		return
	var d := Vector3i.ZERO
	d[axe] = v - e.p.pos[axe] if absolu else v
	_decale(d)


## Déplace les pièces choisies, sans passer sous le sol.
func _decale(d: Vector3i) -> void:
	d.z = maxi(d.z, _sol())
	if d == Vector3i.ZERO:
		_refait()
		return
	for p: Dictionary in _a_changer_tous():
		p.pos = [p.pos[0] + d.x, p.pos[1] + d.y, p.pos[2] + d.z]
	_refait()


## De combien on peut encore descendre.
func _sol() -> int:
	return -_choisies().map(func(e: Dictionary) -> int: return e.p.pos[2]).min() if choix.size() else 0


## Une flèche de la vue : etat 0 on la prend, 1 on tire, 2 on lâche.
func _tire(k: int, pas: int, etat: int) -> void:
	if k >= 3:
		tourne(k - 3)
		return
	var d := Vector3i.ZERO
	d[k] = pas
	d.z = maxi(d.z, _sol())
	match etat:
		0:
			var a := []
			for e: Dictionary in _choisies():
				var p: Dictionary = e.p.duplicate(true)
				p.miroir = false
				a.append([p, e.p.get("miroir", true)])
			var maille := func(q: Array) -> Mesh:
				return Vue.Maillage.maille(f.assemble(q.map(func(x: Array) -> Dictionary: return {"p": x[0], "origine": ""}), f.peinture(nom)), 1.0)
			tirees = choix.duplicate()
			_refait(true)
			vue.tire(maille.call(a), maille.call(a.filter(func(x: Array) -> bool: return x[1])))
		1:
			vue.decale(d)
			_encadre(d)
		2:
			_fin_tire()
			_decale(d)


func _fin_tire() -> void:
	tirees = []
	vue.abandonne()
	vue.dit("")
	vue.prend(null, {})


## La taille de chaque pièce choisie.
func agrandit(k: float) -> void:
	for p: Dictionary in _a_changer_tous():
		p.taille = snappedf(k, 0.001)
		if absf(k - 1) < 0.001:
			p.erase("taille")
	_refait()


## Un quart de tour autour d'un axe (2 = vertical), en gardant le milieu de la pièce au même endroit.
func tourne(axe: int) -> void:
	_oriente(func(a: Array) -> Array:
		var r := a.duplicate()
		var u := (axe + 1) % 3
		var v := (axe + 2) % 3
		r[u] = -a[v]
		r[v] = a[u]
		return r)


func retourne() -> void:
	_oriente(func(a: Array) -> Array: return [a[0], -a[1], a[2]])


func _oriente(comment: Callable) -> void:
	for p: Dictionary in [main_] if not main_.is_empty() else _a_changer_tous():
		p.axes = comment.call(p.get("axes", Fabrique.DROIT))
		if p.axes == Fabrique.DROIT:
			p.erase("axes")
	_remontre()


func miroir() -> void:
	var oui: bool = not (main_ if not main_.is_empty() else _entree(sel).get("p", {})).get("miroir", true)
	for p: Dictionary in [main_] if not main_.is_empty() else _a_changer_tous():
		p.erase("miroir")
		if not oui:
			p.miroir = false
	_remontre()


func _remontre() -> void:
	if main_.is_empty():
		_refait()
	else:
		_montre_main()


func enleve() -> void:
	if not main_.is_empty():
		lache()
		return
	var l2 := _choisies()
	if l2.is_empty():
		return
	_retient_etape()
	for e: Dictionary in l2:
		if e.origine == nom or portee.selected == 0:
			f.rec[e.origine].pieces = f.rec[e.origine].pieces.filter(func(p: Dictionary) -> bool: return p.id != e.p.id)
		else:
			_cache_ici(e.p.id)
	sel = -1
	_refait()


func double() -> void:
	var l2 := _choisies()
	if l2.size() == 1:
		var p: Dictionary = l2[0].p.duplicate(true)
		p.id = -1
		_en_main(p)
	elif l2.size():
		_ajoute(l2.map(func(e: Dictionary) -> Dictionary: return e.p))
		dit("Copiées au même endroit : tire une flèche pour les écarter")


func copie() -> void:
	presse = _choisies().map(func(e: Dictionary) -> Dictionary: return e.p.duplicate(true))
	if presse.size():
		dit("%d pièce%s copiée%s : Ctrl+V dans n'importe quel modèle" % [presse.size(), "s" if presse.size() > 1 else "", "s" if presse.size() > 1 else ""])


func colle() -> void:
	if presse.size():
		_ajoute(presse)


## Ajoute des copies de ces pièces au modèle ouvert, et les choisit.
func _ajoute(ps: Array) -> void:
	lache()
	_retient_etape()
	var neufs: Array[int] = []
	for q: Dictionary in ps:
		var p: Dictionary = q.duplicate(true)
		p.id = f.numero_libre()
		f.rec[nom].pieces.append(p)
		neufs.append(p.id)
	choix = neufs
	_refait()


func remplace() -> void:
	if not biblio.is_anything_selected() or _entree(sel).is_empty():
		dit("Choisis la pièce sur le modèle, puis la brique dans la liste, puis Remplacer")
		return
	var n: String = biblio.get_item_metadata(biblio.get_selected_items()[0])
	lache()
	for p: Dictionary in _a_changer_tous():
		p.brique = n
		p.erase("couleurs")
	_refait()


## La dernière pièce de la liste passe devant les autres : on y met celles-ci.
func au_dessus() -> void:
	var ps := _a_changer_tous()
	for e: Dictionary in _choisies():
		f.rec[e.origine].pieces.erase(e.p)
		f.rec[e.origine].pieces.append(e.p)
	if ps.size():
		_refait()


func _menu_piece(rang: int) -> void:
	if not main_.is_empty() or rang < 0 or rang >= l.size() or l[rang].origine == "":
		_choisie(-1)
		return
	if not choix.has(l[rang].p.id):
		_choisie(rang)
	var b: String = l[rang].p.brique
	_menu([["Modifier « %s » dans MagicaVoxel" % joli(b), _magica.bind(b)], ["Montrer dans les briques", montre_brique.bind(b)], ["Utilisée par…", _menu_utilisee.bind(b)], [],
		["Copier (Ctrl+D)", double], ["Passer au-dessus", au_dessus], ["Miroir (M)", miroir], ["Enlever (Suppr)", enleve]])


func _retient() -> void:
	_avant_couleur = {"rec": f.rec.duplicate(true), "sel": sel, "nom": nom}


## Pendant qu'on choisit une couleur, une seule étape d'annulation pour tout le choix.
func _etape_couleur() -> bool:
	if _avant_couleur.is_empty():
		return false
	passe.append(_avant_couleur)
	futur.clear()
	_avant_couleur = {}
	return true


func _peint(i: int, c: Color) -> void:
	if not _etape_couleur() and passe.is_empty():
		_retient_etape()
	var q: Array = f.rec[nom].get("peinture", [null, null, null]).duplicate()
	var avant: String = f.peinture(nom)[i] if f.peinture(nom)[i] else Fabrique.PEINTURE[i]
	q[i] = "#" + c.to_html(false) + avant.substr(avant.get_slice("+", 0).length())
	f.rec[nom].peinture = q
	_refait(true)


func _recolore(cle: String, c: Color) -> void:
	if not _etape_couleur() and passe.is_empty():
		_retient_etape()
	for p: Dictionary in _a_changer_tous(false):
		if not p.has("couleurs"):
			p.couleurs = {}
		var avant := f.couleur(cle, p, f.peinture(nom))
		p.couleurs[cle] = "#" + c.to_html(false) + avant.substr(avant.get_slice("+", 0).length())
	_refait(true)


func _fin_couleur() -> void:
	_avant_couleur = {}
	_refait.call_deferred()


# ---------------- pièce en main ----------------
func prend(n: String) -> void:
	_info(n)
	_en_main({"id": -1, "brique": n, "pos": [0, 0, 0]})


func _en_main(p: Dictionary) -> void:
	lache()
	main_ = p
	_montre_main()
	vue.encadre([])
	vue.poignees([])
	vue.grab_focus()


func _montre_main() -> void:
	var q := main_.duplicate(true)
	q.pos = [0, 0, 0]
	q.miroir = false
	var b := f.forme(main_)
	if b.vox.is_empty():
		main_ = {}
		vue.prend(null, {})
		dit("Cette brique est vide ou illisible")
		return
	vue.prend(Vue.Maillage.maille(f.assemble([{"p": q, "origine": ""}], f.peinture(nom)), 1.0),
		{"taille": b.taille, "bas": b.bas, "haut": b.haut, "miroir": main_.get("miroir", true), "tiree": main_.id >= 0})


func lache() -> void:
	if tirees.size():
		_fin_tire()
		_refait()
	if main_.is_empty():
		return
	var tiree: bool = main_.id >= 0
	main_ = {}
	vue.prend(null, {})
	if tiree:
		_refait()
	else:
		_encadre()


func _pose(pos: Array) -> void:
	if main_.is_empty():
		return
	_retient_etape()
	var p := main_.duplicate(true)
	p.pos = pos.duplicate()
	p.id = f.numero_libre()
	f.rec[nom].pieces.append(p)
	sel = p.id
	if Input.is_key_pressed(KEY_SHIFT):                    # Maj : on garde la brique en main pour en poser d'autres
		_refait()
		vue.encadre([])
		vue.poignees([])
		return
	main_ = {}
	vue.prend(null, {})
	biblio.deselect_all()
	_refait()


func _choisie(rang: int, ajoute := false) -> void:
	if tirees.size():
		lache()
		return
	if not main_.is_empty():
		lache()
		biblio.deselect_all()
		return
	var id: int = l[rang].p.id if rang >= 0 and rang < l.size() and l[rang].origine != "" else -1
	if not ajoute:
		sel = id
	elif id in choix:
		choix.erase(id)
	elif id >= 0:
		choix.append(id)
	biblio.deselect_all()
	_info(_brique_visee())
	_encadre()
	_remplit_droite()


func _saisie(rang: int) -> void:
	if rang < 0 or rang >= l.size() or l[rang].origine == "":
		return
	sel = l[rang].p.id
	main_ = l[rang].p.duplicate(true)
	_refait(true)
	_montre_main()


func _lachee() -> void:
	if main_.is_empty():
		return
	var pos := vue.main_pos.duplicate()
	main_ = {}
	vue.prend(null, {})
	for p: Dictionary in _a_changer_tous():
		p.pos = pos
	_refait()


# ---------------- clavier ----------------
func _touche(e: InputEventKey) -> void:
	var k := 5 if e.shift_pressed else 1
	match e.keycode:
		KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN:
			_fleche(e.keycode, k)
		KEY_PAGEUP: bouge(2, k)
		KEY_PAGEDOWN: bouge(2, -k)
		KEY_R: tourne(2)
		KEY_T: tourne(0)
		KEY_Y:
			if e.is_command_or_control_pressed(): return
			tourne(1)
		KEY_M: miroir()
		KEY_DELETE, KEY_BACKSPACE: enleve()
		KEY_ESCAPE: _choisie(-1)
		KEY_F:
			var b := _boites(_entree(sel).p) if sel >= 0 else []
			if b.size(): vue.approche(b[0])
			else: vue.cadre_tout()
		KEY_D:
			if not e.is_command_or_control_pressed(): return
			double()
		_: return
	vue.accept_event()


## Les flèches suivent ce qu'on voit à l'écran, quel que soit l'angle de la vue.
func _fleche(t: int, k: int) -> void:
	var d := vue.cam.global_transform.basis.x if t in [KEY_LEFT, KEY_RIGHT] else -vue.cam.global_transform.basis.z
	if t in [KEY_UP, KEY_DOWN] and vue.tangage > 1.4:
		d = vue.cam.global_transform.basis.y
	if t in [KEY_LEFT, KEY_DOWN]:
		d = -d
	if absf(d.x) > absf(d.z):
		bouge(0, -k if d.x > 0 else k)
	else:
		bouge(1, k if d.z > 0 else -k)


func _input(e: InputEvent) -> void:
	if not pret or not is_visible_in_tree() or not (e is InputEventKey and e.pressed and e.is_command_or_control_pressed()):
		return
	if get_viewport().gui_get_focus_owner() is LineEdit and e.keycode != KEY_S:
		return
	match e.keycode:
		KEY_S: enregistre()
		KEY_Z:
			if e.shift_pressed: refait()
			else: defait()
		KEY_Y: refait()
		KEY_C, KEY_V:
			var qui := get_viewport().gui_get_focus_owner()
			if qui == null or not is_ancestor_of(qui): return
			if e.keycode == KEY_C: copie()
			else: colle()
		_: return
	get_viewport().set_input_as_handled()


# ---------------- enregistrer et mettre à jour ----------------
func enregistre() -> void:
	lache()
	for n: String in f.rec:
		if modifie(n) and f.enregistre(n):
			enregistrees[n] = Fabrique.texte(f.rec[n])
	_note_dates()
	_refait()
	await _maj(true)


func non_enregistre() -> bool:
	return f != null and f.rec.keys().any(modifie)


## Refait les modèles du jeu qui en ont besoin, à partir de ce qui est sur le disque.
func _maj(parle := false) -> void:
	if occupe:
		encore = true
		return
	occupe = true
	signe_de_vie = Time.get_ticks_msec()
	var d := Fabrique.new()
	var t := Time.get_ticks_msec()
	var ecrits := PackedStringArray()
	var gardes: Array = []
	var rates: Array = []
	var perdues: Array = []
	for n: String in d.rec:
		var r := d.fabrique(n, forces.has(n))
		match r:
			"ok":
				ecrits.append(Fabrique.MODELES + n + ".vox")
				if Time.get_ticks_msec() - t > 300:              # on laisse l'écran respirer de temps en temps
					dit("Mise à jour des modèles : %d" % ecrits.size())
					await get_tree().process_frame
					t = Time.get_ticks_msec()
					signe_de_vie = t
			"retouche": gardes.append(n)
			"erreur": rates.append(n)
			"manque": perdues.append_array(d.manquantes(n))
	forces = []
	d.ecrit_journal()
	f.journal = d.journal
	occupe = false
	if ecrits.size():
		fichiers_ecrits.emit(ecrits)
		for c in ecrits:
			images.erase("m:" + c.trim_prefix(Fabrique.MODELES).get_basename())
		if pret:
			_images_modeles()
	if rates.size():
		dit("Impossible d'écrire : " + ", ".join(rates))
	elif perdues.size():
		dit("Le fichier de la brique « %s » a disparu : les modèles qui s'en servent gardent leur ancienne forme" % perdues[0])
	elif ecrits.size() or parle:
		dit("Enregistré. %d modèle%s mis à jour" % [ecrits.size(), "s" if ecrits.size() > 1 else ""] + (", %d gardé(s) car retouché(s) à la main" % gardes.size() if gardes.size() else ""))
	if parle and gardes.size() and pret:
		_dialogue_gardes(gardes)
	if encore:
		encore = false
		_maj()


func _dialogue_gardes(g: Array) -> void:
	var d := ConfirmationDialog.new()
	d.title = "Modèles retouchés à la main"
	d.dialog_text = "Ces modèles ont été modifiés directement dans MagicaVoxel, je ne les ai pas touchés :\n%s\n\nLes remplacer par la version de l'atelier ? Tes retouches sur ces modèles seront perdues." % "\n".join(g)
	d.ok_button_text = "Remplacer"
	d.cancel_button_text = "Garder mes retouches"
	d.confirmed.connect(func() -> void:
		forces = g
		_maj(true))
	_montre_dialogue(d)


func _note_dates() -> Dictionary:
	var r := {}
	for n in Fabrique.liste(Fabrique.BRIQUES, "vox"):
		r["b" + n] = FileAccess.get_modified_time(Fabrique.BRIQUES + n + ".vox")
	for n in Fabrique.liste(Fabrique.RECETTES, "json"):
		r["r" + n] = FileAccess.get_modified_time(Fabrique.RECETTES + n + ".json")
	var avant := dates
	dates = r
	return avant


func _process(dt: float) -> void:
	horloge += dt
	if occupe and Time.get_ticks_msec() - signe_de_vie > 20000:  # l'éditeur a rechargé ce script au milieu d'une mise à jour
		occupe = false
	if horloge > 1.5 and not occupe:
		horloge = 0
		surveille()


## Une brique enregistrée dans MagicaVoxel (ou un fichier reçu par git) : tout ce qui s'en sert est refait.
func surveille() -> void:
	var avant := _note_dates()
	var b: Array = []
	var r := false
	for k: String in dates:
		if avant.get(k, 0) != dates[k]:
			if k[0] == "b": b.append(k.substr(1))
			else: r = true
	var nb := avant.size() != dates.size()
	if b.is_empty() and not r and not nb:
		return
	for n: String in b:
		f.oublie(n)
		if f.brique(n).vox.is_empty():                     # MagicaVoxel est en train d'écrire : on repassera
			f.oublie(n)
			dates["b" + n] = 0
			return
	_suit_deplacees(b, avant)
	if r and not non_enregistre():
		f.charge()
		_memorise()
		passe.clear()
		futur.clear()
	if pret:
		for n: String in b:
			images.erase(n)
		_remplit_biblio()
		if not f.rec.has(nom):
			ouvre(f.rec.keys()[0])
		_remplit_modeles()
		_refait()
		_info(_brique_visee())
		if b.size() == 1:
			dit("%s a changé" % joli(b[0]))
	await _maj()


## Un .vox renommé ou changé de dossier : le même contenu réapparaît ailleurs, les modèles suivent.
func _suit_deplacees(neuves: Array, avant: Dictionary) -> void:
	for k: String in avant:
		if k[0] != "b" or dates.has(k):
			continue
		var vieux := k.substr(1)
		f.oublie(vieux)
		for n: String in neuves:
			if avant.has("b" + n) or f.brique(n).md5 != empreintes.get(vieux, "?"):
				continue
			for m: String in f.rec:
				var propre := not modifie(m)
				var touche := false
				for p: Dictionary in f.rec[m].pieces:
					if p.brique == vieux:
						p.brique = n
						touche = true
				if touche and propre and f.enregistre(m):
					enregistrees[m] = Fabrique.texte(f.rec[m])
			passe.clear()
			futur.clear()
			dit("%s : déplacée, les modèles suivent" % joli(n))
			break
		empreintes.erase(vieux)
	for n: String in neuves:
		empreintes[n] = f.brique(n).md5
	_note_dates()


# ---------------- MagicaVoxel ----------------
## Le dossier « DryProtocol » de MagicaVoxel est un raccourci vers les briques du projet : mêmes fichiers, mêmes dossiers.
static func dossier_magica() -> String:
	var exe := _trouve_magica()
	return "" if exe == "" else exe.get_base_dir().path_join("vox/DryProtocol")


static func est_relie() -> bool:
	return FileAccess.file_exists(dossier_magica().path_join("palette.json"))


func relie() -> void:
	var d := dossier_magica()
	if d == "":
		dit("MagicaVoxel introuvable")
	elif est_relie():
		dit("C'est déjà fait")
	elif DirAccess.dir_exists_absolute(d):
		dit("Il y a déjà un dossier DryProtocol dans MagicaVoxel : renomme-le, puis recommence")
	else:
		var ici := ProjectSettings.globalize_path(Fabrique.BRIQUES).trim_suffix("/")
		if OS.get_name() == "Windows":
			OS.execute("cmd.exe", ["/c", "mklink", "/J", d.replace("/", "\\"), ici.replace("/", "\\")])
		else:
			OS.execute("ln", ["-s", ici, d])
		dit("Relié : relance MagicaVoxel, les briques sont dans Project > DryProtocol" if est_relie() else "Le raccourci n'a pas pu être créé")
	b_relie.visible = not est_relie()


func _magica(n: String) -> void:
	if n == "":
		dit("Choisis d'abord une brique")
		return
	var chemin := ProjectSettings.globalize_path(Fabrique.BRIQUES + n + ".vox")
	var exe := _trouve_magica()
	if exe != "":
		OS.create_process(exe, [chemin.replace("/", "\\") if OS.get_name() == "Windows" else chemin])
		dit("%s : enregistre dans MagicaVoxel, tout se mettra à jour ici" % joli(n))
	elif OS.shell_open(chemin) != OK:
		dit("MagicaVoxel introuvable : ouvre toi-même " + chemin)


static func _trouve_magica() -> String:
	var d := OS.get_system_dir(OS.SYSTEM_DIR_DOWNLOADS)
	var bases := [d, OS.get_system_dir(OS.SYSTEM_DIR_DESKTOP), OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS), "C:/Program Files", "C:/"]
	for b: String in bases:
		var l1 := Array(DirAccess.get_directories_at(b)).filter(func(x: String) -> bool: return "magicavoxel" in x.to_lower())
		l1.sort()
		l1.reverse()                                       # la version la plus récente d'abord
		for x: String in l1:
			var p := b.path_join(x)
			for q: String in [p] + Array(DirAccess.get_directories_at(p)).map(func(y: String) -> String: return p.path_join(y)):
				if FileAccess.file_exists(q.path_join("MagicaVoxel.exe")):
					return q.path_join("MagicaVoxel.exe")
	return ""


# ---------------- petites fenêtres ----------------
func _montre_dialogue(d: AcceptDialog) -> void:
	add_child(d)
	d.visibility_changed.connect(func() -> void:
		if not d.visible: d.queue_free())
	d.popup_centered()


static func nom_propre(t: String) -> String:
	var r := ""
	for c in t.strip_edges().to_lower():
		var i := "àâäéèêëîïôöùûüç".find(c)
		if i >= 0:
			c = "aaaeeeeiioouuuc"[i]
		r += c if c in "abcdefghijklmnopqrstuvwxyz0123456789" else "_"
	return r.trim_prefix("_").trim_suffix("_")


func _dialogue_touches() -> void:
	var d := AcceptDialog.new()
	d.title = "Souris et touches"
	d.dialog_text = TOUCHES
	_montre_dialogue(d)


func _dialogue_nouveau() -> void:
	var d := ConfirmationDialog.new()
	d.title = "Nouveau modèle"
	d.ok_button_text = "Créer"
	d.cancel_button_text = "Annuler"
	var v := VBoxContainer.new()
	d.add_child(v)
	var n := LineEdit.new()
	n.placeholder_text = "Nom du modèle"
	n.custom_minimum_size.x = 380
	v.add_child(n)
	var c := OptionButton.new()
	for x in DirAccess.get_directories_at(Fabrique.RECETTES):
		c.add_item("Mes modèles / " + joli(x))
		c.set_item_metadata(c.item_count - 1, x)
		if x == nom.get_base_dir():
			c.select(c.item_count - 1)
	v.add_child(c)
	var o := OptionButton.new()
	o.add_item("Suit « %s » : ses changements suivront" % titre(nom))
	o.add_item("Copie de « %s », indépendante" % titre(nom))
	o.add_item("Vide")
	v.add_child(o)
	d.register_text_enter(n)
	d.confirmed.connect(func() -> void: cree(c.get_item_metadata(c.selected) + "/" + nom_propre(n.text), o.selected))
	_montre_dialogue(d)
	n.grab_focus()


func cree(n: String, genre: int) -> void:
	if n.ends_with("/"):
		dit("Il faut un nom")
		return
	if f.rec.has(n) or FileAccess.file_exists(Fabrique.MODELES + n + ".vox"):
		dit("Ce nom existe déjà : " + n)
		return
	_retient_etape()
	var r := {"libre": true, "pieces": []}
	match genre:
		0: r.parents = [nom]
		1:
			var id := f.numero_libre()
			r.peinture = f.peinture(nom)
			for e: Dictionary in f.pieces(nom):
				var p: Dictionary = e.p.duplicate(true)
				p.id = id
				id += 1
				r.pieces.append(p)
	f.rec[n] = r
	_remplit_modeles()
	ouvre(n)


## Une variante de la brique visée, ou une brique toute neuve.
func _dialogue_brique(variante_ := true) -> void:
	var b := _brique_visee() if variante_ else "blocs/bloc_8"
	if b == "":
		dit("Choisis d'abord une brique")
		return
	var d := ConfirmationDialog.new()
	d.title = "Variante de « %s »" % joli(b) if variante_ else "Nouvelle brique"
	d.ok_button_text = "Créer"
	d.cancel_button_text = "Annuler"
	var v := VBoxContainer.new()
	d.add_child(v)
	var n := LineEdit.new()
	n.text = b.get_file() + "_2" if variante_ else ""
	n.placeholder_text = "Nom de la brique"
	n.custom_minimum_size.x = 340
	v.add_child(n)
	var o := OptionButton.new()
	var ici: String = b.get_base_dir() if variante_ else dossier
	for q: TreeItem in _tous(dossiers.get_root()):
		if q.get_metadata(0) != "":
			o.add_item(q.get_metadata(0))
			if q.get_metadata(0) == ici:
				o.select(o.item_count - 1)
	v.add_child(o)
	d.register_text_enter(n)
	d.confirmed.connect(func() -> void:
		var x := o.get_item_text(o.selected) + "/" + nom_propre(n.text)
		if variante(b, x) and not variante_:
			_magica(x))
	_montre_dialogue(d)
	n.grab_focus()
	n.select_all()


## v : dossier/nom de la nouvelle brique, copie de b.
func variante(b: String, v: String) -> bool:
	if v.ends_with("/") or FileAccess.file_exists(Fabrique.BRIQUES + v + ".vox"):
		dit("Ce nom est vide ou déjà pris")
		return false
	DirAccess.copy_absolute(ProjectSettings.globalize_path(Fabrique.BRIQUES + b + ".vox"), ProjectSettings.globalize_path(Fabrique.BRIQUES + v + ".vox"))
	_note_dates()
	f.oublie(v)
	empreintes[v] = f.brique(v).md5
	_remplit_biblio()
	montre_brique(v)
	dit("Brique créée. « Modifier » l'ouvre dans MagicaVoxel, « Remplacer » la met à la place de la pièce choisie")
	return true
