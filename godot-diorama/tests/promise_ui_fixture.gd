extends RefCounted
## Skenario render/sentuh: kebutuhan diatur, komitmen dan pemberian lewat sim asli.

static func prepare(game):
	game.set_process(false)
	game._player.set_physics_process(false)
	game._sim.onboarding_stage = 99
	game._hud.set_guide("")
	var me = game._sim.player()
	var near = game._sim.person_by_id(game._sim.greeter_person_id)
	me.food = 0
	me.wood = 1
	me.hunger = 20
	near.hunger = 65
	near.food = 0
	near.busy_until_tick = game._sim.tick_count + 1000
	near.pos = me.pos + Vector2(1.8, 0)
	near.path.clear()
	return near


static func refresh(game, near) -> void:
	game._lock_person(near)
	game._hud.set_context_kind(game._lock_kind, game._lock_label)
	game._refresh_lock_context(game._sim.player())
	game._update_status(game._sim.player())
	game._update_marker_and_ghost()
	await game.get_tree().process_frame
	await game.get_tree().process_frame
	await game.get_tree().process_frame


static func button(hud, id: String) -> Button:
	for b in hud._modes._buttons:
		if b.get_meta("action", "") == id:
			return b
	return null
