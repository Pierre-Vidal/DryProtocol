@tool
extends EditorPlugin

var importeur: EditorImportPlugin


func _enter_tree() -> void:
	importeur = preload("importeur.gd").new()
	add_import_plugin(importeur)


func _exit_tree() -> void:
	remove_import_plugin(importeur)
	importeur = null
