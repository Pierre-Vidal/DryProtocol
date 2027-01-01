class_name Interface
extends CanvasLayer
## Menu, tableau de bord, cartes d'amélioration, pause et fin de partie.

signal demande(action: String)
signal carte_prise(i: int)

const ENCRE := Color("1d0f09")
const OS_ := Color("f6e4c4")
const ROUGE := Color("e2321b")
const SARCELLE := Color("2fb9b0")
const BORD := [Color("8a5a35"), Color("2fb9b0"), Color("ffb02e")]
const NOMS := {"com": "Combos", "gun": "Canon de toit", "ram": "Collisions", "las": "Encerclements", "exp": "Explosions", "pou": "Poussière acide"}

var police: Font
var gras: Font
var theme := Theme.new()
var racine := Control.new()
var voile := ColorRect.new()
var dessus := Dessus.new()
var ecrans := {}
var ath := Control.new()
var txt := {}
var j_xp: Jauge
var j_vie: Jauge
var j_nitro: Jauge
var j_boss: Jauge
var b_boss: Control
var segs: Array[Jauge] = []
var convoi := HBoxContainer.new()
var icones: Array[Jauge] = []
var survie_max := 0.0          # le record de survie, donné par le garage
var cle_convoi := ""
var ban := VBoxContainer.new()
var ban_t := 0.0
var cartes := GridContainer.new()
var plan := Plan.new()
var petit := Plan.new()        # la petite carte, en haut à droite
var sable := ColorRect.new()   # le voile de sable qui cache les changements de lieu
var but := PanelContainer.new()          # la mission en cours
var j_but: Jauge
var parole: Parole                       # l'écran de dialogue
var achats := {}               # id -> {b : bouton, crans, l : cadre}
var t_ouvert := 0
var cles: Array[Label] = []    # la touche écrite sur chaque carte
var aide_bas: Label            # les boutons de la manette, en bas des menus


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	police = _police(600)
	gras = _police(800)
	_theme()
	racine.theme = theme
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	racine.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(racine)
	var m := ShaderMaterial.new()
	m.shader = load("res://rendu/ecran.gdshader")
	voile.material = m
	for c: Control in [voile, dessus, ath]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		racine.add_child(c)
	dessus.police = gras
	_ath()
	_banniere()
	_menu()
	_choix()
	_pause()
	_fin()
	_garage()
	_plan()
	_parle()
	_cartes()
	_film()
	_bas()


func _police(p: int) -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Bahnschrift", "Arial Narrow", "Roboto Condensed", "Arial"])
	f.font_weight = p
	f.font_stretch = 80
	return f


static func boite(c: Color, bas: Color, marge := 14, ep := 6) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.border_color = bas
	s.border_width_bottom = ep
	s.content_margin_left = marge + 8
	s.content_margin_right = marge + 8
	s.content_margin_top = marge
	s.content_margin_bottom = marge + ep / 2.0
	s.anti_aliasing = false
	return s


func _theme() -> void:
	theme.default_font = police
	theme.default_font_size = 20
	theme.set_color("font_color", "Label", OS_)
	_style_bouton(theme, "Button", Color("5a2d1c"))


func _style_bouton(ou: Object, type: String, c: Color) -> void:
	for e in [["normal", c, 6], ["hover", c.lightened(0.14), 6], ["pressed", c.darkened(0.15), 2], ["focus", Color.TRANSPARENT, 0], ["disabled", c.darkened(0.4), 6]]:
		var s := boite(e[1], e[1].darkened(0.42) if e[2] else Color("fff3da"), 12, e[2])
		if e[0] == "focus":
			s.draw_center = false
			s.set_border_width_all(5)
		if e[0] == "pressed":
			s.content_margin_top += 4
		if ou is Theme: ou.set_stylebox(e[0], type, s)
		else: ou.add_theme_stylebox_override(e[0], s)
	if ou is Theme:
		for n in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
			ou.set_color(n, type, OS_)


func bouton(t: String, action: String, c := Color("5a2d1c"), taille := 20) -> Button:
	var b := Button.new()
	b.text = t
	b.add_theme_font_override("font", gras)
	b.add_theme_font_size_override("font_size", taille)
	_style_bouton(b, "Button", c)
	b.pressed.connect(func(): demande.emit(action))
	return b


func ecrit(t: String, taille := 20, c := OS_, f: Font = null) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	if f: l.add_theme_font_override("font", f)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func titre(t: String, bloc: float, c := OS_) -> Titre:
	var q := Titre.new()
	q.face = c
	q.bloc = bloc
	q.texte = t
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return q


func _ecran(nom: String, sombre := true) -> VBoxContainer:
	var f := ColorRect.new()
	f.color = Color(ENCRE, 0.80) if sombre else Color.TRANSPARENT
	f.set_anchors_preset(Control.PRESET_FULL_RECT)
	f.mouse_filter = Control.MOUSE_FILTER_STOP if sombre else Control.MOUSE_FILTER_IGNORE
	f.visible = false
	racine.add_child(f)
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_theme_constant_override("separation", 18)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	f.add_child(v)
	ecrans[nom] = f
	return v


func montre(nom: String) -> void:
	for e in ecrans: ecrans[e].visible = e == nom
	ath.visible = not nom in ["menu", "garage", "carte", "parle", "sortie", "film"]
	dessus.visible = nom != "film"
	_aide_bas()
	if nom == "film": txt.film.text = ""
	t_ouvert = Time.get_ticks_msec()
	if nom != "":
		ban.modulate.a = 0.0
		ban_t = 0.0


func _rang(parent: Control, l: Array, ecart := 14) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", ecart)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for c in l: h.add_child(c)
	parent.add_child(h)
	return h


# ---------------- menu ----------------
static func touche(k: Key) -> String:
	return OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(k))


func _menu() -> void:
	var v := _ecran("menu", false)
	v.alignment = BoxContainer.ALIGNMENT_BEGIN
	var haut := MarginContainer.new()
	for m in ["left", "right", "top"]: haut.add_theme_constant_override("margin_" + m, 56)
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(haut)
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 10)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	haut.add_child(g)
	var t := titre("Dry Protocol", 17)
	t.centre = false
	g.add_child(t)
	var p := ecrit("Un camion, une file de remorques armées, et tout le désert à tes trousses.\nSurvis, et abats le Léviathan : il revient toujours plus fort.", 25, OS_, gras)
	p.add_theme_color_override("font_outline_color", ENCRE)
	p.add_theme_constant_override("outline_size", 9)
	g.add_child(p)
	var vide := Control.new()
	vide.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(vide)
	var bas := PanelContainer.new()
	bas.add_theme_stylebox_override("panel", boite(ENCRE, ENCRE, 24, 0))
	v.add_child(bas)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 16)
	bas.add_child(b)
	txt.editeur = bouton("Éditeur du hub", "editeur", Color("3a2a22"))
	txt.editeur.visible = OS.has_feature("editor")
	txt.phys = bouton("", "physique", Color("3a2a22"))
	txt.recom = bouton("Recommencer à zéro", "recommence", Color("3a2a22"))
	txt.son = bouton("Son : oui", "son", Color("3a2a22"))
	var r := _rang(b, [bouton("Jouer", "aventure", ROUGE, 28), bouton("Garage", "garage", Color("9a5a1c"), 28), bouton("Partie rapide", "jouer", Color("177d77")), bouton("Direct au boss", "boss"), txt.editeur, txt.phys, txt.son, txt.recom, bouton("Quitter", "sortir", Color("3a2a22"))])
	r.alignment = BoxContainer.ALIGNMENT_BEGIN
	txt.record = ecrit("", 21, Color("ffb45e"), gras)
	b.add_child(txt.record)
	txt.aide = ecrit("%s et %s, flèches ou souris : tourner      Espace ou clic : boost, pour percuter      %s : freiner      Les armes tirent toutes seules      Boucle ta trace autour des ennemis pour les broyer" % [touche(KEY_A), touche(KEY_D), touche(KEY_S)], 19, Color("e8c99a"))
	txt.aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aide_clavier = txt.aide.text
	b.add_child(txt.aide)


# ---------------- clavier ou manette ----------------
var aide_clavier := ""


func _bas() -> void:
	aide_bas = _ombre(ecrit("", 20, Color("e8c99a"), gras))
	aide_bas.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	racine.add_child(aide_bas)
	aide_bas.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	aide_bas.offset_top = -40
	aide_bas.offset_bottom = -10


## Écrit partout les bonnes touches : celles du clavier, ou celles de la manette.
func touches(P: Partie) -> void:
	var m := Manette.active
	var t := func(q: String) -> String: return Manette.touche(q)
	txt.b_carte.text = "Carte (%s)" % t.call("carte")
	txt.nitro.text = "Boost (%s)" % t.call("boost")
	txt.passer.text = "%s : passer" % t.call("passer")
	parole.suite.text = "%s : la suite" % t.call("suite")
	txt.aide.text = "Stick : diriger ou choisir      %s : valider      %s : boost, pour percuter      %s : freiner      %s : carte      %s : pause      Les armes tirent toutes seules      Boucle ta trace autour des ennemis pour les broyer" % [t.call("a"), t.call("boost"), t.call("frein"), t.call("carte"), t.call("pause")] if m else aide_clavier
	txt.relance.text = ("%s : relancer (%d)" % [t.call("a"), P.relances]) if m and cles.size() == 3 else "Relancer (%d)" % P.relances
	_style_bouton(txt.relance, "Button", Manette.TEINTES.a.darkened(0.35) if m and cles.size() == 3 else Color("5a2d1c"))
	for i in cles.size():
		var q: String = ["x", "y", "b"][i] if m and cles.size() == 3 else ""
		cles[i].text = t.call(q) if q != "" else str(i + 1)
		cles[i].visible = not m or q != ""
		cles[i].add_theme_stylebox_override("normal", boite(Manette.TEINTES[q] if q != "" else OS_, (Manette.TEINTES[q] if q != "" else Color("a98a62")).darkened(0.35), 5 if q != "" else 1, 4))
		cles[i].add_theme_font_size_override("font_size", 30 if q != "" else 16 if cles.size() > 3 else 22)
	_aide_bas()


func _aide_bas() -> void:
	var ici := ""
	for e in ecrans: if ecrans[e].visible: ici = e
	var choisir := "Stick : choisir      %s : valider" % Manette.touche("a")
	aide_bas.text = {"fin": choisir, "choix": choisir if cles.size() > 3 else "", "pause": choisir + "      %s : reprendre" % Manette.touche("b"), "garage": choisir + "      %s : repartir" % Manette.touche("b"), "cartes": choisir + "      %s : rester au hub" % Manette.touche("b"), "carte": "%s : reprendre la route" % Manette.touche("b")}.get(ici, "")
	aide_bas.visible = Manette.active and aide_bas.text != ""


# ---------------- choix ----------------
func _choix() -> void:
	var v := _ecran("choix")
	txt.titre_choix = titre("Niveau 2", 8)
	v.add_child(txt.titre_choix)
	txt.sous_choix = ecrit("", 21, Color("e8c99a"))
	txt.sous_choix.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(txt.sous_choix)
	cartes.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cartes.add_theme_constant_override("h_separation", 22)
	cartes.add_theme_constant_override("v_separation", 14)
	cartes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(cartes)
	txt.relance = bouton("Relancer", "relancer")
	_rang(v, [txt.relance])


func ouvre_choix(P: Partie, l: Array[Dictionary], relance: bool) -> void:
	txt.titre_choix.texte = "Accroche ta première remorque" if P.depart else ("Équipe ton convoi" if P.direct else "Niveau %d" % (P.lvl - P.attente + 1)) if P.attente else "Caisse de butin"
	txt.titre_choix.bloc = 6.0 if P.depart else 8.0
	txt.sous_choix.text = ("Les autres armes sont chez les gens du hub : va leur parler." if P.aventure and P.acquis.size() < Lieux.TOUS.size() else "Toutes les armes sont là. Tu en gagneras d'autres en montant de niveau.") if P.depart else ("Encore %d améliorations à choisir." % P.attente if P.attente > 1 else "Choisis une amélioration.")
	txt.relance.visible = relance
	for c in cartes.get_children(): c.queue_free()
	cles.clear()
	var trois := l.size() == 3
	cartes.columns = mini(6, l.size())
	for i in l.size():
		var c := _carte(l[i], i, l.size() > 3)
		if not trois:
			cartes.add_child(c)
			continue
		var m := MarginContainer.new()     # posées comme les boutons de la manette : X à gauche, Y en haut, B à droite, et A dessous
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_bottom" if i == 1 else "margin_top", 56)
		m.add_child(c)
		cartes.add_child(m)
	touches(P)
	montre("choix")
	if P.depart: ath.visible = false


func _carte(c: Dictionary, i: int, petite := false) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(238, 300) if petite else Vector2(420, 440)
	for e in [["normal", 0.0], ["hover", 0.10], ["pressed", 0.05], ["focus", 0.0]]:
		var s := boite(Color("43251a").lightened(e[1]), BORD[c.rar], 0, 8)
		s.set_border_width_all(5)
		s.border_width_bottom = 12
		if e[1] > 0: s.border_color = BORD[c.rar].lightened(0.25)
		b.add_theme_stylebox_override(e[0], s)
	b.focus_mode = Control.FOCUS_NONE
	b.pressed.connect(func(): carte_prise.emit(i))
	var v := VBoxContainer.new()
	v.set_anchors_preset(Control.PRESET_FULL_RECT)
	v.offset_left = 14 if petite else 22
	v.offset_right = -14 if petite else -22
	v.offset_top = 14
	v.offset_bottom = -24
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 6)
	b.add_child(v)
	v.add_child(Portrait.neuf(c.mod, c.lv, Vector2i(210, 138) if petite else Vector2i(376, 250)))
	if not petite: v.add_child(ecrit(c.tag, 19, BORD[c.rar].lightened(0.25)))
	v.add_child(ecrit(c.nom, 21 if petite else 33, OS_, gras))
	var t := ecrit(c.tx, 17 if petite else 21, Color("e8c99a"))
	t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(t)
	if i > 8: return b
	var k := ecrit(str(i + 1), 16 if petite else 22, ENCRE, gras)
	cles.append(k)
	k.add_theme_stylebox_override("normal", boite(OS_, Color("a98a62"), 1, 4))
	k.position = Vector2(12, 12) if petite else Vector2(18, 16)
	b.add_child(k)
	return b


# ---------------- pause et fin ----------------
func _pause() -> void:
	var v := _ecran("pause")
	v.add_child(titre("Moteur au ralenti", 9))
	txt.b_hub = bouton("Retour au hub", "hub", Color("177d77"))
	_rang(v, [bouton("Reprendre", "reprendre", ROUGE, 26), bouton("Son", "son"), txt.b_hub, bouton("Menu", "menu")])


func _fin() -> void:
	var v := _ecran("fin")
	txt.titre_fin = titre("Convoi détruit", 11)
	v.add_child(txt.titre_fin)
	txt.sous_fin = ecrit("", 22, Color("e8c99a"))
	txt.sous_fin.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(txt.sous_fin)
	txt.stats = _rang(v, [], 56)
	txt.degats = VBoxContainer.new()
	txt.degats.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	txt.degats.add_theme_constant_override("separation", 9)
	v.add_child(txt.degats)
	txt.suite = bouton("Continuer sans fin", "suite", Color("177d77"))
	_rang(v, [bouton("Repartir", "repartir", ROUGE, 26), txt.suite, bouton("Retour au hub", "hub", Color("177d77")), bouton("Garage", "garage", Color("9a5a1c")), bouton("Menu", "menu")])


func ouvre_fin(P: Partie, nouveau_record: bool, bourse := 0) -> void:
	txt.titre_fin.texte = "Léviathan abattu" if P.gagne else "Convoi détruit"
	txt.sous_fin.text = ("La route est à toi." if P.gagne else "Tes wagons sont perdus. Tes armes gagnées et tes découvertes restent." if P.aventure else "Le désert garde la ferraille.") + ("  Nouveau record !" if nouveau_record else "") + ("\n+%d pièces, tu en as %d à dépenser chez le mécano." % [int(P.argent), bourse] if P.paye else "\nL'accès direct au boss ne rapporte pas d'argent.")
	for c in txt.stats.get_children() + txt.degats.get_children(): c.queue_free()
	for q in [[Outil.duree(P.t), "de survie" if P.aventure else "sur la route"], [str(P.kills), "épaves"], [str(P.lvl), "niveau"], [str(P.rem.size()), "remorques"]] + ([[str(P.cycle), "Léviathans" if P.cycle > 1 else "Léviathan"], ["%d / %d" % [P.decouvertes.size(), Garage.tout().size()], "découvertes"], ["%d / %d" % [P.acquis.size(), Lieux.TOUS.size()], "armes gagnées"]] if P.aventure else []):
		var b := VBoxContainer.new()
		for l in [ecrit(q[0], 46, OS_, gras), ecrit(q[1], 20, Color("e8c99a"))]:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.add_child(l)
		txt.stats.add_child(b)
	var k := P.degats_par.keys()
	k.sort_custom(func(a, b): return P.degats_par[a] > P.degats_par[b])
	for id in k.slice(0, 7):
		var n := ecrit(NOMS[id] if NOMS.has(id) else Reglages.REM[id].nom, 20)
		n.custom_minimum_size.x = 210
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		var j := Jauge.neuve(400, 16, Color("ffb45e"))
		j.part = P.degats_par[id] / P.degats_par[k[0]]
		j.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var c := ecrit(str(roundi(P.degats_par[id])), 20)
		c.custom_minimum_size.x = 100
		_rang(txt.degats, [n, j, c])
	txt.suite.visible = P.gagne
	montre("fin")


# ---------------- garage ----------------
func _garage() -> void:
	var v := _ecran("garage")
	v.add_child(titre("Chez le mécano", 8))
	txt.bourse = ecrit("", 27, Color("ffd84a"), gras)
	txt.bourse.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(txt.bourse)
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gauche := PanelContainer.new()
	gauche.add_theme_stylebox_override("panel", boite(Color("43251a"), Color("2a160d"), 0, 8))
	gauche.add_child(Portrait.neuf("cab", 0, Vector2i(330, 330)))
	_rang(v, [gauche, g], 18)
	for id in Garage.LISTE:
		var q: Array = Garage.LISTE[id]
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(212, 0)
		p.add_theme_stylebox_override("panel", boite(Color("43251a"), Color("2a160d"), 6, 6))
		var c := VBoxContainer.new()
		c.add_theme_constant_override("separation", 5)
		p.add_child(c)
		var im := Portrait.neuf(q[2], 1, Vector2i(120, 84), false)
		im.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		c.add_child(im)
		c.add_child(ecrit(q[0], 21, OS_, gras))
		var t := ecrit(q[1], 16, Color("e8c99a"))
		t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t.custom_minimum_size = Vector2(180, 42)
		c.add_child(t)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 4)
		for i in q[3]:
			var k := ColorRect.new()
			k.custom_minimum_size = Vector2(16, 10)
			h.add_child(k)
		c.add_child(h)
		var b := bouton("", "achat_" + id, Color("177d77"), 18)
		c.add_child(b)
		achats[id] = {"b": b, "crans": h}
		g.add_child(p)
	_rang(v, [bouton("C'est bon, je repars", "sors_garage", ROUGE, 24)])


func remplit_garage(G: Garage) -> void:
	txt.bourse.text = "%d pièces. " % G.argent + ("Pars à l'aventure pour en gagner, puis reviens me voir." if G.argent < 60 else "Les améliorations restent pour toutes les parties.")
	for id in achats:
		var p := G.prix(id)
		var b: Button = achats[id].b
		b.text = "Au maximum" if p < 0 else "%d pièces" % p
		b.disabled = p < 0 or p > G.argent
		b.modulate.a = 0.55 if b.disabled else 1.0
		var l: Array = achats[id].crans.get_children()
		for i in l.size(): l[i].color = Color("ffb02e") if i < G.niveau(id) else ENCRE


# ---------------- carte de l'aventure ----------------
func _plan() -> void:
	var v := _ecran("carte")
	v.add_child(titre("La carte", 7))
	plan.police = gras
	plan.custom_minimum_size = Vector2(1090, 720)
	plan.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	plan.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(plan)
	_rang(v, [bouton("Reprendre la route", "reprendre", ROUGE, 24)])


# ---------------- les gens de l'aventure ----------------
func _parle() -> void:
	_ecran("parle")
	parole = Parole.neuf(self)
	ecrans.parle.add_child(parole)


# ---------------- le choix de la carte ----------------
func _cartes() -> void:
	var v := _ecran("cartes")
	v.add_child(titre("Choisis ta carte", 9))
	txt.cartes = _rang(v, [], 34)
	_rang(v, [bouton("Rester au hub", "rester", Color("177d77"), 24)])


func ouvre_cartes(G: Garage) -> void:
	for c in txt.cartes.get_children(): c.queue_free()
	txt.cartes.add_child(_destination("Le grand désert", "chateau_d_eau", "Survis, découvre ses secrets, et abats le Léviathan : il revient toujours plus fort.\n\n" + ("Record : %s      Découvertes : %d sur %d" % [Outil.duree(G.survie), G.connus.size(), Garage.tout().size()] if G.survie > 0.0 else "Derrière la porte, on ne revient pas."), "desert"))
	txt.cartes.add_child(_destination("Nouvelle carte", "immeuble", "Tu l'as gagnée en abattant le Léviathan !\n\nElle t'attend dans le jeu complet." if G.victoires > 0 else "Abats le Léviathan pour la gagner.\n\nElle t'attend dans le jeu complet.", ""))
	montre("cartes")


func _destination(nom: String, modele: String, texte: String, action: String) -> PanelContainer:
	var ouverte := action != ""
	var f := PanelContainer.new()
	var s := boite(Color("43251a") if ouverte else Color("2b211d"), SARCELLE if ouverte else Color("6b5a50"), 22, 20)
	s.set_border_width_all(5)
	s.border_width_bottom = 12
	f.add_theme_stylebox_override("panel", s)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 520
	v.add_theme_constant_override("separation", 14)
	f.add_child(v)
	var p := Portrait.neuf(modele, 1, Vector2i(520, 250), ouverte)
	var cadre := Control.new()
	cadre.custom_minimum_size = p.custom_minimum_size
	cadre.add_child(p)
	v.add_child(cadre)
	if not ouverte:
		p.modulate = Color(0.10, 0.08, 0.08)
		cadre.add_child(Cadenas.new())
	var t := ecrit(nom, 36, OS_ if ouverte else Color("b3a08e"), gras)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var e := ecrit(texte, 21, Color("e8c99a") if ouverte else Color("a5968a"))
	e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	e.custom_minimum_size = Vector2(520, 124)
	v.add_child(e)
	var b := bouton("Passer la porte" if ouverte else "Indisponible dans la démo", action, ROUGE if ouverte else Color("4a3d37"), 28)
	b.disabled = not ouverte
	b.add_theme_color_override("font_disabled_color", Color("ffb45e"))
	v.add_child(b)
	return f


# ---------------- le petit film du début ----------------
func _film() -> void:
	var f := _ecran("film", false).get_parent()
	for haut in [true, false]:
		var b := ColorRect.new()
		b.color = ENCRE
		b.set_anchors_preset(Control.PRESET_TOP_WIDE if haut else Control.PRESET_BOTTOM_WIDE)
		if haut: b.offset_bottom = 96
		else: b.offset_top = -124
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		f.add_child(b)
	txt.film = ecrit("", 28, OS_, gras)
	txt.film.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	txt.film.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	txt.film.offset_top = -88
	f.add_child(txt.film)
	var p := ecrit("Entrée : passer", 18, Color("a98a66"))
	txt.passer = p
	p.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	p.offset_left = -160
	p.offset_top = -34
	f.add_child(p)
	sable.color = Color("d9a05f", 0.0)
	sable.set_anchors_preset(Control.PRESET_FULL_RECT)
	sable.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(sable)


func sous_titre(t: String) -> void:
	txt.film.text = t
	txt.film.modulate.a = 0.0
	create_tween().tween_property(txt.film, "modulate:a", 1.0, 0.5)


# ---------------- tableau de bord ----------------
func _ombre(l: Label) -> Label:
	l.add_theme_color_override("font_outline_color", ENCRE)
	l.add_theme_constant_override("outline_size", 8)
	return l


func _coin(n: Control, a: int, d: Rect2) -> void:
	ath.add_child(n)
	n.set_anchors_preset(a)
	n.offset_left = d.position.x
	n.offset_top = d.position.y
	n.offset_right = d.end.x
	n.offset_bottom = d.end.y


func _ath() -> void:
	j_xp = Jauge.neuve(0, 14, SARCELLE)
	_coin(j_xp, Control.PRESET_TOP_WIDE, Rect2(0, 0, 0, 14))
	txt.niveau = _ombre(ecrit("", 30, OS_, gras))
	_coin(txt.niveau, Control.PRESET_TOP_LEFT, Rect2(20, 24, 300, 36))
	txt.epaves = _ombre(ecrit("", 21))
	_coin(txt.epaves, Control.PRESET_TOP_LEFT, Rect2(20, 60, 300, 30))
	txt.argent = _ombre(ecrit("", 21, Color("ffd84a"), gras))
	_coin(txt.argent, Control.PRESET_TOP_LEFT, Rect2(20, 88, 300, 30))
	txt.survie = _ombre(ecrit("", 46, OS_, gras))
	_coin(txt.survie, Control.PRESET_TOP_LEFT, Rect2(20, 122, 300, 54))
	txt.sous_record = _ombre(ecrit("", 19, Color("e8c99a")))
	_coin(txt.sous_record, Control.PRESET_TOP_LEFT, Rect2(20, 174, 300, 28))
	txt.leviathan = _ombre(ecrit("", 23, Color("ffb45e"), gras))
	_coin(txt.leviathan, Control.PRESET_TOP_LEFT, Rect2(20, 208, 400, 32))
	txt.abattus = _ombre(ecrit("", 19, Color("e8c99a")))
	_coin(txt.abattus, Control.PRESET_TOP_LEFT, Rect2(20, 240, 400, 28))
	txt.temps = _ombre(ecrit("", 44, OS_, gras))
	txt.but = _ombre(ecrit("", 21, Color("ffd9a0")))
	for q in [[txt.temps, 18, 52], [txt.but, 68, 30]]:
		q[0].horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_coin(q[0], Control.PRESET_CENTER_TOP, Rect2(-250, q[1], 500, q[2]))
	var hd := HBoxContainer.new()
	hd.alignment = BoxContainer.ALIGNMENT_END
	txt.b_carte = bouton("Carte (Tab)", "carte", Color("177d77"), 18)
	hd.add_child(txt.b_carte)
	hd.add_child(bouton("Son", "son", Color("2c1810"), 18))
	hd.add_child(bouton("Pause", "pause", Color("2c1810"), 18))
	for b: Button in hd.get_children(): b.focus_mode = Control.FOCUS_NONE
	_coin(hd, Control.PRESET_TOP_RIGHT, Rect2(-460, 26, 440, 50))
	petit.mini = true
	petit.police = gras
	petit.clip_contents = true
	_coin(petit, Control.PRESET_TOP_RIGHT, Rect2(-256, 88, 236, 236))
	txt.case = _ombre(ecrit("", 20, OS_, gras))
	txt.case.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coin(txt.case, Control.PRESET_TOP_RIGHT, Rect2(-296, 328, 316, 28))
	# la mission en cours, en haut au milieu
	but.add_theme_stylebox_override("panel", boite(Color(ENCRE, 0.72), ENCRE, 6, 5))
	var bv := VBoxContainer.new()
	bv.add_theme_constant_override("separation", 5)
	txt.but_nom = ecrit("", 23, Color("ffd84a"), gras)
	txt.but_texte = ecrit("", 19)
	txt.but_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	txt.but_texte.custom_minimum_size.x = 500
	for q: Label in [txt.but_nom, txt.but_texte]: q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	j_but = Jauge.neuve(500, 10, Color("ffd84a"))
	for c in [txt.but_nom, txt.but_texte, j_but]: bv.add_child(c)
	but.add_child(bv)
	_coin(but, Control.PRESET_CENTER_TOP, Rect2(-275, 22, 550, 0))
	# cabine et nitro, en bas à gauche
	var g := VBoxContainer.new()
	g.add_theme_constant_override("separation", 7)
	g.alignment = BoxContainer.ALIGNMENT_END
	txt.pv = _ombre(ecrit("", 21, OS_, gras))
	j_vie = Jauge.neuve(290, 22, ROUGE)
	txt.nitro = _ombre(ecrit("Boost (Espace)", 19))
	j_nitro = Jauge.neuve(290, 14, Color("ffb02e"))
	for c in [txt.pv, j_vie, txt.nitro, j_nitro]: g.add_child(c)
	_coin(g, Control.PRESET_BOTTOM_LEFT, Rect2(22, -140, 290, 116))
	# les remorques, en bas au milieu
	convoi.alignment = BoxContainer.ALIGNMENT_CENTER
	convoi.add_theme_constant_override("separation", 5)
	_coin(convoi, Control.PRESET_BOTTOM_WIDE, Rect2(330, -100, -350, 80))
	convoi.offset_right = -20
	convoi.offset_bottom = -18
	# hub : parler à quelqu'un
	txt.b_parle = bouton("", "parler", ROUGE, 26)
	txt.b_parle.focus_mode = Control.FOCUS_NONE
	_coin(txt.b_parle, Control.PRESET_CENTER_BOTTOM, Rect2(-220, -190, 440, 60))
	# le Léviathan
	b_boss = VBoxContainer.new()
	b_boss.add_theme_constant_override("separation", 9)
	var n := _ombre(ecrit("Le Léviathan", 25, Color("ff8a5c"), gras))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_boss.add_child(n)
	j_boss = Jauge.neuve(620, 20, ROUGE, 4)
	b_boss.add_child(j_boss)
	var h := _rang(b_boss, [], 12)
	for i in 8:
		segs.append(Jauge.neuve(68, 9, Color("ffb45e")))
		h.add_child(segs[i])
	_coin(b_boss, Control.PRESET_CENTER_TOP, Rect2(-310, 98, 620, 90))
	for c in ath.find_children("*", "Control", true, false):
		if not c is Button: c.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Change la couleur d'un texte, seulement s'il le faut : c'est lent.
func _couleur(l: Label, c: Color) -> void:
	if l.get_theme_color("font_color") != c: l.add_theme_color_override("font_color", c)


func maj(P: Partie, dt: float) -> void:
	var m: ShaderMaterial = voile.material
	var bas: bool = P.cab.hp < P.cab.maxi * 0.3 and not P.cab.mort and P.mode != "menu"
	m.set_shader_parameter("rouge", clampf(maxf(P.rouge * 1.6, 0.3 + sin(P.rt * 6) * 0.12 if bas else 0.0), 0, 1))
	m.set_shader_parameter("tempete", P.temp_v)
	m.set_shader_parameter("temps", P.rt)
	m.set_shader_parameter("taille", racine.size)
	if P.film == false: sable.color.a = maxf(0.0, sable.color.a - dt * 0.8)
	ban_t -= dt
	ban.modulate.a = clampf(minf(ban_t * 2.0, (3.2 - ban_t) * 7.0), 0, 1)
	if not ath.visible: return
	var tc := P.t - P.cyc0
	j_xp.part = P.xp / P.besoin_xp()
	txt.niveau.text = "Niveau %d" % P.lvl
	txt.epaves.text = "%d épave%s" % [P.kills, "s" if P.kills > 1 else ""]
	txt.argent.text = "%d pièces" % int(P.argent)
	txt.argent.visible = P.paye
	txt.b_carte.visible = P.aventure
	txt.temps.text = Outil.duree(P.t)
	txt.temps.visible = not P.aventure and P.hub == null
	txt.survie.visible = P.aventure
	txt.survie.text = Outil.duree(P.t)
	_couleur(txt.survie, Color("ffd84a") if P.t > survie_max and survie_max > 0.0 else OS_)
	txt.sous_record.visible = txt.survie.visible
	txt.sous_record.text = "de survie" if survie_max <= 0.0 else "Nouveau record !" if P.t > survie_max else "Record : " + Outil.duree(survie_max)
	petit.visible = P.aventure
	txt.case.visible = P.aventure
	if P.aventure:
		var id := Lieux.dans(P.ici)
		txt.case.text = Carte.nom(P.ici) + (", " + Lieux.ENDROITS[id].nom if P.missions.trouves.has(id) else "")
	txt.but.visible = P.boss.is_empty()
	txt.but.text = "Boss dans " + Outil.duree(maxf(0, Reglages.TBOSS - tc)) if tc < Reglages.TBOSS else ""
	if P.aventure: txt.but.text = ""
	txt.leviathan.visible = P.aventure
	if P.aventure:
		var r := maxf(0.0, P.hostiles.boss_t - P.t)
		var la := not P.boss.is_empty()
		txt.leviathan.text = "Le Léviathan est là !" if la else "Léviathan dans " + Outil.duree(r)
		_couleur(txt.leviathan, Color("ff6a4a") if la or r < 30.0 else Color("ffb45e"))
		txt.abattus.text = "%d Léviathan%s abattu%s" % [P.cycle, "s" if P.cycle > 1 else "", "s" if P.cycle > 1 else ""]
	txt.abattus.visible = P.aventure and P.cycle > 0
	var h := P.hub != null
	for q: Control in [j_xp, txt.niveau, txt.epaves]: q.visible = not h
	txt.b_parle.visible = h and P.proche != ""
	if h:
		txt.but.text = ""
		if txt.b_parle.visible: txt.b_parle.text = ("Parler à %s (%s)" % [dessus.noms.get(P.proche, ""), Manette.touche("parler") if Manette.active else touche(KEY_E)]).replace(" à Le ", " au ")
		var g := P.hub.gens.keys().filter(func(i): return i != Hub.MECANO)
		var a := g.filter(func(i): return P.acquis.has(i)).size()
		var q := P.hub.suite(P.boost, P.acquis, P.mission)
		match q.etape:
			"mecano": _but("Un camion tout cassé", "Suis la route jusqu'au garage, et parle au mécano.")
			"planches": _but("Casse les planches", "Prends de l'élan et fonce dedans avec le boost : %s." % Manette.touche("boost"))
			"gens": _but("Va voir %s" % dessus.noms.get(q.qui, ""), "Il donne son arme contre une mission. Tu en as %d sur %d. Tu peux aussi partir : derrière la grande porte, on ne revient pas." % [a, g.size()])
			"mission": _but("Mission " + Lieux.du(dessus.noms.get(q.qui, "")), Lieux.TOUS[q.qui].but + ". Passe la grande porte.")
			_: _but("Tu as toutes les armes !", "Passe la grande porte, survis, et abats le Léviathan.")
		txt.but_nom.text = txt.but_nom.text.replace(" Le ", " le ")
		j_but.visible = q.etape == "gens"
		j_but.part = a / maxf(1.0, g.size())
		var z := P.essaim.panneau() if P.essaim else []
		if not z.is_empty():
			_but(z[0], z[1])
			j_but.visible = true
			j_but.part = clampf(z[2], 0, 1)
	but.visible = P.aventure or h
	if P.aventure:
		var q := P.missions.resume()
		txt.but_nom.text = q[0]
		txt.but_texte.text = q[1]
		j_but.visible = q[2] >= 0.0
		j_but.part = clampf(q[2], 0, 1)
	txt.pv.text = "Cabine  %d / %d" % [ceili(P.cab.hp), P.cab.maxi]
	j_vie.part = P.cab.hp / P.cab.maxi
	j_vie.part2 = P.sh / P.sh_max if P.sh_max > 0 else 0.0
	j_nitro.part = P.nitro
	j_nitro.visible = P.boost
	txt.nitro.visible = P.boost
	b_boss.visible = not P.boss.is_empty()
	if b_boss.visible:
		j_boss.part = P.boss.head.hp / P.boss.head.maxi
		b_boss.offset_top = 136 if P.aventure else 98        # sous le panneau de mission
		b_boss.offset_bottom = b_boss.offset_top + 90
		for i in segs.size():
			segs[i].visible = i < P.boss.segs.size()
			if not segs[i].visible: continue
			segs[i].custom_minimum_size.x = (620.0 - 12.0 * (P.boss.segs.size() - 1)) / P.boss.segs.size()
			var s: Engin = P.boss.segs[i]
			segs[i].part = 0.0 if s.mort else s.hp / s.maxi
	var cle := ",".join(P.rem.map(func(r): return r.id + str(r.lv)))
	if cle != cle_convoi:
		cle_convoi = cle
		_file(P)
	for i in mini(icones.size(), P.rem.size()):
		var r := P.rem[i]
		icones[i].part = 1 - r.ko / 9.0 if r.ko > 0 else r.hp / r.maxi
		icones[i].couleur = Color("ffb45e") if r.ko > 0 else Color("4fe0d4")
		icones[i].get_parent().modulate = Color(0.6, 0.45, 0.4) if r.ko > 0 else Color.WHITE


func _but(nom: String, texte: String) -> void:
	txt.but_nom.text = nom
	txt.but_texte.text = texte


func _file(P: Partie) -> void:
	for c in convoi.get_children(): c.queue_free()
	icones.clear()
	var l := 88 if P.rem.size() <= 10 else 66
	for r in P.rem:
		var v := VBoxContainer.new()
		v.alignment = BoxContainer.ALIGNMENT_END
		v.add_theme_constant_override("separation", 3)
		v.add_child(Portrait.neuf(r.id, r.lv, Vector2i(l, 58), false))
		var j := Jauge.neuve(l - 14, 6, Color("4fe0d4"))
		j.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		icones.append(j)
		v.add_child(j)
		var n := HBoxContainer.new()          # un carré par niveau
		n.alignment = BoxContainer.ALIGNMENT_CENTER
		n.add_theme_constant_override("separation", 3)
		for i in 5:
			var q := ColorRect.new()
			q.custom_minimum_size = Vector2(8, 8)
			q.color = Color("ffb02e") if i < r.lv else ENCRE
			n.add_child(q)
		v.add_child(n)
		var f := PanelContainer.new()
		f.size_flags_vertical = Control.SIZE_SHRINK_END
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var s := boite(Color(ENCRE, 0.55), ENCRE, 0, 0)
		s.set_content_margin_all(4)
		s.content_margin_bottom = 7
		f.add_theme_stylebox_override("panel", s)
		f.add_child(v)
		convoi.add_child(f)


# ---------------- annonces ----------------
func _banniere() -> void:
	ban.alignment = BoxContainer.ALIGNMENT_CENTER
	ban.modulate.a = 0
	ban.mouse_filter = Control.MOUSE_FILTER_IGNORE
	racine.add_child(ban)
	ban.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	ban.offset_top = 210
	txt.ban = titre("", 9)
	ban.add_child(txt.ban)
	txt.ban2 = _ombre(ecrit("", 26, OS_, gras))
	txt.ban2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ban.add_child(txt.ban2)


## petit : le nom d'un lieu, en haut, sans cacher l'action.
func annonce(t: String, s: String, petit := false) -> void:
	txt.ban.bloc = 5.0 if petit else 9.0
	ban.offset_top = 172.0 if petit else 230.0
	txt.ban.texte = t
	txt.ban2.text = s
	ban_t = 3.2
