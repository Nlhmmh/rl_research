extends RefCounted

const Policy = preload("res://scripts/policy.gd")
const FOLDER := "user://policies"
var entries: Array[Dictionary] = [{}]
var preferred := 0
var imported := ""


func scan(picker: OptionButton) -> void:
	picker.clear()
	picker.add_item(TranslationServer.translate("Random baseline"))
	entries = [{}]
	preferred = 0
	for folder: String in ["res://policies", FOLDER]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".json"):
				continue
			var p: Variant = Policy.read(folder.path_join(file))
			var issue := Policy.validate(p)
			var index := entries.size()
			if issue:
				picker.add_item("%s · %s" % [TranslationServer.translate(issue), file])
				picker.set_item_disabled(index, true)
				entries.append({})
				continue
			entries.append(p)
			picker.add_item(
				"%s · %s · %s" % [p.algorithm, TranslationServer.translate(p.kind), p.name]
			)
			if file == imported:
				preferred = index
			elif (
				preferred == 0 and p.kind == "best" and p.get("evaluation") and p.evaluation.success
			):
				preferred = index
	picker.select(preferred)
	imported = ""


func store_policy(path: String) -> String:
	return store_data(Policy.read(path))


func store_data(p: Variant) -> String:
	var issue := Policy.validate(p)
	if issue:
		return issue
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var encoded := JSON.stringify(p, "", true, true)
	imported = encoded.sha256_text() + ".json"
	var file := FileAccess.open(FOLDER.path_join(imported), FileAccess.WRITE)
	if not file or not file.store_string(encoded):
		return "Cannot save"
	file.close()
	return ""
