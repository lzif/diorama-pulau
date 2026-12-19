extends RefCounted
## Dukungan tes lembar aksi. Cari berdasarkan ID dan telusuri halaman
## lewat tombol yang sama dengan pemain, tanpa bergantung urutan label.

static func cell(hud, action: String) -> Button:
	for i in hud._sheet_actions().size():
		for child in hud._sheet_list.get_children():
			if child is Button and child.visible \
					and child.get_meta("action", "") == action:
				return child
		if hud._actions.next_btn.disabled:
			break
		hud._actions.next_btn.pressed.emit()
	return null


static func text(control: Node) -> String:
	var out := ""
	if control is Label or control is Button:
		out = control.text + " "
	for child in control.get_children():
		out += text(child)
	return out


static func touch(viewport: Viewport, point: Vector2, down: bool,
		finger: int = 4, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = finger
	event.position = point
	event.pressed = down
	event.canceled = canceled
	viewport.push_input(event, true)


static func tap(button: Button) -> void:
	var viewport := button.get_viewport()
	var point := button.get_global_rect().get_center()
	touch(viewport, point, true)
	touch(viewport, point, false)


## Saat dunia dilepas, beri mixer kesempatan melepas buffer terakhir
## sebelum SceneTree.quit menghentikan proses tes.
static func release_scene(game: Node) -> void:
	var tree := game.get_tree()
	game.queue_free()
	await tree.process_frame
	await tree.create_timer(0.25, true, false, true).timeout
