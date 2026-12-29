class_name Lot
extends MultiMeshInstance3D
## Beaucoup de copies d'un même maillage, dessinées d'un coup. On repart de zéro à chaque image.

var n := 0
var cap := 0


static func neuf(parent: Node, mesh: Mesh, capacite: int, matiere: Material = null, couleurs := false, ombres := false) -> Lot:
	var l := Lot.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = couleurs
	mm.use_custom_data = couleurs
	mm.mesh = mesh
	mm.instance_count = capacite
	mm.visible_instance_count = 0
	l.multimesh = mm
	l.cap = capacite
	if matiere:
		l.material_override = matiere
	l.cast_shadow = SHADOW_CASTING_SETTING_ON if ombres else SHADOW_CASTING_SETTING_OFF
	parent.add_child(l)
	return l


func pose(t: Transform3D) -> void:
	if n < cap:
		multimesh.set_instance_transform(n, t)
		n += 1


func peint(t: Transform3D, c: Color, k: Color) -> void:
	if n < cap:
		multimesh.set_instance_transform(n, t)
		multimesh.set_instance_color(n, c)
		multimesh.set_instance_custom_data(n, k)
		n += 1


## Fin de l'image : on montre ce qui a été posé, autour de la caméra.
func montre(centre: Vector3) -> void:
	multimesh.visible_instance_count = n
	custom_aabb = AABB(centre - Vector3(115, 14, 115), Vector3(230, 46, 230))
	n = 0
