class_name Manette
extends Node
## La manette. En route : le stick dit où aller, les gâchettes servent au boost et au frein.
## X, Y, B et A ne font rien en roulant : quand un choix s'ouvre en pleine bagarre, on ne prend rien par accident.
## Dans les menus : stick ou croix pour bouger, A pour valider, B pour revenir.

signal appui(b: int)           # un bouton vient d'être enfoncé
signal change                  # on passe de la manette au clavier, ou l'inverse
signal perdue                  # la manette est débranchée

const ZONE := 0.35             # en dessous, le stick est au repos
const NOMS := {                # clavier, manette Xbox, manette PlayStation
	"boost": ["Espace", "RT", "R2"], "carte": ["Tab", "View", "Share"], "parler": ["", "A", "Croix"], "passer": ["Entrée", "A", "Croix"], "suite": ["Clic ou Entrée", "A", "Croix"],
	"x": ["1", "X", "Carré"], "y": ["2", "Y", "Triangle"], "b": ["3", "B", "Rond"], "a": ["", "A", "Croix"], "frein": ["S", "LT", "L2"], "pause": ["Échap", "Menu", "Options"]}
const TEINTES := {"x": Color("3f8fe0"), "y": Color("f2c230"), "b": Color("e2452f"), "a": Color("57b847")}

static var active := false     # le dernier appareil utilisé est la manette
static var sony := false
var ui: Interface
var n := 0                     # numéro de la manette
var vise: Button               # le bouton choisi dans un menu
var la := Vector2.ZERO         # où il était, pour en retrouver un proche s'il disparaît
var ecran := ""
var sens := Vector2i.ZERO
var repete := 0.0


static func touche(quoi: String) -> String:
	return NOMS[quoi][0 if not active else 2 if sony else 1]


func _ready() -> void:
	active = false
	Input.joy_connection_changed.connect(func(i: int, la_: bool):
		if not la_ and i == n and active:
			_passe(false)
			perdue.emit())


func _passe(v: bool) -> void:
	if active == v: return
	active = v
	if v: sony = ["ps", "sony", "dual", "playstation"].any(func(m): return m in Input.get_joy_name(n).to_lower())
	elif is_instance_valid(vise): vise.release_focus()
	vise = null
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if v else Input.MOUSE_MODE_VISIBLE
	change.emit()


## Regarde chaque événement. Vrai : il vient de la manette, et il est traité.
func prend(e: InputEvent) -> bool:
	if e is InputEventJoypadButton:
		n = e.device
		if e.pressed:
			_passe(true)
			if e.button_index < JOY_BUTTON_DPAD_UP or e.button_index > JOY_BUTTON_DPAD_RIGHT: appui.emit(e.button_index)
		return true
	if e is InputEventJoypadMotion:
		if absf(e.axis_value) > 0.5:
			n = e.device
			_passe(true)
		return true
	if (e is InputEventKey and e.pressed) or e is InputEventMouseButton or (e is InputEventMouseMotion and e.relative.length() > 3.0): _passe(false)
	return false


## La direction demandée, au stick ou à la croix.
func direction() -> Vector2:
	var v := Vector2(Input.get_joy_axis(n, JOY_AXIS_LEFT_X), Input.get_joy_axis(n, JOY_AXIS_LEFT_Y))
	if v.length() < ZONE: v = Vector2.ZERO
	for q in [[JOY_BUTTON_DPAD_LEFT, Vector2.LEFT], [JOY_BUTTON_DPAD_RIGHT, Vector2.RIGHT], [JOY_BUTTON_DPAD_UP, Vector2.UP], [JOY_BUTTON_DPAD_DOWN, Vector2.DOWN]]:
		if Input.is_joy_button_pressed(n, q[0]): v += q[1]
	return v.normalized()


func boost() -> bool:
	return Input.get_joy_axis(n, JOY_AXIS_TRIGGER_RIGHT) > 0.3 or Input.is_joy_button_pressed(n, JOY_BUTTON_RIGHT_SHOULDER)


func frein() -> bool:
	return Input.get_joy_axis(n, JOY_AXIS_TRIGGER_LEFT) > 0.3 or Input.is_joy_button_pressed(n, JOY_BUTTON_LEFT_SHOULDER)


# ---------------- les menus ----------------
func _boutons() -> Array:
	return ui.ecrans[ecran].find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not b.is_queued_for_deletion())


## Garde un bouton choisi, et le déplace avec le stick. actif : faux quand X, Y et B choisissent directement.
func menu(dt: float, actif: bool) -> void:
	if not active: return
	var nom := ""
	for e in ui.ecrans: if ui.ecrans[e].visible: nom = e
	if nom != ecran:
		ecran = nom
		vise = null
		la = Vector2.INF
		sens = Vector2i.ZERO
		repete = 0.35                # le stick encore penché de la conduite ne bouge pas le choix
	if ecran == "" or not actif:
		vise = null
		return
	var l := _boutons()
	if not vise in l:
		vise = null
		if ecran == "parle": la = Vector2.INF      # de nouvelles réponses : on repart de la première
		for b: Button in l:
			if vise == null or (la != Vector2.INF and b.get_global_rect().get_center().distance_to(la) < vise.get_global_rect().get_center().distance_to(la)): vise = b
		if vise == null: return
	var v := direction()
	var s := Vector2i.ZERO
	if v != Vector2.ZERO: s = Vector2i(int(signf(v.x)), 0) if absf(v.x) > absf(v.y) else Vector2i(0, int(signf(v.y)))
	repete -= dt
	if s != sens and (sens == Vector2i.ZERO or s == Vector2i.ZERO or repete <= 0.0):
		var neuf := sens == Vector2i.ZERO and repete <= 0.0
		sens = s
		if neuf and s != Vector2i.ZERO:
			_bouge(l, Vector2(s))
			repete = 0.38
	elif s != Vector2i.ZERO and repete <= 0.0:
		_bouge(l, Vector2(s))
		repete = 0.14
	if s == Vector2i.ZERO: repete = minf(repete, 0.0)
	vise.focus_mode = Control.FOCUS_ALL
	if not vise.has_focus(): vise.grab_focus()
	la = vise.get_global_rect().get_center()


## Le bouton le plus proche dans cette direction.
func _bouge(l: Array, d: Vector2) -> void:
	var de := vise.get_global_rect()
	var mieux: Button = null
	var score := INF
	for b: Button in l:
		if b == vise: continue
		var r := b.get_global_rect()
		var e := r.get_center() - de.get_center()
		var long := e.dot(d)
		if long < 4.0: continue
		var cote := absf(e.dot(d.orthogonal()))
		if d.y != 0.0: cote = maxf(0.0, maxf(r.position.x - de.end.x, de.position.x - r.end.x)) * 2.0 + cote * 0.2
		elif cote > (r.size.y + de.size.y) * 0.5: continue      # gauche et droite restent sur la même ligne
		if long + cote * 1.5 < score:
			score = long + cote * 1.5
			mieux = b
	if mieux: vise = mieux


## A : appuie sur le bouton choisi. Faux s'il n'y en a pas.
func valide() -> bool:
	if not is_instance_valid(vise) or not vise.is_visible_in_tree() or vise.disabled: return false
	vise.pressed.emit()
	return true
