class_name Jauge
extends Control
## Barre de vie, de nitro, d'expérience.

var part := 1.0: set = _part
var part2 := 0.0: set = _part2      # bouclier, par-dessus
var couleur := Color("e2321b"): set = _couleur
var crans := 0


static func neuve(l: float, h: float, c: Color, n := 0) -> Jauge:
	var j := Jauge.new()
	j.custom_minimum_size = Vector2(l, h)
	j.couleur = c
	j.crans = n
	j.mouse_filter = MOUSE_FILTER_IGNORE
	return j


func _part(v: float) -> void:
	v = clampf(v, 0, 1)
	if absf(v - part) > 0.001: queue_redraw()
	part = v


func _part2(v: float) -> void:
	v = clampf(v, 0, 1)
	if absf(v - part2) > 0.001: queue_redraw()
	part2 = v


func _couleur(c: Color) -> void:
	if c != couleur: queue_redraw()
	couleur = c


func _draw() -> void:
	draw_rect(Rect2(Vector2(-3, -3), size + Vector2(6, 6)), Color("1d0f09"))
	draw_rect(Rect2(Vector2.ZERO, size), Color("43251a"))
	var w := size.x * part
	draw_rect(Rect2(0, 0, w, size.y), couleur)
	draw_rect(Rect2(0, 0, w, size.y * 0.28), couleur.lightened(0.3))
	draw_rect(Rect2(0, size.y * 0.78, w, size.y * 0.22), couleur.darkened(0.28))
	if part2 > 0.0:
		draw_rect(Rect2(0, 0, size.x * part2, size.y * 0.4), Color("7ff3ea"))
	for i in range(1, crans):
		draw_rect(Rect2(size.x * i / crans - 1.5, 0, 3, size.y), Color("1d0f09"))
