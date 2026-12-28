class_name Titre
extends Control
## Grands titres en blocs : une petite police de 5 x 7 pixels, dessinée en relief.

const L := {
	"A": "01110 10001 10001 11111 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110", "C": "01111 10000 10000 10000 10000 10000 01111",
	"D": "11110 10001 10001 10001 10001 10001 11110", "E": "11111 10000 10000 11110 10000 10000 11111", "F": "11111 10000 10000 11110 10000 10000 10000",
	"G": "01111 10000 10000 10011 10001 10001 01111", "H": "10001 10001 10001 11111 10001 10001 10001", "I": "111 010 010 010 010 010 111",
	"J": "00111 00001 00001 00001 00001 10001 01110", "K": "10001 10010 10100 11000 10100 10010 10001", "L": "10000 10000 10000 10000 10000 10000 11111",
	"M": "10001 11011 10101 10101 10001 10001 10001", "N": "10001 11001 11001 10101 10011 10011 10001", "O": "01110 10001 10001 10001 10001 10001 01110",
	"P": "11110 10001 10001 11110 10000 10000 10000", "Q": "01110 10001 10001 10001 10101 10010 01101", "R": "11110 10001 10001 11110 10100 10010 10001",
	"S": "01111 10000 10000 01110 00001 00001 11110", "T": "11111 00100 00100 00100 00100 00100 00100", "U": "10001 10001 10001 10001 10001 10001 01110",
	"V": "10001 10001 10001 10001 10001 01010 00100", "W": "10001 10001 10001 10101 10101 11011 10001", "X": "10001 10001 01010 00100 01010 10001 10001",
	"Y": "10001 10001 01010 00100 00100 00100 00100", "Z": "11111 00001 00010 00100 01000 10000 11111",
	"0": "01110 10001 10011 10101 11001 10001 01110", "1": "010 110 010 010 010 010 111", "2": "01110 10001 00001 00110 01000 10000 11111", "3": "11110 00001 00001 01110 00001 00001 11110",
	"4": "10010 10010 10010 11111 00010 00010 00010", "5": "11111 10000 11110 00001 00001 10001 01110", "6": "01110 10000 11110 10001 10001 10001 01110", "7": "11111 00001 00010 00100 00100 00100 00100",
	"8": "01110 10001 10001 01110 10001 10001 01110", "9": "01110 10001 10001 01111 00001 00001 01110",
	" ": "000 000 000 000 000 000 000", "'": "1 1 0 0 0 0 0", "…": "00000 00000 00000 00000 00000 00000 10101", ".": "0 0 0 0 0 0 1", "!": "1 1 1 1 1 0 1", "-": "000 000 000 111 000 000 000", "×": "000 000 101 010 101 000 000",
}
const ACCENTS := {"É": ["E", "00010 00100"], "È": ["E", "01000 00100"], "Ê": ["E", "00100 01010"], "À": ["A", "01000 00100"], "Â": ["A", "00100 01010"], "Ç": ["C", ""]}

var texte := "": set = _texte
var bloc := 12.0: set = _bloc
var face := Color("f6e4c4")
var ombre := Color("3a160c")
var centre := true


func _texte(t: String) -> void:
	texte = t.to_upper().replace("’", "'")
	_mesure()


func _bloc(b: float) -> void:
	bloc = b
	_mesure()


func _mesure() -> void:
	custom_minimum_size = Vector2((_large() + 1) * bloc, 11.0 * bloc)
	queue_redraw()


func _large() -> float:
	var w := 0.0
	for c in texte:
		w += _lettre(c).get_slice(" ", 0).length() + 1.35
	return maxf(0, w - 0.95)


func _lettre(c: String) -> String:
	return L.get(ACCENTS[c][0] if ACCENTS.has(c) else c, L[" "])


func _draw() -> void:
	var x0 := (size.x - _large() * bloc) / 2.0 if centre else 0.0
	for passe in 2:
		var x := x0
		for c in texte:
			var lignes := _lettre(c).split(" ")
			var y := 2.5 * bloc
			if ACCENTS.has(c) and ACCENTS[c][1] != "":
				var a: PackedStringArray = ACCENTS[c][1].split(" ")
				for i in 2: _rangee(a[i], x, (i + 0.1) * bloc, passe, i)
			for i in 7: _rangee(lignes[i], x, y + i * bloc, passe, i + 2)
			x += (lignes[0].length() + 1.35) * bloc


func _rangee(r: String, x: float, y: float, passe: int, i: int) -> void:
	for j in r.length():
		if r[j] != "1": continue
		var p := Vector2(x + j * bloc, y)
		if passe == 0:            # contour et épaisseur
			draw_rect(Rect2(p - Vector2.ONE * bloc * 0.28, Vector2(bloc * 1.96, bloc * 2.0)), ombre)
		else:
			var h := fposmod(sin(p.x * 12.9 + i * 78.2) * 43758.5, 1.0)
			var c := face.darkened(0.03 * i + (0.16 if h > 0.85 else 0.05 * h))
			draw_rect(Rect2(p, Vector2(bloc * 1.4, bloc + 0.5)), c)
			draw_rect(Rect2(p, Vector2(bloc * 1.4, bloc * 0.18)), c.lightened(0.35))
