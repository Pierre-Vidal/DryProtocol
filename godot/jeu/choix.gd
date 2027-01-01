class_name Choix
extends RefCounted
## Tirage des cartes d'amélioration. Une carte : rar, mod (modèle affiché), lv, tag, nom, tx, f (effet).

const RARETE := [["Commun", 1.0], ["Rare", 1.6], ["Épique", 2.4]]
# id, nom, texte (chaque %d reçoit base x rareté), bases
const GLOBAUX := {
	"v8": ["Moteur V8", "Vitesse +%d %% et direction +%d %%.", [7, 8]],
	"bli": ["Tôles soudées", "Cabine +%d PV, remorques +%d %% PV.", [25, 20]],
	"cad": ["Huile de guerre", "Toutes les armes tirent %d %% plus vite.", [10]],
	"deg": ["Poudre noire", "Tous les dégâts +%d %%.", [12]],
	"por": ["Longue-vue", "Portée des armes +%d %%.", [12]],
	"buf": ["Pare-buffle", "Percuter fait +%d %% de dégâts, et te blesse moins.", [50]],
	"nit": ["Bonbonnes de boost", "Réserve et recharge du boost +%d %%.", [30]],
	"cri": ["Œil de tireur", "Chance de coup critique +%d %% (dégâts ×2,5).", [6]],
	"las": ["Lasso de poussière", "Encerclement : dégâts +%d %%, trace +%d %%.", [40, 20]],
	"pou": ["Poussière acide", "Ta traînée ronge et ralentit (%d dégâts/s).", [9]],
	"gun": ["Canon de toit", "La mitrailleuse de cabine fait +%d %% de dégâts.", [55]],
}


static func _applique(P: Partie, id: String, k: float) -> void:
	var m := P.m
	match id:
		"v8":
			m.spd += 0.07 * k
			m.turn += 0.08 * k
		"bli":
			var g := roundf(25 * k)
			P.cab.maxi += g
			P.cab.hp += g
			m.hpr += 0.2 * k
			for r in P.rem:
				r.hp += 60 * m.hpr - r.maxi
				r.maxi = 60 * m.hpr
		"cad": m.rate += 0.1 * k
		"deg": m.dmg += 0.12 * k
		"por": m.range += 0.12 * k
		"buf":
			m.ram += 0.5 * k
			m.ramRes = minf(0.8, m.ramRes + 0.15 * k)
		"nit": m.nitro += 0.3 * k
		"cri": m.crit += 0.06 * k
		"las":
			m.loop += 0.4 * k
			m.loopL += 0.2 * k
		"pou": m.dust += 9 * k
		"gun": m.gun += 0.55 * k


static func carte_remorque(P: Partie, id: String, lv := 1) -> Dictionary:
	var R: Dictionary = Reglages.REM[id]
	return {"rar": 0, "mod": id, "lv": lv, "tag": "Nouvelle remorque, " + ("arme" if R.has("arme") else "soutien"), "nom": R.nom, "tx": R.niv[0].t, "f": func(): P.ajoute(id, lv)}


## Les remorques qu'on peut trouver. En aventure, certaines sont chez les gens : il faut d'abord finir leur mission. Le lance-missiles attend le navire militaire.
## Et l'XP y vient toute seule : la grue magnétique ne sert à rien.
static func remorques(P: Partie) -> Array:
	return Reglages.REM.keys().filter(func(i): return not P.aventure or (not i in ["aim", "roq"] and (P.acquis.has(i) or not Lieux.TOUS.has(i))))


## Les armes possibles pour commencer.
static func departs(P: Partie) -> Array:
	return remorques(P).filter(func(i): return Reglages.REM[i].has("arme"))


static func _ameliore(P: Partie, i: int) -> Dictionary:
	var r := P.rem[i]
	var R: Dictionary = Reglages.REM[r.id]
	return {"rar": 2 if r.lv == 4 else 1 if r.lv >= 2 else 0, "mod": r.id, "lv": r.lv + 1, "tag": "Remorque %d, niveau %d → %d" % [i + 1, r.lv, r.lv + 1], "nom": R.nom, "tx": R.niv[r.lv].t, "f": func():
		r.lv += 1
		r.ko = 0.0
		r.hp = r.maxi
		P.bilan()
		P.anneau(r.p, 10, 80, 0.6)}


static func propose(P: Partie) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var vu := {}
	var n := P.rem.size()
	if P.depart:
		var l := departs(P)
		if P.aventure:                     # dans le désert : trois armes au hasard, parmi celles qu'on connaît
			l.shuffle()
			l = l.slice(0, 3)
		for id in l: out.append(carte_remorque(P, id, P.m.lv))
		return out
	var mini_rar := 1 if P.coffre and not P.attente else 0
	# une remorque déjà avancée revient plus souvent, pour qu'on puisse la finir
	var tire := func() -> int:
		var poids := {}
		for i in n:
			if P.rem[i].lv < 5 and not P.rem[i].special and not vu.has("u%d" % i):
				poids[i] = [0.0, 1.0, 1.7, 2.6, 3.8][P.rem[i].lv]
		if poids.is_empty(): return -1
		var q: float = randf() * poids.values().reduce(func(a, b): return a + b, 0.0)
		for i in poids:
			q -= poids[i]
			if q <= 0.0: return i
		return poids.keys()[0]
	var sur: int = tire.call()
	if sur >= 0:
		vu["u%d" % sur] = true
		out.append(_ameliore(P, sur))
	if n < 5:
		var l := remorques(P).filter(func(i): return not P.rem.any(func(r): return r.id == i))
		if not l.is_empty():
			var id: String = l.pick_random()
			vu["n" + id] = true
			out.append(carte_remorque(P, id))
	for garde in 200:
		if out.size() >= 3: break
		match Ennemis._tire({"new": (11.0 if n < 4 else 7.0) if n < Reglages.MAXREM else 0.0, "up": 3 + n * 1.2 if P.rem.any(func(r): return r.lv < 5 and not r.special) else 0.0, "glo": 5.0}):
			"new":
				var id: String = remorques(P).pick_random()
				var deja := P.rem.filter(func(r): return r.id == id).size()
				if vu.has("n" + id) or (deja and randf() < 0.55) or (not Reglages.REM[id].has("arme") and deja >= 2): continue
				vu["n" + id] = true
				out.append(carte_remorque(P, id))
			"up":
				var i: int = tire.call()
				if i >= 0:
					vu["u%d" % i] = true
					out.append(_ameliore(P, i))
			"glo":
				if P.cab.hp < P.cab.maxi * 0.5 and not vu.has("rep") and randf() < 0.5:
					vu["rep"] = true
					out.append({"rar": 0, "mod": "i_rep", "lv": 0, "tag": "Réparation", "nom": "Rafistolage", "tx": "Rend 50 % des PV de la cabine, tout de suite.", "f": func(): P.cab.hp = minf(P.cab.maxi, P.cab.hp + P.cab.maxi * 0.5)})
					continue
				var id: String = GLOBAUX.keys().pick_random()
				if vu.has(id): continue
				vu[id] = true
				var u := randf() - P.lvl * 0.008
				var rar := maxi(mini_rar, 2 if u < 0.1 else 1 if u < 0.36 else 0)
				var k: float = RARETE[rar][1]
				var g: Array = GLOBAUX[id]
				out.append({"rar": rar, "mod": "i_" + id, "lv": 0, "tag": "Tout le convoi, " + RARETE[rar][0].to_lower(), "nom": g[0], "tx": g[1] % g[2].map(func(b): return roundi(b * k)), "f": func(): _applique(P, id, k)})
	out.shuffle()
	return out
