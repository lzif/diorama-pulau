extends Node
## Entry point for the standalone phone test. The normal game keeps main.tscn.
const MODES := {
	"Adegan intim 18+  ·  Naia & Kirana": "res://naia/duet/duet.tscn",
	"Studio dan Plaza": "res://naia/creator.tscn",
	"Pulau": "res://main.tscn",
	"Pulau dengan karakter slot 001": "res://naia/world.tscn",
}
var active: Node


func _ready() -> void:
	get_tree().quit_on_go_back = false
	var choices := $Menu/Center/Choices
	choices.get_node("Hint").text = "Tes %s   ·   Tombol Kembali untuk memilih mode" % ProjectSettings.get_setting_with_override("application/config/version")
	for title in MODES:
		var button := Button.new()
		button.text = title
		button.custom_minimum_size = Vector2(600, 94)
		button.add_theme_font_size_override("font_size", 25)
		for state in ["normal", "hover", "pressed"]:
			var box := StyleBoxFlat.new()
			box.set_corner_radius_all(18)
			box.bg_color = Color("126a60") if state == "normal" else Color("974539")
			button.add_theme_stylebox_override(state, box)
		button.pressed.connect(open_mode.bind(MODES[title]))
		choices.add_child(button)
	get_viewport().size_changed.connect(fit_menu)
	fit_menu()


func fit_menu() -> void:
	if active:
		return
	var window := get_window()
	var base := Vector2i(720,1280) if window.size.x<window.size.y else Vector2i(1280,720)
	if window.content_scale_size!=base:
		window.content_scale_size=base


func open_mode(path: String) -> void:
	if active:
		return
	active = load(path).instantiate()
	$Menu.hide()
	get_window().content_scale_size = Vector2i(1280,720)
	add_child(active)
	if active.has_signal("finished"):
		active.finished.connect(close_mode)


func _notification(what: int) -> void:
	if what != NOTIFICATION_WM_GO_BACK_REQUEST:
		return
	if not active:
		get_tree().quit()
		return
	close_mode()


func close_mode() -> void:
	active.notification(NOTIFICATION_WM_CLOSE_REQUEST)
	active.queue_free()
	active = null
	$Menu.show()
	fit_menu()
