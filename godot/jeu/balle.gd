class_name Balle
extends RefCounted
## Un projectile du convoi. k : b (balle), obus, roq, fla, azo, lame, glacon.

var k := "b"
var p := Vector2.ZERO
var v := Vector2.ZERO
var d := 0.0
var perce := 0
var r := 4.0
var vie := 1.0
var maxi := 1.0
var src := "gun"
var vus := {}
var z := 0.0                   # rayon d'explosion
var cer := 0                   # cercle de flammes
var sol := false
var feu := 0.0
var gel := 0.0
var nova := false
var fuit := 0.0
var c: Engin = null            # cible suivie
var fini := false
