@tool
extends EditorImportPlugin

const Maillage := preload("maillage.gd")


func _get_importer_name() -> String: return "dryprotocol.vox"
func _get_visible_name() -> String: return "Maillage voxel"
func _get_recognized_extensions() -> PackedStringArray: return ["vox"]
func _get_save_extension() -> String: return "res"
func _get_resource_type() -> String: return "ArrayMesh"
func _get_priority() -> float: return 1.0
func _get_import_order() -> int: return 0
func _get_preset_count() -> int: return 1
func _get_preset_name(_i: int) -> String: return "Defaut"
func _get_option_visibility(_chemin: String, _option: StringName, _options: Dictionary) -> bool: return true


func _get_import_options(_chemin: String, _preset: int) -> Array[Dictionary]:
	return [{"name": "echelle", "default_value": 0.1}]


func _import(source: String, sortie: String, options: Dictionary, _variantes: Array[String], _fichiers: Array[String]) -> Error:
	var octets := FileAccess.get_file_as_bytes(source)
	if octets.is_empty():
		return FileAccess.get_open_error()
	var maillage := Maillage.construit(octets, options.echelle)
	if maillage == null:
		push_error("Fichier .vox illisible : " + source)
		return ERR_FILE_CORRUPT
	return ResourceSaver.save(maillage, sortie + "." + _get_save_extension())
