extends RefCounted
## A slot is deliberately independent of the game's world saves.
const Design = preload("res://naia/design.gd")
const VERSION := 1
const FILE := "user://naia-%03d.json"
var undo_stack: Array[Dictionary] = []
var redo_stack: Array[Dictionary] = []
var locked := {}
var slot := 1
var dragging := false
var start := {}


func remember(previous: Dictionary) -> void:
	if dragging:
		return
	undo_stack.push_back(previous.duplicate())
	if undo_stack.size()>80:
		undo_stack.pop_front()
	redo_stack.clear()


func begin(data: Dictionary) -> void:
	start=data.duplicate()
	dragging=true


func finish(data: Dictionary) -> void:
	if dragging:
		dragging=false
		if data!=start:
			remember(start)


func history(data: Dictionary, redo: bool) -> Dictionary:
	var source := redo_stack if redo else undo_stack
	var target := undo_stack if redo else redo_stack
	if source.is_empty():
		return data
	target.push_back(data.duplicate())
	return source.pop_back()


func reset(data: Dictionary, group: String) -> Dictionary:
	var result := data.duplicate()
	var defaults := Design.defaults(data)
	for id in Design.GROUPS[group]:
		result[id]=defaults[id]
	return result


func shuffle(data: Dictionary, palette: Array) -> Dictionary:
	var result := data.duplicate()
	var choices := Design.choices_for(data)
	for group in Design.GROUPS:
		if locked.get(group,false):
			continue
		for id in Design.GROUPS[group]:
			if choices.has(id):
				result[id]=choices[id].pick_random()
			elif Design.COLORS.has(id):
				result[id]=palette.pick_random()
			else:
				result[id]=randi_range(-80,80)/100.
	return result


func last_slot() -> int:
	var last := 1
	for file in DirAccess.get_files_at("user://"):
		if file.match("naia-???.json"):
			last=maxi(last,file.substr(5,3).to_int())
	return last


func read_slot() -> Dictionary:
	var path := FILE%slot
	if not FileAccess.file_exists(path):
		return {}
	var doc = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not doc is Dictionary or doc.get("version")!=VERSION or not doc.get("values") is Dictionary:
		return {}
	return Design.clean(doc.values)


func save(data: Dictionary, copy := false) -> Error:
	var target := last_slot()+1 if copy else slot
	if target>999:
		return ERR_OUT_OF_MEMORY
	var path := FILE%target
	if FileAccess.file_exists(path) and (copy or read_slot().is_empty()):
		return ERR_FILE_CORRUPT
	var f := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not f:
		return FileAccess.get_open_error()
	f.store_string(JSON.stringify({"version":VERSION,"values":Design.clean(data)},"  ",true,true))
	f.flush()
	var err := f.get_error()
	f.close()
	if err==OK:
		err=DirAccess.rename_absolute(ProjectSettings.globalize_path(path+".tmp"),ProjectSettings.globalize_path(path))
	if err==OK:
		slot=target
	return err
