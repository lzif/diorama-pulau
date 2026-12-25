extends RefCounted
## A slot is deliberately independent of the game's world saves.
const Design = preload("res://naia/design.gd")
const VERSION := 1
const FILE := "user://naia-%03d.json"
const SELECTION := "user://naia-selection.cfg"
var selection := ConfigFile.new()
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


# Only explicit loads and saves in the creator select a startup slot.
# A preview, a failed read or browsing the arrows must not select a file.
func resume() -> Dictionary:
	if FileAccess.file_exists(SELECTION) and selection.load(SELECTION)==OK:
		slot=selected_slot("active")
	var values := read_slot()
	if values.is_empty() and slot!=1:
		slot=1
		return read_slot()
	return values


func selected_slot(id: String) -> int:
	var value = selection.get_value("slots",id,1)
	return value if value is int and value>=1 and value<=999 else 1


func select(values: Dictionary) -> Error:
	selection.set_value("slots","active",slot)
	selection.set_value("slots",Design.character(values),slot)
	return selection.save(SELECTION)


func preset(id: String) -> Dictionary:
	if selection.has_section_key("slots",id):
		var saved := read_slot(selected_slot(id))
		if not saved.is_empty() and Design.character(saved)==id:
			return saved
	return Design.PRESETS[id]


func read_slot(index := slot) -> Dictionary:
	var path := FILE%index
	if not FileAccess.file_exists(path):
		return {}
	var doc = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not doc is Dictionary or doc.get("version")!=VERSION or not doc.get("values") is Dictionary:
		return {}
	var values := Design.clean(doc.values)
	# Old v1 files only distinguished rigs. Recover unchanged VRM presets.
	if not doc.values.has("preset") and not Design.is_kirana(values):
		for id in ["Laras","Suri"]:
			var original := Design.clean(Design.PRESETS[id])
			original.erase("preset")
			if original==values:
				return Design.clean(Design.PRESETS[id])
	return values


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
