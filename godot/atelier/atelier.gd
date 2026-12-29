@tool
extends Control
## L'atelier : on assemble des briques voxel pour faire les modèles du jeu.
## Marche comme onglet de l'éditeur (addons/vox) ou tout seul (atelier.tscn, F6).

signal fichiers_ecrits(chemins: PackedStringArray)

const Fabrique := preload("fabrique.gd")
const Vue := preload("vue.gd")
const Vignettes := preload("vignettes.gd")
const NOMS := {"base": "La base des wagons", "_niveau3": "Blindage niveau 3", "_niveau5": "Blindage niveau 5",
	"cab": "Camion", "tgun": "Canon de toit", "tjeep": "Mitrailleuse de jeep", "tboss": "Tourelle du Léviathan", "_base": "La base des wagons du Léviathan",
	"bosswg": "Léviathan : wagon de tir", "bosswm": "Léviathan : mortier", "bosswf": "Léviathan : citerne", "bosswn": "Léviathan : hangar à motos"}
const ACCENTS := {"a": "à", "chassis": "châssis", "reservoir": "réservoir", "cheminee": "cheminée", "lateral": "latéral", "cote": "côté", "metal": "métal",
	"leviathan": "Léviathan", "affut": "affût", "arbalete": "arbalète", "generateur": "générateur", "electronique": "électronique", "energie": "énergie",
	"lumieres": "lumières", "details": "détails", "crane": "crâne", "chaine": "chaîne", "pylone": "pylône", "arriere": "arrière", "couche": "couché",
	"doree": "dorée", "rangee": "rangée", "cable": "câble", "charge": "chargé"}
const AIDE := "Clic : choisir ou poser   ·   Tirer : déplacer   ·   Clic droit : tourner la vue   ·   Molette : zoom   ·   Clic molette : glisser la vue\nFlèches, Page haut/bas : bouger d'un voxel (Maj : 5)   ·   R T Y : tourner   ·   M : miroir   ·   Ctrl+D : copier   ·   Suppr : enlever   ·   Échap : lâcher"

var f: Fabrique
var nom := ""                                    # modèle ouvert
var sel := -1                                    # numéro (id) de la pièce choisie
var main_ := {}                                  # pièce en main : dictionnaire d'une pièce ; "id" >= 0 si on déplace une pièce existante
var l: Array = []                                # pièces montrées : [{p, origine}]
var passe: Array = []
var futur: Array = []
var enregistrees := {}                           # nom -> texte de la recette sur le disque
var dates := {}
var pret := false
var occupe := false
var signe_de_vie := 0
var encore := false
var forces: Array = []

var vue: Vue
var vign: Vignettes
var images := {}
var b_modele: Button
var menu: PopupPanel
var arbre_modeles: Tree
var b_enreg: Button
var b_defaire: Button
var b_refaire: Button
var c_tourelle: CheckBox
var message: Label
var cherche: LineEdit
var categorie: OptionButton
var biblio: ItemList
var info_brique: Label
var parents: HFlowContainer
var peint: Array[ColorPickerButton] = []
var arbre: Tree
var fiche: VBoxContainer
var titre_piece: Label
var portee: OptionButton
var cotes: Array[SpinBox] = []
var c_miroir: CheckBox
var couleurs: HFlowContainer
var _calme := false                              # on remplit les champs : ne pas réagir
var _avant_couleur := {}
var horloge := 0.0


func _ready() -> void:
	f = Fabrique.new()
	_memorise()
	_note_dates()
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
	b_modele = _bouton(haut, "Choisir un modèle", _ouvre_menu, "Le modèle sur lequel tu travailles")
	b_modele.custom_minimum_size.x = 230
	_bouton(haut, "Nouveau…", _dialogue_nouveau, "Créer un modèle vide, une copie, ou un modèle qui suit celui-ci")
	b_enreg = _bouton(haut, "Enregistrer", enregistre, "Ctrl+S : enregistre et refait tous les modèles concernés")
	b_defaire = _bouton(haut, "Annuler", defait, "Ctrl+Z")
	b_refaire = _bouton(haut, "Refaire", refait, "Ctrl+Y")
	c_tourelle = CheckBox.new()
	c_tourelle.text = "Voir la tourelle"
	c_tourelle.button_pressed = true
	c_tourelle.toggled.connect(func(_o: bool) -> void: _tourelle())
	haut.add_child(c_tourelle)
	_bouton(haut, "Recentrer", func() -> void: vue.cadre_tout())
	message = Label.new()
	message.size_flags_horizontal = SIZE_EXPAND_FILL
	message.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	message.clip_text = true
	haut.add_child(message)

	var milieu := HSplitContainer.new()
	milieu.size_flags_vertical = SIZE_EXPAND_FILL
	tout.add_child(milieu)
	milieu.add_child(_panneau_briques())
	var droite := HSplitContainer.new()
	droite.size_flags_horizontal = SIZE_EXPAND_FILL
	milieu.add_child(droite)
	var centre := Control.new()
	centre.size_flags_horizontal = SIZE_EXPAND_FILL
	centre.custom_minimum_size = Vector2(300, 250)
	centre.clip_contents = true
	droite.add_child(centre)
	vue = Vue.new()
	vue.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	centre.add_child(vue)
	centre.add_child(vue.repere)
	vue.repere.text = AIDE
	vue.repere.add_theme_font_size_override("font_size", 12)
	vue.repere.add_theme_color_override("font_color", Color(1, 1, 1, 0.6))
	vue.pose.connect(_pose)
	vue.choisie.connect(_choisie)
	vue.saisie.connect(_saisie)
	vue.lachee.connect(_lachee)
	vue.touche.connect(_touche)
	droite.add_child(_panneau_modele())

	vign = Vignettes.new()
	vign.f = f
	vign.prete.connect(_vignette)
	add_child(vign)
	menu = PopupPanel.new()
	arbre_modeles = Tree.new()
	arbre_modeles.hide_root = true
	arbre_modeles.custom_minimum_size = Vector2(300, 480)
	arbre_modeles.item_selected.connect(func() -> void:
		var n: Variant = arbre_modeles.get_selected().get_metadata(0)
		if n:
			menu.hide()
			ouvre.call_deferred(n))
	menu.add_child(arbre_modeles)
	add_child(menu)
	_remplit_biblio()
	ouvre("wagons/fla1" if f.rec.has("wagons/fla1") else (f.rec.keys()[0] if f.rec.size() else ""))
	_maj()


func _panneau_briques() -> Control:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 270
	var t := Label.new()
	t.text = "Briques"
	v.add_child(t)
	var h := HBoxContainer.new()
	v.add_child(h)
	cherche = LineEdit.new()
	cherche.placeholder_text = "Chercher"
	cherche.clear_button_enabled = true
	cherche.size_flags_horizontal = SIZE_EXPAND_FILL
	cherche.text_changed.connect(func(_t: String) -> void: _filtre())
	h.add_child(cherche)
	categorie = OptionButton.new()
	categorie.item_selected.connect(func(_i: int) -> void: _filtre())
	h.add_child(categorie)
	biblio = ItemList.new()
	biblio.size_flags_vertical = SIZE_EXPAND_FILL
	biblio.icon_mode = ItemList.ICON_MODE_TOP
	biblio.max_columns = 0
	biblio.fixed_column_width = 80
	biblio.fixed_icon_size = Vector2i(Vignettes.COTE, Vignettes.COTE)
	biblio.max_text_lines = 2
	biblio.same_column_width = true
	biblio.add_theme_font_size_override("font_size", 11)
	biblio.item_clicked.connect(func(i: int, _p: Vector2, b: int) -> void:
		if b == MOUSE_BUTTON_LEFT: prend(biblio.get_item_metadata(i)))
	v.add_child(biblio)
	info_brique = Label.new()
	info_brique.text = "Clique une brique, puis pose-la sur le modèle."
	info_brique.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_brique.custom_minimum_size.y = 40
	v.add_child(info_brique)
	h = HBoxContainer.new()
	v.add_child(h)
	_bouton(h, "Modifier", func() -> void: _magica(_brique_visee()), "Ouvre la brique dans MagicaVoxel. Enregistre là-bas : tout se met à jour ici.")
	_bouton(h, "Variante…", _dialogue_variante, "Copie la brique sous un autre nom, pour la changer sans toucher aux autres modèles")
	_bouton(h, "Dossier", func() -> void: OS.shell_open(ProjectSettings.globalize_path(Fabrique.BRIQUES)), "Dépose ici n'importe quel .vox, dans un des dossiers : il devient une brique")
	return v


func _panneau_modele() -> Control:
	var s := ScrollContainer.new()
	s.custom_minimum_size.x = 372                         # assez large pour ne pas bouger quand la fiche apparaît
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.size_flags_vertical = SIZE_EXPAND_FILL
	s.add_child(v)
	parents = HFlowContainer.new()
	v.add_child(parents)
	var h := HBoxContainer.new()
	v.add_child(h)
	for i in 2:
		var t := Label.new()
		t.text = ["Couleur", "Liseré"][i]
		h.add_child(t)
		var b := ColorPickerButton.new()
		b.custom_minimum_size = Vector2(56, 26)
		b.edit_alpha = false
		b.picker_created.connect(func() -> void: b.get_popup().about_to_popup.connect(_retient))
		b.color_changed.connect(func(c: Color) -> void: _peint(i, c))
		b.popup_closed.connect(_fin_couleur)
		h.add_child(b)
		peint.append(b)
	arbre = Tree.new()
	arbre.hide_root = true
	arbre.custom_minimum_size.y = 220
	arbre.size_flags_vertical = SIZE_EXPAND_FILL
	arbre.item_selected.connect(_choix_arbre)
	arbre.item_activated.connect(_remet)
	v.add_child(arbre)

	fiche = VBoxContainer.new()
	v.add_child(fiche)
	titre_piece = Label.new()
	titre_piece.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fiche.add_child(titre_piece)
	portee = OptionButton.new()
	portee.add_item("Changer partout")
	portee.add_item("Changer seulement ici")
	portee.tooltip_text = "Cette pièce vient d'un modèle commun : la changer partout, ou en faire une copie rien que pour ce modèle"
	fiche.add_child(portee)
	var g := GridContainer.new()
	g.columns = 3
	fiche.add_child(g)
	for n: String in ["Côté", "Avant/arrière", "Hauteur"]:
		var t := Label.new()
		t.text = n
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
	_bouton(h, "Copier", double, "Ctrl+D : une deuxième pièce pareille, à poser")
	_bouton(h, "Enlever", enleve, "Suppr")
	_bouton(h, "Remplacer", remplace, "Met à sa place la brique choisie dans la liste de gauche")
	return s


func _bouton(ou: Control, texte: String, quoi: Callable, aide := "") -> Button:
	var b := Button.new()
	b.text = texte
	b.tooltip_text = aide
	b.pressed.connect(quoi)
	ou.add_child(b)
	return b


static func joli(n: String) -> String:
	var mots := PackedStringArray()
	for m in n.get_file().trim_prefix("_").split("_", false):
		mots.append(ACCENTS.get(m, m))
	var t := " ".join(mots)
	return t.left(1).to_upper() + t.substr(1)


## Nom d'un modèle tel qu'on le lit dans le jeu : wagons/fla1 -> « Incendie niveau 1 ».
static func titre(n: String) -> String:
	var t := n.get_file()
	if NOMS.has(t):
		return NOMS[t]
	var id := t.left(-1)
	var debut := ""
	if n.begins_with("tourelles/t"):
		id = id.substr(1)
		debut = "Tourelle : "
	if n.get_base_dir() in ["wagons", "tourelles"] and Reglages.REM.has(id):
		return debut + Reglages.REM[id].nom + " niveau " + t.right(1)
	return joli(n)


func dit(t: String) -> void:
	if message:
		message.text = t
		message.tooltip_text = t


# ---------------- liste des briques ----------------
func _remplit_biblio() -> void:
	var c: String = categorie.get_item_metadata(categorie.selected) if categorie.selected > 0 else ""
	categorie.clear()
	categorie.add_item("Toutes")
	for d in DirAccess.get_directories_at(Fabrique.BRIQUES):
		categorie.add_item(joli(d))
		categorie.set_item_metadata(categorie.item_count - 1, d)
		if d == c:
			categorie.select(categorie.item_count - 1)
	_filtre()
	vign.demande(Array(Fabrique.liste(Fabrique.BRIQUES, "vox")).filter(func(n: String) -> bool: return not images.has(n)))


func _filtre() -> void:
	var c: String = categorie.get_item_metadata(categorie.selected) if categorie.selected > 0 else ""
	var t := cherche.text.to_lower()
	biblio.clear()
	for n in Fabrique.liste(Fabrique.BRIQUES, "vox"):
		if (c == "" or n.get_base_dir() == c) and (t == "" or t in n.replace("_", " ")):
			var i := biblio.add_item(joli(n), images.get(n))
			biblio.set_item_metadata(i, n)
			biblio.set_item_tooltip(i, n)


func _vignette(n: String, i: Texture2D) -> void:
	images[n] = i
	for k in biblio.item_count:
		if biblio.get_item_metadata(k) == n:
			biblio.set_item_icon(k, i)


## Brique dont parlent les boutons de gauche : celle de la liste, sinon celle de la pièce choisie.
func _brique_visee() -> String:
	if biblio.is_anything_selected():
		return biblio.get_item_metadata(biblio.get_selected_items()[0])
	var e := _entree(sel)
	return "" if e.is_empty() else e.p.brique


func _info(n: String) -> void:
	if n == "":
		info_brique.text = "Clique une brique, puis pose-la sur le modèle."
		return
	var u := f.utilisateurs(n).size()
	info_brique.text = "%s : %s" % [joli(n), "pas encore utilisée" if u == 0 else "dans %d modèle%s. La modifier les change tous." % [u, "s" if u > 1 else ""]]


# ---------------- modèle ouvert ----------------
func _ouvre_menu() -> void:
	arbre_modeles.clear()
	var r := arbre_modeles.create_item()
	var cats := {}
	var noms := f.rec.keys()
	noms.sort()
	for n: String in noms:
		var c := n.get_base_dir()
		if not cats.has(c):
			cats[c] = arbre_modeles.create_item(r)
			cats[c].set_text(0, joli(c))
			cats[c].set_selectable(0, false)
			cats[c].collapsed = c != nom.get_base_dir()
		var i := arbre_modeles.create_item(cats[c])
		i.set_text(0, titre(n) + ("" if f.dependants(n).size() < 2 else "   (commun à %d)" % f.dependants(n).size()) + ("  •" if modifie(n) else ""))
		i.set_tooltip_text(0, n)
		i.set_metadata(0, n)
	menu.popup(Rect2i(Vector2i(b_modele.get_screen_position() + Vector2(0, b_modele.size.y + 2)), Vector2i(320, 500)))


func ouvre(n: String) -> void:
	if not f.rec.has(n):
		return
	lache()
	nom = n
	sel = -1
	b_modele.text = titre(n) + "   ▾"
	_refait()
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
	vue.montre(f.assemble(l, f.peinture(nom)))
	_tourelle()
	_encadre()
	if not seulement_vue:
		_remplit_droite()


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
	var b := f.tournee(p.brique, p.get("axes", Fabrique.DROIT))
	if b.vox.is_empty():
		return []
	var o := Fabrique.origine(p, b.taille)
	var r := [[o + b.bas, o + b.haut]]
	if p.get("miroir", true) and o.x + b.bas.x != -(o.x + b.haut.x):
		r.append([Vector3i(-(o.x + b.haut.x), o.y + b.bas.y, o.z + b.bas.z), Vector3i(-(o.x + b.bas.x), o.y + b.haut.y, o.z + b.haut.z)])
	return r


func _encadre() -> void:
	var e := _entree(sel)
	vue.encadre([] if e.is_empty() or not main_.is_empty() else _boites(e.p))


func _remplit_droite() -> void:
	_calme = true
	for c in parents.get_children():
		c.queue_free()
	var t := Label.new()
	var r: Dictionary = f.rec[nom]
	t.text = "Suit :" if r.get("parents", []).size() else ("Commun à %d modèles" % f.dependants(nom).size() if f.dependants(nom).size() > 1 or not Fabrique.est_modele(nom) else "Modèle à part")
	parents.add_child(t)
	for q: String in r.get("parents", []):
		_bouton(parents, titre(q), ouvre.bind(q), "Ouvrir " + q)
	var c := f.peinture(nom)
	if c.is_empty():
		c = Fabrique.PEINTURE
	for i in 2:
		peint[i].color = Color(c[i])
	arbre.clear()
	var racine := arbre.create_item()
	var groupes := {}
	var ordre := [nom]
	for e: Dictionary in f.pieces(nom):
		if not ordre.has(e.origine):
			ordre.append(e.origine)
	for o: String in ordre:
		groupes[o] = arbre.create_item(racine)
		groupes[o].set_text(0, "Dans ce modèle" if o == nom else "Vient de : " + titre(o))
		groupes[o].set_selectable(0, false)
	for e: Dictionary in f.pieces(nom):
		var i := arbre.create_item(groupes[e.origine])
		i.set_text(0, joli(e.p.brique))
		i.set_metadata(0, e.p.id)
		if e.p.id == sel:
			i.select(0)
			arbre.scroll_to_item(i)
	var sans: Array = r.get("sans", [])
	if not sans.is_empty():
		var g := arbre.create_item(racine)
		g.set_text(0, "Enlevé ici (double clic : remettre)")
		g.set_selectable(0, false)
		for q: String in r.get("parents", []):
			for e: Dictionary in f.pieces(q):
				if sans.has(e.p.id):
					var i := arbre.create_item(g)
					i.set_text(0, joli(e.p.brique))
					i.set_metadata(0, -e.p.id - 2)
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


func _remplit_fiche() -> void:
	var e := _entree(sel)
	fiche.visible = not e.is_empty()
	if e.is_empty():
		return
	var p: Dictionary = e.p
	titre_piece.text = joli(p.brique) + ("" if e.origine == nom else "   (vient de : %s)" % titre(e.origine))
	portee.visible = e.origine != nom
	portee.set_item_text(0, "Changer partout (%d modèles)" % f.dependants(e.origine).size())
	for k in 3:
		cotes[k].set_value_no_signal(p.pos[k])
	c_miroir.set_pressed_no_signal(p.get("miroir", true))
	for c in couleurs.get_children():
		c.queue_free()
	var vues := {}
	var b := f.brique(p.brique)
	var pc := f.peinture(nom)
	if pc.is_empty():
		pc = Fabrique.PEINTURE
	for c: String in b.noms.values():
		var cle: String = Fabrique.REPERES[0] if Fabrique.NUANCES.has(c) else c
		if vues.has(cle):
			continue
		vues[cle] = true
		var q := ColorPickerButton.new()
		q.custom_minimum_size = Vector2(30, 26)
		q.edit_alpha = false
		q.color = Color(f.couleur(cle, p, pc).get_slice("+", 0))
		q.tooltip_text = "Changer cette couleur, sur cette pièce seulement" + (" (suit la couleur du modèle)" if cle in Fabrique.REPERES else "")
		q.picker_created.connect(func() -> void: q.get_popup().about_to_popup.connect(_retient))
		q.color_changed.connect(func(x: Color) -> void: _recolore(cle, x))
		q.popup_closed.connect(_fin_couleur)
		couleurs.add_child(q)
	if p.has("couleurs"):
		_bouton(couleurs, "Couleurs d'origine", func() -> void:
			var n := _a_changer()
			n.erase("couleurs")
			_refait())


func _choix_arbre() -> void:
	if _calme:
		return
	var m: Variant = arbre.get_selected().get_metadata(0)
	if m is int and m >= 0:
		lache()
		sel = m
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
	return Fabrique.texte(f.rec[n]) != enregistrees.get(n, "")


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


## La pièce choisie, prête à être changée : l'originale (partout), ou une copie rien que pour ce modèle.
func _a_changer(retient := true) -> Dictionary:
	var e := _entree(sel)
	if e.is_empty():
		return {}
	if retient:
		_retient_etape()
	e = _entree(sel)
	if e.origine == nom or portee.selected == 0:
		return e.p
	var p: Dictionary = e.p.duplicate(true)
	_cache_ici(e.p.id)
	p.id = f.numero_libre()
	f.rec[nom].pieces.append(p)
	sel = p.id
	return p


func _cache_ici(id: int) -> void:
	var r: Dictionary = f.rec[nom]
	if not r.has("sans"):
		r.sans = []
	r.sans.append(id)


func bouge(axe: int, v: int, absolu := false) -> void:
	if not main_.is_empty():
		return
	var p := _a_changer()
	if p.is_empty():
		return
	p.pos[axe] = v if absolu else p.pos[axe] + v
	p.pos[2] = maxi(p.pos[2], 0)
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
	var p := main_ if not main_.is_empty() else _a_changer()
	if p.is_empty():
		return
	p.axes = comment.call(p.get("axes", Fabrique.DROIT))
	if p.axes == Fabrique.DROIT:
		p.erase("axes")
	if main_.is_empty():
		_refait()
	else:
		_montre_main()


func miroir() -> void:
	var p := main_ if not main_.is_empty() else _a_changer()
	if p.is_empty():
		return
	if p.get("miroir", true):
		p.miroir = false
	else:
		p.erase("miroir")
	if main_.is_empty():
		_refait()
	else:
		_montre_main()


func enleve() -> void:
	if not main_.is_empty():
		lache()
		return
	var e := _entree(sel)
	if e.is_empty():
		return
	_retient_etape()
	if e.origine == nom or portee.selected == 0:
		f.rec[e.origine].pieces = f.rec[e.origine].pieces.filter(func(p: Dictionary) -> bool: return p.id != sel)
	else:
		_cache_ici(sel)
	sel = -1
	_refait()


func double() -> void:
	var e := _entree(sel)
	if e.is_empty():
		return
	var p: Dictionary = e.p.duplicate(true)
	p.id = -1
	_en_main(p)


func remplace() -> void:
	if not biblio.is_anything_selected() or _entree(sel).is_empty():
		dit("Choisis la pièce sur le modèle, puis la brique à gauche, puis Remplacer")
		return
	lache()
	var p := _a_changer()
	p.brique = biblio.get_item_metadata(biblio.get_selected_items()[0])
	p.erase("couleurs")
	_refait()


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
	var q := f.peinture(nom).duplicate()
	if q.is_empty():
		q = Fabrique.PEINTURE.duplicate()
	q[i] = "#" + c.to_html(false)
	f.rec[nom].peinture = q
	_refait(true)


func _recolore(cle: String, c: Color) -> void:
	if not _etape_couleur() and passe.is_empty():
		_retient_etape()
	var p := _a_changer(false)
	if p.is_empty():
		return
	if not p.has("couleurs"):
		p.couleurs = {}
	var mat := cle.substr(cle.get_slice("+", 0).length())
	p.couleurs[cle] = "#" + c.to_html(false) + mat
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
	vue.grab_focus()


func _montre_main() -> void:
	var q := main_.duplicate(true)
	q.pos = [0, 0, 0]
	q.miroir = false
	var b := f.tournee(main_.brique, main_.get("axes", Fabrique.DROIT))
	if b.vox.is_empty():
		main_ = {}
		vue.prend(null, {})
		dit("Cette brique est vide ou illisible")
		return
	vue.prend(Vue.Maillage.maille(f.assemble([{"p": q, "origine": ""}], f.peinture(nom)), 1.0),
		{"taille": b.taille, "bas": b.bas, "haut": b.haut, "miroir": main_.get("miroir", true), "tiree": main_.id >= 0})


func lache() -> void:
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
		return
	main_ = {}
	vue.prend(null, {})
	biblio.deselect_all()
	_refait()


func _choisie(rang: int) -> void:
	if not main_.is_empty():
		lache()
		biblio.deselect_all()
		return
	sel = l[rang].p.id if rang >= 0 and rang < l.size() and l[rang].origine != "" else -1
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
	var p := _a_changer()
	if not p.is_empty():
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
	forces = []
	d.ecrit_journal()
	f.journal = d.journal
	occupe = false
	if ecrits.size():
		fichiers_ecrits.emit(ecrits)
	if rates.size():
		dit("Impossible d'écrire : " + ", ".join(rates))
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
	for k: String in avant:
		if not dates.has(k) and k[0] == "b":
			f.oublie(k.substr(1))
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
		_refait()
		if b.size() == 1:
			dit("%s a changé" % joli(b[0]))
	await _maj()


# ---------------- MagicaVoxel ----------------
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
		c.add_item(x)
		if x == nom.get_base_dir():
			c.select(c.item_count - 1)
	v.add_child(c)
	var o := OptionButton.new()
	o.add_item("Suit « %s » : ses changements suivront" % titre(nom))
	o.add_item("Copie de « %s », indépendante" % titre(nom))
	o.add_item("Vide")
	v.add_child(o)
	d.register_text_enter(n)
	d.confirmed.connect(func() -> void: cree(c.get_item_text(c.selected) + "/" + nom_propre(n.text), o.selected))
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
	var r := {"pieces": []}
	match genre:
		0: r = {"parents": [nom], "pieces": []}
		1:
			var id := f.numero_libre()
			if f.peinture(nom).size():
				r.peinture = f.peinture(nom).duplicate()
			for e: Dictionary in f.pieces(nom):
				var p: Dictionary = e.p.duplicate(true)
				p.id = id
				id += 1
				r.pieces.append(p)
	f.rec[n] = r
	ouvre(n)


func _dialogue_variante() -> void:
	var b := _brique_visee()
	if b == "":
		dit("Choisis d'abord une brique")
		return
	var d := ConfirmationDialog.new()
	d.title = "Variante de « %s »" % joli(b)
	d.ok_button_text = "Créer"
	d.cancel_button_text = "Annuler"
	var n := LineEdit.new()
	n.text = b.get_file() + "_2"
	n.custom_minimum_size.x = 340
	d.add_child(n)
	d.register_text_enter(n)
	d.confirmed.connect(func() -> void: variante(b, nom_propre(n.text)))
	_montre_dialogue(d)
	n.grab_focus()
	n.select_all()


func variante(b: String, n: String) -> void:
	var v := b.get_base_dir() + "/" + n
	if n == "" or FileAccess.file_exists(Fabrique.BRIQUES + v + ".vox"):
		dit("Ce nom est vide ou déjà pris")
		return
	DirAccess.copy_absolute(ProjectSettings.globalize_path(Fabrique.BRIQUES + b + ".vox"), ProjectSettings.globalize_path(Fabrique.BRIQUES + v + ".vox"))
	_note_dates()
	f.oublie(v)
	_remplit_biblio()
	for i in biblio.item_count:
		if biblio.get_item_metadata(i) == v:
			biblio.select(i)
			biblio.ensure_current_is_visible()
	_info(v)
	dit("Variante créée. « Modifier » l'ouvre dans MagicaVoxel, « Remplacer » la met à la place de la pièce choisie")
