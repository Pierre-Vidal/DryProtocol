extends SceneTree
## Refait tous les modèles à partir des briques, sans ouvrir l'éditeur :
##   godot --headless --path godot --script res://atelier/assembler.gd        (ajouter  -- force  pour écraser aussi les modèles retouchés à la main)


func _init() -> void:
	var f = load("res://atelier/fabrique.gd").new()
	var force := OS.get_cmdline_user_args().has("force")
	var bilan := {}
	var t := Time.get_ticks_msec()
	for n: String in f.rec:
		var r: String = f.fabrique(n, force)
		bilan[r] = bilan.get(r, 0) + 1
		if r in ["retouche", "vide", "erreur"]:
			print("  ", r, " : ", n)
	f.ecrit_journal()
	print("Modeles : ", bilan, " en ", Time.get_ticks_msec() - t, " ms")
	quit(1 if bilan.has("erreur") else 0)
