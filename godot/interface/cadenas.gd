class_name Cadenas
extends Control
## Un cadenas dessiné en petits carrés, posé au milieu de ce qui est fermé.

const DESSIN := ["...aaaaa...", "..aa...aa..", "..a.....a..", "..a.....a..", ".ooooooooo.", ".ojjjjjjjo.", ".ojjjnjjjo.", ".ojjjnjjjo.", ".ojjjjjjjo.", ".ooooooooo."]
const COULEURS := {"a": "b9b2a6", "o": "8a5f1c", "j": "ffb02e", "n": "1d0f09"}
const COTE := 15.0


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	var o := size / 2.0 - Vector2(DESSIN[0].length(), DESSIN.size()) * COTE / 2.0
	for y in DESSIN.size():
		for x in DESSIN[y].length():
			if COULEURS.has(DESSIN[y][x]): draw_rect(Rect2(o + Vector2(x, y) * COTE, Vector2(COTE, COTE)), Color(COULEURS[DESSIN[y][x]]))
