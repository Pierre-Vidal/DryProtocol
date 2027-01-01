class_name Parole
extends Control
## L'écran de dialogue : le décor dessiné derrière, le personnage dessiné devant, ses phrases qui s'écrivent, puis nos réponses.

signal choisi(i: int)

const VITESSE := 55.0          # lettres par seconde

var I: Interface
var fond := TextureRect.new()
var ombre := ColorRect.new()
var gens := TextureRect.new()
var boite := PanelContainer.new()
var nom: Label
var lieu: Label
var dit: Label
var suite: Label
var reponses := VBoxContainer.new()
var cadeau := VBoxContainer.new()
var phrases: Array = []
var choix: Array = []
var fort := 0                  # la réponse en rouge
var n := 0
var lettres := 0.0
var t := 0.0
var entree := 0.0


static func neuf(interface: Interface) -> Parole:
	var p := Parole.new()
	p.I = interface
	p._monte()
	return p


func _monte() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	for q: TextureRect in [fond, gens]:
		q.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		q.mouse_filter = MOUSE_FILTER_IGNORE
	fond.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	fond.set_anchors_preset(PRESET_FULL_RECT)
	add_child(fond)
	ombre.color = Color(Interface.ENCRE, 0.22)
	ombre.set_anchors_preset(PRESET_FULL_RECT)
	ombre.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(ombre)
	gens.stretch_mode = TextureRect.STRETCH_SCALE
	add_child(gens)
	boite.add_theme_stylebox_override("panel", Interface.boite(Color("43251a", 0.96), Color("2a160d"), 20, 10))
	boite.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(boite)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	boite.add_child(h)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 10)
	h.add_child(v)
	nom = I.ecrit("", 40, Color("ffd84a"), I.gras)
	lieu = I.ecrit("", 19, Color("e8c99a"))
	dit = I.ecrit("", 28)
	dit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dit.custom_minimum_size.y = 112
	dit.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	suite = I.ecrit("Clic ou Entrée : la suite", 18, Color("ffb45e"))
	reponses.add_theme_constant_override("separation", 8)
	for q in [nom, lieu, dit, suite, reponses]: v.add_child(q)
	cadeau.alignment = BoxContainer.ALIGNMENT_CENTER
	cadeau.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(cadeau)
	for q in find_children("*", "Control", true, false): q.mouse_filter = MOUSE_FILTER_IGNORE


static func image(dossier: String, qui: String) -> Texture2D:
	for e in ["png", "jpg"]:
		var f := "res://dessins/%s/%s.%s" % [dossier, qui, e]
		if ResourceLoader.exists(f): return load(f)
	return null


## Pas encore de dessin : un bonhomme en carrés bleus, en attendant dessins/gens/<nom>.png.
static func _carres() -> Texture2D:
	var i := Image.create(360, 700, false, Image.FORMAT_RGBA8)
	for q in [[Rect2i(80, 0, 200, 200), "4a8fd0"], [Rect2i(60, 212, 240, 250), "4a8fd0"], [Rect2i(0, 224, 50, 210), "2f6fb1"], [Rect2i(310, 224, 50, 210), "2f6fb1"], [Rect2i(70, 474, 104, 226), "2f6fb1"], [Rect2i(186, 474, 104, 226), "2f6fb1"]]:
		i.fill_rect(q[0], Color("1d3a5c"))
		i.fill_rect(q[0].grow(-7), Color(q[1]))
	return ImageTexture.create_from_image(i)


## Quelqu'un entre en scène.
func ouvre(qui: String, son_nom: String, son_lieu: String) -> void:
	fond.texture = image("lieux", qui)
	gens.texture = image("gens", qui)
	if gens.texture == null: gens.texture = _carres()
	ombre.color.a = 0.22 if fond.texture else 0.45
	nom.text = son_nom
	lieu.text = son_lieu
	lieu.visible = son_lieu != ""
	entree = 0.0
	_place()


## Il parle, puis on peut répondre. montre : un wagon à faire voir, avec sa légende.
func parle(l: Array, reponses_: Array, montre := "", legende := "", fort_ := 0) -> void:
	phrases = l if not l.is_empty() else ["…"]
	choix = reponses_
	fort = fort_
	n = 0
	for c in cadeau.get_children(): c.queue_free()
	cadeau.visible = montre != ""
	if montre != "":
		cadeau.add_child(Portrait.neuf(montre, 2, Vector2i(230, 170)))
		for q in [[legende, 18, Color("e8c99a")], [Reglages.REM[montre].nom if Reglages.REM.has(montre) else "Le boost", 22, Interface.OS_]]:
			var e := I.ecrit(q[0], q[1], q[2], I.gras)
			e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			cadeau.add_child(e)
	_phrase()


func _phrase() -> void:
	dit.text = phrases[n]
	dit.visible_characters = 0
	lettres = 0.0
	suite.visible = true
	for c in reponses.get_children():
		reponses.remove_child(c)
		c.queue_free()


func finie() -> bool:
	return dit.visible_characters < 0


## Clic, Entrée ou A : finit la phrase, ou passe à la suivante.
func avance() -> void:
	if not finie(): _fin_phrase()
	elif n < phrases.size() - 1:
		n += 1
		_phrase()
	elif choix.size() == 1: choisi.emit(0)


func _fin_phrase() -> void:
	dit.visible_characters = -1
	if n < phrases.size() - 1: return
	suite.visible = false
	for i in choix.size():
		var b := I.bouton("%d.  %s" % [i + 1, choix[i]], "", Color("5a2d1c") if i != fort else Interface.ROUGE, 22)
		for s in b.pressed.get_connections(): b.pressed.disconnect(s.callable)
		b.pressed.connect(func(): choisi.emit(i))
		b.focus_mode = FOCUS_NONE
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		reponses.add_child(b)


## Au clavier : la réponse numéro i.
func repond(i: int) -> void:
	if finie() and n == phrases.size() - 1 and i >= 0 and i < choix.size(): choisi.emit(i)


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		avance()
		accept_event()


func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt
	entree = minf(1.0, entree + dt * 3.2)
	if not finie():
		lettres += dt * VITESSE
		dit.visible_characters = int(lettres)
		if dit.visible_characters >= dit.text.length(): _fin_phrase()
	_place()


func _place() -> void:
	var s := size
	if s.x < 10: return
	var g := clampf(s.x * 0.30, 300, 620)
	boite.size = Vector2(s.x - g - 40, 0)
	boite.position = Vector2(g, s.y - boite.size.y - 34)
	if gens.texture == null: return
	# il respire, et bouge un peu quand il parle
	var h := s.y * 0.94
	var k := gens.texture.get_size()
	var bouge := absf(sin(t * 11.0)) * 5.0 if not finie() else 0.0
	var e := 1.0 - pow(1.0 - entree, 3.0)
	gens.size = Vector2(h * k.x / k.y, h * (1.0 + 0.006 * sin(t * 2.0)))
	gens.position = Vector2(g * 0.52 - gens.size.x / 2.0 - (1.0 - e) * 260.0, s.y - gens.size.y + 14.0 - bouge)
	gens.modulate.a = e
