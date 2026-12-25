extends Node
## Entry point for the standalone phone test. The normal game keeps main.tscn.
const MODES := {
	"Studio dan Plaza": "res://naia/creator.tscn",
	"Pulau": "res://main.tscn",
	"Pulau dengan karakter slot 001": "res://naia/world.tscn",
}
var active: Node


func _ready() -> void:
	get_tree().quit_on_go_back = false
	var choices := $Menu/Center/Choices
	choices.get_node("Hint").text = "Tes %s   ·   Tombol Kembali untuk memilih mode" % ProjectSettings.get_setting("application/config/version")
	for title in MODES:
		var button := Button.new()
		button.text = title
		button.custom_minimum_size = Vector2(540, 80)
		button.add_theme_font_size_override("font_size", 25)
		for state in ["normal", "hover", "pressed"]:
			var box := StyleBoxFlat.new()
			box.set_corner_radius_all(18)
			box.bg_color = Color("126a60") if state == "normal" else Color("974539")
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(open_mode.bind(MODES[title]))
		choices.add_child(button)


func open_mode(path: String) -> void:
	if active:
		return
	active = load(path).instantiate()
	$Menu.hide()
	add_child(active)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if not active:
		get_tree().quit()
		return
	active.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	active.queue_free()
	active = null
	$Menu.show()
