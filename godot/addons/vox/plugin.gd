@tool
extends EditorPlugin
## L'import des .vox, et l'onglet « Atelier » (en haut de l'éditeur, à côté de 2D, 3D et Script) : les modèles et la carte du hub.

var importeur: EditorImportPlugin
var atelier: Control
var hub: Control
var onglets: TabContainer
var a_importer: Array[String] = []
var en_import := false


func _enter_tree() -> void:
	importeur = preload("importeur.gd").new()
	add_import_plugin(importeur)
	atelier = preload("res://atelier/atelier.gd").new()
	atelier.fichiers_ecrits.connect(_recharge)
	hub = preload("res://atelier/editeur_hub.gd").new()
	hub.essaie.connect(func() -> void: get_editor_interface().play_custom_scene("res://atelier/essai_hub.tscn"))
	onglets = TabContainer.new()
	onglets.size_flags_vertical = Control.SIZE_EXPAND_FILL
	onglets.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	onglets.set_anchors_preset(Control.PRESET_FULL_RECT)
	onglets.hide()
	get_editor_interface().get_editor_main_screen().add_child(onglets)
	onglets.add_child(atelier)
	onglets.add_child(hub)
	onglets.set_tab_title(0, "Modèles")
	onglets.set_tab_title(1, "Carte du hub")


func _exit_tree() -> void:
	remove_import_plugin(importeur)
	importeur = null
	if onglets:
		onglets.queue_free()


func _has_main_screen() -> bool: return true
func _get_plugin_name() -> String: return "Atelier"
func _get_plugin_icon() -> Texture2D: return get_editor_interface().get_base_control().get_theme_icon("GridMap", "EditorIcons")


func _make_visible(oui: bool) -> void:
	if onglets:
		onglets.visible = oui


func _get_unsaved_status(scene: String) -> String:
	if not scene.is_empty(): return ""
	if hub and hub.non_enregistre(): return "La carte du hub a des changements pas enregistrés."
	return "L'atelier a des changements pas enregistrés." if atelier and atelier.non_enregistre() else ""


## Les modèles refaits par l'atelier sont réimportés tout de suite. Godot refuse deux imports à la fois
## (l'import laisse tourner le reste de l'éditeur) : on fait la queue, et on revérifie après.
func _recharge(chemins: PackedStringArray) -> void:
	for c in chemins:
		if not a_importer.has(c):
			a_importer.append(c)
	if en_import:
		return
	en_import = true
	var s := get_editor_interface().get_resource_filesystem()
	for essai in 30:
		if a_importer.is_empty():
			break
		while s.is_scanning():
			await get_tree().process_frame
		var lot := PackedStringArray(a_importer)
		var connus := PackedStringArray()
		for c in lot:
			if FileAccess.file_exists(c + ".import"):
				connus.append(c)
		if connus.size():
			s.reimport_files(connus)
		if connus.size() < lot.size():
			s.scan()
		a_importer.assign(a_importer.filter(func(c: String) -> bool: return not (lot.has(c) and _a_jour(c))))
		if a_importer.size():
			await get_tree().create_timer(1.0).timeout
	a_importer.clear()
	en_import = false


func _a_jour(c: String) -> bool:
	var f := ConfigFile.new()
	if f.load(c + ".import") != OK:
		return false
	return FileAccess.get_modified_time(f.get_value("remap", "path", "")) >= FileAccess.get_modified_time(c)
