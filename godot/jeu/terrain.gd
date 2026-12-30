@tool
class_name Terrain
extends RefCounted
## Le désert du mode principal : plat le plus souvent, avec quelques bosses et quelques creux, et une route sans fin.
## La simulation reste à plat. Le relief sert à l'affichage, et les falaises (mode aventure) arrêtent les véhicules.

const BLOC := 12.0             # côté d'un bloc de sol
const MARCHE := 6.0            # hauteur d'une marche

var murs := false              # y a-t-il des falaises ?
var graine := 0
var bosses := FastNoiseLite.new()


func _init(g := 0) -> void:
	graine = g
	bosses.seed = g
	bosses.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	bosses.frequency = 0.0011
	bosses.fractal_octaves = 2
	bosses.fractal_gain = 0.35


static func route_y(x: float) -> float:
	return 420.0 * sin(x / 1300.0) + 160.0 * sin(x / 470.0)


## Bosse ou creux à cet endroit, en voxels. Zéro sur les grandes zones plates.
func bosse(x: float, y: float) -> float:
	var n := bosses.get_noise_2d(x, y)
	if n > 0.40:
		return minf(24.0, (n - 0.40) * 110.0)
	if n < -0.44:
		return maxf(-18.0, (n + 0.44) * 90.0)
	return 0.0


## x : hauteur, y : sorte de sol (0 sable, jusqu'à 1 goudron, 1.4 bande peinte, 2 roche).
func sol(x: float, y: float) -> Vector2:
	var r := route_y(x)
	var d := absf(y - r)
	if d > 260.0:
		return Vector2(bosse(x, y), 0)
	return Vector2(lerpf(bosse(x, r) * 0.6, bosse(x, y), smoothstep(80.0, 260.0, d)), 0)


## La même hauteur, arrondie à la marche, comme on la voit.
func marche(p: Vector2) -> float:
	return snappedf(sol((floorf(p.x / BLOC) + 0.5) * BLOC, (floorf(p.y / BLOC) + 0.5) * BLOC).x, MARCHE)


## 0 en terrain libre, 1 au coeur d'une falaise.
func falaise(_x: float, _y: float) -> float:
	return 0.0


## Prépare ce qu'il faut pour cette zone, avant de la calculer dans un autre fil.
func prepare(_zone: Rect2) -> void:
	pass


## Peut-on déjà interroger cet endroit sans rien calculer de long ?
func pret(_p: Vector2) -> bool:
	return true


## Distance à la route ou à la piste, pour ne rien poser dessus.
func ecart_route(p: Vector2) -> float:
	return absf(p.y - route_y(p.x))


## Sort un véhicule d'une falaise. Rend la direction de la paroi, ou zéro si rien ne gêne.
func repousse(e: Engin) -> Vector2:
	if not murs or falaise(e.p.x, e.p.y) < 0.06:
		return Vector2.ZERO
	var n := Vector2.ZERO
	for i in 12:
		var p := e.p
		if falaise(p.x, p.y) < 0.06: break
		var g := Vector2(falaise(p.x - 14, p.y) - falaise(p.x + 14, p.y), falaise(p.x, p.y - 14) - falaise(p.x, p.y + 14))
		if g.length_squared() < 0.000001:
			g = -e.dir() if n == Vector2.ZERO else n
		n = g.normalized()
		e.p += n * 5.0
	return n
