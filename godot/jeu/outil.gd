@tool
class_name Outil
extends RefCounted
## Petites fonctions de maths partagées.


static func ecart(a: float, b: float) -> float:
	return wrapf(b - a, -PI, PI)


static func tourne(a: float, b: float, m: float) -> float:
	return a + clampf(wrapf(b - a, -PI, PI), -m, m)


static func cap(a: float) -> Vector2:
	return Vector2(cos(a), sin(a))


static func hasard(v: float) -> Vector2:
	return Vector2(randf_range(-v, v), randf_range(-v, v))


static func duree(t: float) -> String:
	return "%d:%02d" % [int(t) / 60, int(t) % 60]


static func dans_poly(p: PackedVector2Array, q: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(q, p)
