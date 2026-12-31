@tool
class_name Objet
extends RefCounted
## Un élément du décor. dur : 0 = s'écrase sans gêner, 1 = se casse, 2 = solide.

var id := ""
var p := Vector2.ZERO
var a := 0.0
var t := 1.0                 # taille : 2 = deux fois plus grand
var r := 0.0
var dur := 0
var bar := false
var barre := ""              # hub : la barrière de planches dont il fait partie
var mort := false
var meche := -1.0
var choc := 0.0
