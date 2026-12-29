@tool
extends RefCounted
## Briques + assemblages -> modèles.
## Une brique est un petit .vox (res://briques). Un assemblage (res://assemblages, .json) est une liste de pièces :
##   {"id", "brique", "pos": [côté, profondeur, hauteur], "axes", "taille", "miroir": false, "couleurs"}
## plus, au besoin : "parents" (il reprend toutes leurs pièces), "sans" (pièces des parents enlevées ici),
## "peinture" (couleur, liseré, finition ; vide = celle du parent), "sur" (modèle montré derrière, seulement dans l'atelier).
## pos = milieu de la pièce vue de dessus, et son dessous. Une pièce est recopiée de l'autre côté, sauf "miroir": false.
## La dernière pièce posée passe devant les autres. Un nom qui commence par _ ne donne pas de modèle.

const Maillage := preload("res://addons/vox/maillage.gd")
const BRIQUES := "res://briques/"
const RECETTES := "res://assemblages/"
const MODELES := "res://modeles/"
const JOURNAL := RECETTES + "empreintes.json"
const DROIT := [1, 2, 3]
const PEINTURES := ["couleur", "lisere", "finition"]          # ce que chaque modèle peut repeindre
const PEINTURE := ["#9a9086", "#e0b040", "#b9b2a6+met"]
const MAT := {"lum": 0.8, "met": 0.55, "ver": 0.8}

var fond: Array = []                                       # palette de départ (256 couleurs)
var communes: Array = []                                   # couleurs du jeu, de la case 255 à la case 1 (null : case vide)
var reperes := {}                                          # couleurs de brique que le modèle repeint -> [laquelle, nuance]
var rang := {}                                             # couleur -> case de la palette commune
var rec := {}
var journal := {}
var briques := {}                                          # nom -> {md5, date, taille, vox, noms (case -> couleur)}
var tournees := {}


func _init() -> void:
	var p: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(BRIQUES + "palette.json"))
	fond.resize(256)
	fond.fill(p.vide)
	communes = p.couleurs
	reperes = p.peintures
	for i in communes.size():
		if communes[i] and not rang.has(communes[i]):
			rang[communes[i]] = 255 - i
	charge()


# ---------------- fichiers ----------------
static func liste(dossier: String, ext: String, sous := "") -> PackedStringArray:
	var r := PackedStringArray()
	for d in DirAccess.get_directories_at(dossier + sous):
		r.append_array(liste(dossier, ext, sous + d + "/"))
	if sous != "":
		for f in DirAccess.get_files_at(dossier + sous):
			if f.get_extension().to_lower() == ext:
				r.append(sous + f.get_basename())
	r.sort()
	return r


func charge() -> void:
	rec = {}
	for n in liste(RECETTES, "json"):
		var r: Variant = JSON.parse_string(FileAccess.get_file_as_string(RECETTES + n + ".json"))
		if r is Dictionary and r.has("pieces"):
			rec[n] = _propre(r)
		else:
			push_error("Assemblage illisible : " + n)
	var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(JOURNAL)) if FileAccess.file_exists(JOURNAL) else {}
	journal = j if j is Dictionary else {}


## JSON ne connaît que les nombres à virgule : on remet des entiers.
static func _propre(r: Dictionary) -> Dictionary:
	for p: Dictionary in r.pieces:
		p.id = int(p.id)
		p.pos = p.pos.map(func(v: float) -> int: return int(v))
		if p.has("axes"):
			p.axes = p.axes.map(func(v: float) -> int: return int(v))
	if r.has("sans"):
		r.sans = r.sans.map(func(v: float) -> int: return int(v))
	return r


static func texte(r: Dictionary) -> String:
	var l := PackedStringArray()
	for k in ["titre", "libre", "parents", "sur", "peinture", "sans"]:
		if r.has(k) and not (r[k] is Array and r[k].is_empty()):
			l.append("\t\"%s\": %s,\n" % [k, _ligne(r[k])])
	var p := PackedStringArray()
	for q: Dictionary in r.pieces:
		p.append("\t\t" + _ligne(q))
	return "{\n" + "".join(l) + "\t\"pieces\": [\n" + ",\n".join(p) + "\n\t]\n}\n"


static func _ligne(v: Variant) -> String:
	return JSON.stringify(v, "", false).replace("\":", "\": ").replace(",", ", ")


func enregistre(nom: String) -> bool:
	DirAccess.make_dir_recursive_absolute((RECETTES + nom).get_base_dir())
	return _ecrit(RECETTES + nom + ".json", texte(rec[nom]).to_utf8_buffer())


static func _ecrit(chemin: String, octets: PackedByteArray) -> bool:
	var f := FileAccess.open(chemin, FileAccess.WRITE)
	if f == null:
		push_error("Impossible d'écrire " + chemin)
		return false
	f.store_buffer(octets)
	f.close()
	return true


# ---------------- arbre des modèles ----------------
## Toutes les pièces d'un modèle, celles des parents d'abord : [{p: pièce, origine: nom}]
func pieces(nom: String, prof := 0) -> Array:
	var out := []
	if not rec.has(nom) or prof > 12:
		return out
	var r: Dictionary = rec[nom]
	for q: String in r.get("parents", []):
		out.append_array(pieces(q, prof + 1))
	var sans: Array = r.get("sans", [])
	if not sans.is_empty():
		out = out.filter(func(e: Dictionary) -> bool: return not sans.has(e.p.id))
	for p: Dictionary in r.pieces:
		out.append({"p": p, "origine": nom})
	return out


## [couleur, liseré, finition] : ce que dit le modèle, sinon ses parents, sinon null (les briques gardent leurs couleurs).
func peinture(nom: String, prof := 0) -> Array:
	var r: Dictionary = rec.get(nom, {})
	var c := [null, null, null]
	var ici: Array = r.get("peinture", [])
	for i in ici.size():
		c[i] = ici[i]
	for q: String in r.get("parents", []) if prof < 12 else []:
		var d := peinture(q, prof + 1)
		for i in 3:
			if c[i] == null:
				c[i] = d[i]
	return c


func descend(nom: String, de: String, prof := 0) -> bool:
	if nom == de:
		return true
	for q: String in rec.get(nom, {}).get("parents", []):
		if prof < 12 and descend(q, de, prof + 1):
			return true
	return false


static func est_modele(nom: String) -> bool:
	return not nom.get_file().begins_with("_")


## Modèles du jeu qui changent si on touche à cet assemblage.
func dependants(nom: String) -> Array:
	return rec.keys().filter(func(n: String) -> bool: return est_modele(n) and descend(n, nom))


func utilisateurs(brique: String) -> Array:
	return rec.keys().filter(func(n: String) -> bool:
		return est_modele(n) and pieces(n).any(func(e: Dictionary) -> bool: return e.p.brique == brique))


func manquantes(nom: String) -> Array:
	var r := []
	for e: Dictionary in pieces(nom):
		if brique(e.p.brique).md5 == "" and not r.has(e.p.brique):
			r.append(e.p.brique)
	return r


func numero_libre() -> int:
	var m := 0
	for r: Dictionary in rec.values():
		for p: Dictionary in r.pieces:
			m = maxi(m, p.id)
		for i: int in r.get("sans", []):
			m = maxi(m, i)
	return m + 1


# ---------------- briques ----------------
func brique(nom: String) -> Dictionary:
	if briques.has(nom):
		return briques[nom]
	var chemin := BRIQUES + nom + ".vox"
	var b := {"md5": "", "date": 0, "taille": Vector3i.ZERO, "vox": PackedByteArray(), "noms": {}}
	if FileAccess.file_exists(chemin):
		var o := FileAccess.get_file_as_bytes(chemin)
		b.md5 = FileAccess.get_md5(chemin)
		b.date = FileAccess.get_modified_time(chemin)
		var d := Maillage.lit(o)
		if not d.is_empty():
			b.taille = d.taille
			b.vox = d.vox
			for i in range(3, d.vox.size(), 4):
				var c: int = d.vox[i]
				if not b.noms.has(c):
					b.noms[c] = _nom_couleur(d, c)
	briques[nom] = b
	return b


func oublie(nom: String) -> void:
	briques.erase(nom)
	for k: String in tournees.keys():
		if k.begins_with(nom + "|"):
			tournees.erase(k)


static func _nom_couleur(d: Dictionary, c: int) -> String:
	var n := "#" + ((d.pal[c - 1] as Color).to_html(false) if d.pal.size() >= c else "ffffff")
	if d.lum.has(c):
		return n + _matiere("lum", d.lum[c])
	if d.met.has(c):
		return n + (_matiere("ver", d.met[c]) if absf(d.met[c] - 0.8) < 0.01 else _matiere("met", d.met[c]))
	return n


static func _matiere(m: String, v: float) -> String:
	return "+" + m + ("" if absf(v - MAT[m]) < 0.01 else ":%.2f" % v)


## Taille d'une brique agrandie : une largeur impaire reste impaire, pour que le milieu ne bouge pas.
static func agrandie(n: int, k: float) -> int:
	return maxi(2, 2 * int(n * k / 2 + 0.5)) if n % 2 == 0 else maxi(1, 2 * int((n * k - 1) / 2 + 0.5) + 1)


## Pour chaque case d'arrivée, la case de départ ; la même chose vue des deux bouts, pour garder la symétrie.
static func _echelle(n: int, m: int) -> PackedInt32Array:
	var r := PackedInt32Array()
	r.resize(m)
	for i in m:
		r[i] = int((i + 0.5) * n / m) if i < (m + 1) / 2 else n - 1 - int((m - 1 - i + 0.5) * n / m)
	return r


func _agrandit(b: Dictionary, k: float) -> Dictionary:
	var t: Vector3i = b.taille
	var n := Vector3i(agrandie(t.x, k), agrandie(t.y, k), agrandie(t.z, k) if t.z > 1 else maxi(1, int(k + 0.5)))
	var ex := _echelle(t.x, n.x)
	var ey := _echelle(t.y, n.y)
	var ez := _echelle(t.z, n.z)
	var g := PackedByteArray()
	g.resize(t.x * t.y * t.z)
	for i in range(0, b.vox.size(), 4):
		g[b.vox[i] + (b.vox[i + 1] + b.vox[i + 2] * t.y) * t.x] = b.vox[i + 3]
	var w := PackedByteArray()
	for z in n.z:
		for y in n.y:
			var d := (ey[y] + ez[z] * t.y) * t.x
			for x in n.x:
				if g[d + ex[x]]:
					w.append_array([x, y, z, g[d + ex[x]]])
	return {"taille": n, "vox": w, "noms": b.noms}


## La brique telle que la pièce la montre : tournée et agrandie.
func forme(p: Dictionary) -> Dictionary:
	return tournee(p.brique, p.get("axes", DROIT), p.get("taille", 1.0))


## Brique tournée : axes[k] dit quel axe d'origine (1, 2, 3) devient l'axe k, et le signe s'il est retourné.
func tournee(nom: String, axes: Array, ech := 1.0) -> Dictionary:
	var cle := "%s|%s|%.3f" % [nom, axes, ech]
	if tournees.has(cle):
		return tournees[cle]
	var b := brique(nom) if absf(ech - 1) < 0.001 else _agrandit(brique(nom), ech)
	var t: Vector3i = b.taille
	var nt := Vector3i(t[absi(axes[0]) - 1], t[absi(axes[1]) - 1], t[absi(axes[2]) - 1])
	var v: PackedByteArray = b.vox
	var w := v.duplicate()
	var bas := Vector3i(255, 255, 255)
	var haut := Vector3i.ZERO
	for k in 3:
		var a := absi(axes[k]) - 1
		var m := t[a] - 1
		var envers: bool = axes[k] < 0
		for i in range(0, v.size(), 4):
			var q := m - v[i + a] if envers else v[i + a]
			w[i + k] = q
			if q < bas[k]: bas[k] = q
			if q >= haut[k]: haut[k] = q + 1
	var r := {"taille": nt, "vox": w, "bas": bas, "haut": haut, "noms": b.noms}
	tournees[cle] = r
	return r


static func teinte(c: String, k: float) -> String:
	var h := c.get_slice("+", 0)
	var q := Color(h)
	var v := []
	for a: float in [q.r8, q.g8, q.b8]:
		v.append(roundi(clampf(a * k if k < 1 else a + (255 - a) * (k - 1), 0, 255)))
	return "#%02x%02x%02x" % v + c.substr(h.length())


## Couleur finale d'une couleur de brique, pour cette pièce et cette peinture.
func couleur(c: String, p: Dictionary, peint: Array) -> String:
	var refaites: Dictionary = p.get("couleurs", {})
	var q := cle(c)
	var i := PEINTURES.find(q)
	if i < 0:
		return refaites.get(c, c)
	var v: Variant = refaites.get(q, peint[i])
	if v == null:                                          # le modèle ne repeint pas : la brique garde sa couleur
		return c if reperes.has(c) else PEINTURE[i]
	return v if i > 0 else _voisine(teinte(v, reperes[c][1] if reperes.has(c) else 1.0))


## "couleur", "lisere" ou "finition" si le modèle repeint cette couleur de brique, sinon la couleur elle-même.
func cle(c: String) -> String:
	return PEINTURES[reperes[c][0]] if reperes.has(c) else c


## Une nuance presque identique existe déjà dans la palette du jeu : on la reprend.
func _voisine(c: String) -> String:
	if rang.has(c):
		return c
	var h := c.get_slice("+", 0)
	var q := Color(h)
	for d: String in rang:
		var e := d.get_slice("+", 0)
		if d.length() - e.length() == c.length() - h.length() and d.substr(e.length()) == c.substr(h.length()):
			var f := Color(e)
			if (f.r8 - q.r8) ** 2 + (f.g8 - q.g8) ** 2 + (f.b8 - q.b8) ** 2 < 169:
				return d
	return c


# ---------------- assemblage ----------------
## l : [{p, origine}]. Rend de quoi faire un maillage (taille, vox, pal, lum, met) ou un fichier,
## plus la grille "qui" : pour chaque case, le rang dans l (+ 1) de la pièce qu'on y voit.
func assemble(l: Array, peint: Array) -> Dictionary:
	# 1. taille du modèle : impaire, le pivot est au milieu de la case centrale
	var hx := 0
	var hy := 0
	var hz := 0
	var morceaux := []
	for i in l.size():
		var p: Dictionary = l[i].p
		var b := forme(p)
		if b.vox.is_empty():
			continue
		var o := origine(p, b.taille)
		hx = maxi(hx, maxi(-(o.x + b.bas.x), o.x + b.haut.x - 1))
		hy = maxi(hy, maxi(-(o.y + b.bas.y), o.y + b.haut.y - 1))
		hz = maxi(hz, o.z + b.haut.z)
		morceaux.append([i, p, b, o])
	hx = mini(hx, 127)
	hy = mini(hy, 127)
	hz = mini(hz, 256)
	# 2. couleurs : d'abord celles du jeu à leur place, puis les nouvelles dans les cases libres
	var case_ := {}
	var neuves := []
	for m: Array in morceaux:
		var t := {}
		for c: int in m[2].noms:
			var n := couleur(m[2].noms[c], m[1], peint)
			t[c] = n
			if not case_.has(n):
				if rang.has(n):
					case_[n] = rang[n]
				else:
					case_[n] = 0
					neuves.append(n)
		m.append(t)
	var prises := {}
	for n: String in case_:
		prises[case_[n]] = true
	var libre := 255
	for n: String in neuves:
		while libre > 0 and (prises.has(libre) or communes[255 - libre]):
			libre -= 1
		if libre == 0:                                     # plus de case vide : on prend celles du jeu non utilisées
			libre = 255
			while libre > 0 and prises.has(libre):
				libre -= 1
		case_[n] = maxi(libre, 1)
		prises[case_[n]] = true
	# 3. les voxels
	var nx := hx * 2 + 1
	var ny := hy * 2 + 1
	var nxy := nx * ny
	var g := PackedByteArray()
	var qui := PackedInt32Array()
	g.resize(nxy * hz)
	qui.resize(nxy * hz)
	for m: Array in morceaux:
		var num: int = m[0] + 1
		var o: Vector3i = m[3]
		var v: PackedByteArray = m[2].vox
		var miroir: bool = m[1].get("miroir", true)
		var conv := PackedByteArray()
		conv.resize(256)
		for c: int in m[4]:
			conv[c] = case_[m[4][c]]
		for i in range(0, v.size(), 4):
			var x := o.x + v[i] + hx
			var y := o.y + v[i + 1] + hy
			var z := o.z + v[i + 2]
			if z < 0 or z >= hz or x < 0 or x >= nx or y < 0 or y >= ny:
				continue
			var c := conv[v[i + 3]]
			var k := x + y * nx + z * nxy
			g[k] = c
			qui[k] = num
			if miroir:
				k += nx - 1 - 2 * x
				g[k] = c
				qui[k] = num
	var vox := PackedByteArray()
	var n := 0
	vox.resize(g.size() * 4)
	for x in nx:
		for y in ny:
			for k in range(x + y * nx, g.size(), nxy):
				if g[k]:
					vox[n] = x
					vox[n + 1] = y
					vox[n + 2] = k / nxy
					vox[n + 3] = g[k]
					n += 4
	vox.resize(n)
	var r := {"taille": Vector3i(nx, ny, hz), "vox": vox, "pal": PackedColorArray(), "lum": {}, "met": {}, "mat": {}, "qui": qui}
	for c: String in fond:
		r.pal.append(Color(c))
	for i in communes.size():
		if communes[i]:
			_teint(r, 255 - i, communes[i])
	for c: String in case_:
		_teint(r, case_[c], c)
	return r


## Coin (côté, profondeur, hauteur) d'une pièce. La case 0 est celle du milieu.
static func origine(p: Dictionary, t: Vector3i) -> Vector3i:
	return Vector3i(int(p.pos[0]) - t.x / 2, int(p.pos[1]) - t.y / 2, int(p.pos[2]))


func _teint(r: Dictionary, i: int, c: String) -> void:
	r.pal[i - 1] = Color(c.get_slice("+", 0))
	r.lum.erase(i)
	r.met.erase(i)
	r.mat.erase(i)
	if "+" in c:
		var m := c.get_slice("+", 1)
		var v := m.get_slice(":", 1).to_float() if ":" in m else float(MAT[m.get_slice(":", 0)])
		m = m.get_slice(":", 0)
		r.mat[i] = [m, v]
		if m == "lum":
			r.lum[i] = v
		else:
			r.met[i] = v


func modele(nom: String) -> Dictionary:
	return assemble(pieces(nom), peinture(nom))


# ---------------- écriture d'un .vox ----------------
static func octets_vox(r: Dictionary) -> PackedByteArray:
	var t := PackedInt32Array([r.taille.x, r.taille.y, r.taille.z]).to_byte_array()
	var corps := _bloc("SIZE", t)
	corps.append_array(_bloc("XYZI", PackedInt32Array([r.vox.size() / 4]).to_byte_array() + r.vox))
	var pal := PackedByteArray()
	for i in 256:
		var c: Color = r.pal[i]
		pal.append_array([c.r8, c.g8, c.b8, 0 if i == 255 else 255])
	corps.append_array(_bloc("RGBA", pal))
	var cases: Array = r.mat.keys()
	cases.sort()
	cases.reverse()
	for i: int in cases:
		var m: String = r.mat[i][0]
		var v: String = "%.2f" % r.mat[i][1]
		var d := {"_type": "_emit", "_weight": v, "_emit": v, "_flux": "2", "_ldr": "0"} if m == "lum" else \
			{"_type": "_metal", "_weight": v, "_metal": v, "_rough": "0.08" if m == "ver" else "0.35", "_spec": "0.5", "_ior": "0.3"}
		var o := PackedInt32Array([i, d.size()]).to_byte_array()
		for k: String in d:
			for s: String in [k, d[k]]:
				o.append_array(PackedInt32Array([s.length()]).to_byte_array())
				o.append_array(s.to_ascii_buffer())
		corps.append_array(_bloc("MATL", o))
	var f := "VOX ".to_ascii_buffer()
	f.append_array(PackedInt32Array([150]).to_byte_array())
	f.append_array("MAIN".to_ascii_buffer())
	f.append_array(PackedInt32Array([0, corps.size()]).to_byte_array())
	f.append_array(corps)
	return f


static func _bloc(id: String, d: PackedByteArray) -> PackedByteArray:
	var b := id.to_ascii_buffer()
	b.append_array(PackedInt32Array([d.size(), 0]).to_byte_array())
	b.append_array(d)
	return b


# ---------------- mise à jour des modèles du jeu ----------------
## Résumé de tout ce qui fait un modèle : s'il n'a pas bougé, rien à refaire.
func signature(nom: String) -> String:
	var l := PackedStringArray([str(peinture(nom))])
	for e: Dictionary in pieces(nom):
		var p: Dictionary = e.p
		l.append("%s %s %s %s %.3f %s %s" % [p.brique, brique(p.brique).md5, p.pos, p.get("axes", DROIT), p.get("taille", 1.0), p.get("miroir", true), p.get("couleurs", {})])
	return "\n".join(l).md5_text()


## "ok" : écrit ; "pareil" : déjà à jour ; "retouche" : le modèle final a été modifié à la main, on n'y touche pas ;
## "vide" : aucune pièce ; "manque" : le fichier d'une brique a disparu, on garde l'ancien modèle ; "erreur".
func fabrique(nom: String, force := false) -> String:
	if not est_modele(nom):
		return "pareil"
	var f := MODELES + nom + ".vox"
	var j: Array = journal.get(nom, [])
	var la := FileAccess.file_exists(f)
	var s := signature(nom)
	if manquantes(nom).size():
		return "manque"
	if la and not force:
		if j.is_empty() or FileAccess.get_md5(f) != j[1]:
			return "retouche"
		if j[0] == s:
			return "pareil"
	var r := modele(nom)
	if r.vox.is_empty():
		return "vide"
	DirAccess.make_dir_recursive_absolute(f.get_base_dir())
	if not _ecrit(f, octets_vox(r)):
		return "erreur"
	journal[nom] = [s, FileAccess.get_md5(f)]
	return "ok"


func ecrit_journal() -> void:
	var l := PackedStringArray()
	var k := journal.keys()
	k.sort()
	for n: String in k:
		if rec.has(n):
			l.append("\"%s\": %s" % [n, JSON.stringify(journal[n])])
	var t := ("{\n" + ",\n".join(l) + "\n}\n").to_utf8_buffer()
	if not FileAccess.file_exists(JOURNAL) or FileAccess.get_file_as_bytes(JOURNAL) != t:
		_ecrit(JOURNAL, t)
