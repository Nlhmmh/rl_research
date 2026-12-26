extends RefCounted

const Policy = preload("res://scripts/policy.gd")
var folder_path := "user://policies"
var entries: Array[Dictionary] = [{}]
var issues: Array[String] = [""]
var preferred := 0
var imported := ""


func scan() -> void:
	issues = [""]
	entries = [{}]
	preferred = 0
	for folder: String in ["res://policies", folder_path]:
		if not DirAccess.dir_exists_absolute(folder):
			continue
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".json"):
				continue
			var p: Variant = Policy.read(folder.path_join(file))
			var issue := Policy.validate(p)
			var index := entries.size()
			issues.append("%s · %s" % [TranslationServer.translate(issue), file] if issue else "")
			if issue:
				entries.append({})
				continue
			entries.append(p)
			if file == imported:
				preferred = index
			elif (
				preferred == 0 and p.kind == "best" and p.get("evaluation") and p.evaluation.success
			):
				preferred = index
	imported = ""


func store_policy(path: String) -> String:
	return store_data(Policy.read(path))


func store_data(p: Variant) -> String:
	var issue := Policy.validate(p)
	if issue:
		return issue
	DirAccess.make_dir_recursive_absolute(folder_path)
	var encoded := JSON.stringify(p, "", true, true)
	imported = encoded.sha256_text() + ".json"
	var file := FileAccess.open(folder_path.path_join(imported), FileAccess.WRITE)
	if not file or not file.store_string(encoded):
		return "Cannot save"
	file.close()
	return ""
