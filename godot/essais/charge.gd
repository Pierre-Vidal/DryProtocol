extends SceneTree
## Mesure ce que coûte la foule, sans affichage : combien de millisecondes par pas, et quelle partie du jeu les prend.
##   godot --headless --path godot --script res://essais/charge.gd -- [foule=70] [cycle=2] [graine=3]

func _init() -> void:
	var o := {"foule": "70", "cycle": "2", "graine": "3"}
	for a in OS.get_cmdline_user_args():
		var q := a.split("=")
		o[q[0]] = q[1] if q.size() > 1 else "1"
	seed(int(o.graine))
	var P := Partie.new("jeu", false, true, false, int(o.graine))
	for id in ["gat", "fla", "can", "tes", "roq", "gaz", "aci", "dro"]: P.ajoute(id, 5, true)
	P.cycle = int(o.cycle)
	P.t = 200.0
	P.hostiles.boss_t = 9999.0
	P.hostiles.vague = 9999.0
	P.choix_a_faire.connect(func():
		P.attente = 0
		P.coffre = 0)
	P.cab.p += Vector2(0, 900)
	var robot = load("res://essais/robot.gd")
	var R := {"but": []}
	var t := []
	var vus := 0
	for i in 900:
		robot.suit(P, R)
		P.cab.hp = P.cab.maxi
		while P.ens.size() < int(o.foule): P.hostiles.cree(["moto", "moto", "jeep", "kami", "brute", "mort"].pick_random(), P.hostiles.bord(0.5)).hp *= 4.0
		var u := Time.get_ticks_usec()
		P.maj(1.0 / 60.0)
		t.append((Time.get_ticks_usec() - u) / 1000.0)
		vus += P.ens.size()
	t = t.slice(60)
	var s: float = t.reduce(func(a, b): return a + b, 0.0) / t.size()
	t.sort()
	print("%d ennemis : %.2f ms par pas, 1 pas sur 20 au-dessus de %.1f ms, pire %.1f ms" % [vus / 900, s, t[int(t.size() * 0.95)], t[-1]])
	for q in [["ennemis", func(): P.hostiles.maj(0.0001)], ["projectiles", func(): P.armes.projectiles(0.0001)], ["éléments", func(): P.elem.maj(0.0001)], ["dangers", func(): P._dangers(0.0001)], ["particules", func(): P._particules(0.0001)], ["file et armes", func(): P._file(0.0001, 0.0001)], ["séparation", func(): P.hostiles._separe()], ["chemin", func(): P.hostiles.chemin.maj(P.cab.p)], ["poussières", func(): P._poussieres(0.0001)]]:
		var u := Time.get_ticks_usec()
		for i in 60: q[1].call()
		print("   %-14s %.2f ms" % [q[0], (Time.get_ticks_usec() - u) / 60000.0])
	print("   particules %d, débris %d, balles %d" % [P.part.size(), P.deb.size(), P.bal.size()])
	P.libere()
	quit()
