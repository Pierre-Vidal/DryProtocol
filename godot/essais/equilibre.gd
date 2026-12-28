extends SceneTree
## Même robot et mêmes convois que la version web, pour comparer l'équilibrage.
##   godot --headless --path godot --script res://essais/equilibre.gd -- gat1+fla1 3

func _init() -> void:
	var o := OS.get_cmdline_user_args()
	var nb := int(o[1])
	for q in [["", o[0]]]:
		var k := 0.0
		var lv := 0.0
		var tb := 0.0
		for g in nb:
			var P := Partie.new("jeu")
			for c in q[1].split("+"): P.ajoute(c.substr(0, 3), int(c.substr(3)), true)
			P.vue_r = 900
			var t0 := -1.0
			var tm := -1.0
			while P.t < 300 and P.mode == "jeu":
				P.attente = 0
				P.coffre = 0
				var f := 1.0 if fmod(P.t, 24.0) < 3.0 else 0.25 if fmod(P.t, 7.0) < 4.0 else -0.3
				P.cmd_tourne = signf(f) if (int(P.t * 20) % 4) < absf(f) * 4 else 0.0
				P.cmd_nitro = fmod(P.t, 9.0) < 1.5
				P.cab.hp = P.cab.maxi
				P.maj(1.0 / 30.0)
				if not P.boss.is_empty() and t0 < 0: t0 = P.t
				if P.gagne and tm < 0: tm = P.t
			k += P.kills
			lv += P.lvl
			tb += 99.0 if tm < 0 else tm - t0
			P.libere()
		print("%s epaves %.1f niveau %.1f boss tue en %.1f s" % [q[1], k / nb, lv / nb, tb / nb])
	quit()
