@tool
extends RefCounted
## Lit un .vox et en fait un ArrayMesh : faces visibles seulement, fusionnées en grands rectangles,
## avec l'ombre des creux calculée une fois pour toutes (dans l'alpha de la couleur).
## UV.x = lumineux, UV.y = métal. L'avant du modèle regarde -Z, le pivot est au centre, au sol.

const MATIERE := preload("res://rendu/voxel.tres")      # chargee une seule fois : la charger pendant un import bloque Godot
const FACES := [[0, 1], [0, -1], [1, 1], [1, -1], [2, 1], [2, -1]]


static func lit(b: PackedByteArray) -> Dictionary:
	if b.size() < 20 or b.slice(0, 4).get_string_from_ascii() != "VOX ":
		return {}
	var d := {"taille": Vector3i.ZERO, "vox": PackedByteArray(), "pal": PackedColorArray(), "lum": {}, "met": {}}
	var p := 20
	while p < b.size():
		var id := b.slice(p, p + 4).get_string_from_ascii()
		var n := b.decode_s32(p + 4)
		var m := b.decode_s32(p + 8)
		var q := p + 12
		match id:
			"SIZE":
				if d.taille == Vector3i.ZERO:
					d.taille = Vector3i(b.decode_s32(q), b.decode_s32(q + 4), b.decode_s32(q + 8))
			"XYZI":
				if d.vox.is_empty():
					d.vox = b.slice(q + 4, q + n)
			"RGBA":
				for i in 256:
					d.pal.append(Color8(b[q + i * 4], b[q + i * 4 + 1], b[q + i * 4 + 2]))
			"MATL":
				var dico := _dico(b, q + 4)
				var i := b.decode_s32(q)
				if dico.get("_type", "") == "_emit":
					d.lum[i] = float(dico.get("_emit", "1"))
				elif dico.get("_type", "") == "_metal":
					d.met[i] = float(dico.get("_metal", dico.get("_weight", "0.5")))
		p = q + n + m
	return d


static func _dico(b: PackedByteArray, p: int) -> Dictionary:
	var d := {}
	var n := b.decode_s32(p)
	p += 4
	for i in n:
		var mots: Array[String] = []
		for k in 2:
			var l := b.decode_s32(p)
			mots.append(b.slice(p + 4, p + 4 + l).get_string_from_utf8())
			p += 4 + l
		d[mots[0]] = mots[1]
	return d


static func construit(octets: PackedByteArray, ech: float) -> ArrayMesh:
	return maille(lit(octets), ech)


## d : ce que rend lit(), ou un assemblage de l'atelier.
static func maille(d: Dictionary, ech: float) -> ArrayMesh:
	if d.is_empty() or d.vox.is_empty():
		return null
	var pal: PackedColorArray = d.pal
	if pal.is_empty():
		pal.resize(256)
		pal.fill(Color.WHITE)
	# grille avec une marge vide d'un voxel tout autour
	var t: Vector3i = d.taille
	var nx := t.x + 2
	var nxy := nx * (t.y + 2)
	var pas := [1, nx, nxy]
	var dim := [t.x, t.y, t.z]
	var g := PackedByteArray()
	g.resize(nxy * (t.z + 2))
	var vox: PackedByteArray = d.vox
	for i in range(0, vox.size(), 4):
		g[vox[i] + 1 + (vox[i + 1] + 1) * nx + (vox[i + 2] + 1) * nxy] = vox[i + 3]

	var som := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	var uvs := PackedVector2Array()
	var ind := PackedInt32Array()
	for f in FACES:
		var ax: int = f[0]
		var sens: int = f[1]
		var u := (ax + 1) % 3
		var v := (ax + 2) % 3
		var du: int = pas[u]
		var dv: int = pas[v]
		var dn: int = pas[ax] * sens
		var U: int = dim[u]
		# faces visibles, rangées par tranche : case -> couleur et ombre des quatre coins
		var tranches := {}
		for i in range(0, vox.size(), 4):
			var c := vox[i] + 1 + (vox[i + 1] + 1) * nx + (vox[i + 2] + 1) * nxy + dn
			if g[c]:
				continue
			var a := 1 if g[c - du] else 0
			var b := 1 if g[c + du] else 0
			var e := 1 if g[c - dv] else 0
			var h := 1 if g[c + dv] else 0
			var o0 := 3 if a and e else a + e + (1 if g[c - du - dv] else 0)
			var o1 := 3 if b and e else b + e + (1 if g[c + du - dv] else 0)
			var o2 := 3 if b and h else b + h + (1 if g[c + du + dv] else 0)
			var o3 := 3 if a and h else a + h + (1 if g[c - du + dv] else 0)
			var s := vox[i + ax]
			if not tranches.has(s):
				tranches[s] = {}
			tranches[s][vox[i + u] + vox[i + v] * U] = vox[i + 3] | o0 << 8 | o1 << 10 | o2 << 12 | o3 << 14
		var normale := _axes(ax, sens)
		for s in tranches:
			var m: Dictionary = tranches[s]
			var cles := m.keys()
			cles.sort()
			for k in cles:
				if not m.has(k):
					continue
				var val: int = m[k]
				var o := val >> 8
				var l := 1
				var w := 1
				if o == 0 or o == 0x55 or o == 0xAA or o == 0xFF:        # ombre uniforme : on peut fusionner
					while (k % U) + l < U and m.get(k + l, -1) == val:
						l += 1
					var ok := true
					while ok:
						for q in l:
							if m.get(k + q + w * U, -1) != val:
								ok = false
								break
						if ok:
							w += 1
				for j in w:
					for q in l:
						m.erase(k + q + j * U)
				var base := [0.0, 0.0, 0.0]
				base[ax] = float(s + (1 if sens > 0 else 0))
				var i0 := som.size()
				var idx := val & 255
				var teinte := pal[idx - 1]
				var uv := Vector2(d.lum.get(idx, 0.0), d.met.get(idx, 0.0))
				for q in 4:
					var pt := base.duplicate()
					pt[u] = float(k % U + (l if q == 1 or q == 2 else 0))
					pt[v] = float(k / U + (w if q >= 2 else 0))
					som.append(Vector3(t.x * 0.5 - pt[0], pt[2], pt[1] - t.y * 0.5) * ech)
					nor.append(normale)
					uvs.append(uv)
					col.append(Color(teinte, 1.0 - (o >> (q * 2) & 3) / 3.0))
				# diagonale choisie pour que l'ombre des coins reste régulière
				var o02 := (o & 3) + (o >> 4 & 3)
				var o13 := (o >> 2 & 3) + (o >> 6 & 3)
				var tri := [0, 1, 2, 0, 2, 3] if o02 <= o13 else [1, 2, 3, 1, 3, 0]
				if sens > 0:
					tri.reverse()
				for q in tri:
					ind.append(i0 + q)
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = som
	tab[Mesh.ARRAY_NORMAL] = nor
	tab[Mesh.ARRAY_COLOR] = col
	tab[Mesh.ARRAY_TEX_UV] = uvs
	tab[Mesh.ARRAY_INDEX] = ind
	var r := ArrayMesh.new()
	r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	r.surface_set_material(0, MATIERE)
	return r


static func _axes(ax: int, sens: int) -> Vector3:
	return [Vector3(-sens, 0, 0), Vector3(0, 0, sens), Vector3(0, sens, 0)][ax]
