extends RefCounted

const Geo = preload("res://scripts/geo.gd")
const SaveManager = preload("res://scripts/sim/save_manager.gd")
## Tampilan status, buku, sapaan dan panduan dari state dunia.
## Host tetap memiliki node dan state; helper tidak menyimpan salinan.

static func my_titles(owner, me) -> Array[String]:
	var my_titles: Array[String] = []
	for t in owner._sim.titles:
		if int(t.get("person_id", -1)) == me.person_id:
			my_titles.append(String(t["title"]))
	return my_titles


static func update_status(owner, me) -> void:
	var village = "A" if me.pos.distance_to(Geo.VILLAGE_A) \
		<= me.pos.distance_to(Geo.VILLAGE_B) else "B"
	owner._hud.set_player(me.display_name, ", ".join(owner._my_titles(me)),
		me.hunger, me.fatigue, me.health, me.wood, me.food,
		float(owner._sim.coal_by_village[village]),
		float(owner._sim.trust_by_village[village]), village, float(owner._sim.field_by_village[village]))
	var minute = owner._sim.minute_of_day
	var phase = "Malam" if minute < 360.0 else \
		"Pagi" if minute < 660.0 else \
		"Siang" if minute < 990.0 else \
		"Sore" if minute < 1140.0 else \
		"Senja" if minute < 1200.0 else "Malam"
	var cm = int(minute) % 1440
	owner._hud.set_clock("Hari %d, %02d:%02d, %s, %s" % [owner._sim.day,
		cm / 60, cm % 60, phase, owner._sim.season()])
	owner._hud._modes.set_promise(owner._engine.promises.status_text())


static func on_panel_requested(owner, tab: String) -> void:
	match tab:
		"Kronik":
			var lines: Array[String] = []
			var last_day = -1
			for i in range(owner._sim.chronicle.size() - 1, -1, -1):
				var entry: Dictionary = owner._sim.chronicle[i]
				if last_day != int(entry.day):
					last_day = int(entry.day)
					lines.append("Hari %d" % last_day)
				lines.append(entry.text)
			owner._hud.set_panel_texts("\n\n".join(lines) if not lines.is_empty()
				else "Belum ada catatan. Perbuatanmu di pulau akan tertulis di sini.", "", "")
		"Gelar":
			var titles = owner._my_titles(owner._sim.player())
			var text = "Belum ada gelar. Warga mengingat perbuatanmu, gelar datang dari reputasi faksi."
			if not titles.is_empty():
				text = "★  " + "\n★  ".join(titles)
			owner._hud.set_panel_texts("", text, "")
		"Faksi":
			owner._hud.set_panel_texts("", "", owner._sim.reputation_text(owner._sim.player_person_id))
		"Debug":
			owner._update_debug_text()


static func update_debug_text(owner) -> void:
	owner._hud.set_fps(Engine.get_frames_per_second())
	owner._hud.set_debug_text("Pangan ladang A %s B %s  Ketegangan %s\nBara A %.1f%s B %.1f%s\nPercaya A %.0f B %.0f  Daya ritual A %.0f B %.0f" % [
		str(snappedf(float(owner._sim.field_by_village["A"]), 0.1)).replace(".", ","),
		str(snappedf(float(owner._sim.field_by_village["B"]), 0.1)).replace(".", ","),
		"ya" if owner._sim.tension_food else "tidak",
		float(owner._sim.coal_by_village["A"]),
		"" if bool(owner._sim.workshop_by_village["A"]) else " (berhenti)",
		float(owner._sim.coal_by_village["B"]),
		"" if bool(owner._sim.workshop_by_village["B"]) else " (berhenti)",
		float(owner._sim.trust_by_village["A"]), float(owner._sim.trust_by_village["B"]),
		float(owner._sim.belief_by_village["A"]), float(owner._sim.belief_by_village["B"])])


static func maybe_sapa(owner) -> void:
	if owner._sapa_done or not owner._fresh_world or owner._sim == null or owner._modal_open():
		return
	if owner._camera_rig == null or owner._camera_rig.zoom_t < 0.55:
		return
	var greeter = owner._sim.person_by_id(owner._sim.greeter_person_id)
	var me = owner._sim.player()
	if greeter == null or me == null or not greeter.alive:
		owner._sapa_done = true
		return
	if me.pos.distance_to(greeter.pos) > 8.0 or owner._elapsed > 25.0:
		owner._sapa_done = true
		return
	var node = owner._npc_nodes.get(greeter.person_id, null)
	if node != null and is_instance_valid(node):
		node.play_gesture("sapa", 0.9)
		owner._sapa_done = true


static func play_jatah_fx(owner, e) -> void:
	if int(owner._sim.minute_of_day) != 765:
		return
	var rec: Dictionary = owner._sim.lunch_by_village.get(e.variant, {})
	if int(rec.get("day", -1)) != owner._sim.day:
		return
	if int(rec.get("recipient_id", -1)) != e.person_id:
		return
	var me = owner._sim.player()
	var recipient = owner._sim.person_by_id(e.person_id)
	var keeper = owner._sim.person_by_id(int(rec.get("keeper_id", -1)))
	if me == null or recipient == null or keeper == null:
		return
	if me.pos.distance_to(recipient.pos) > 16.0:
		return
	var from_pos = keeper.pos
	var to_pos = recipient.pos
	var keeper_node = owner._npc_nodes.get(keeper.person_id, null)
	if keeper_node != null and is_instance_valid(keeper_node):
		var gp = (keeper_node as Node3D).global_position
		from_pos = Vector2(gp.x, gp.z)
		keeper_node.play_gesture("ulur", 1.1)
	var recip_node = owner._npc_nodes.get(recipient.person_id, null)
	if recip_node != null and is_instance_valid(recip_node):
		var gp2 = (recip_node as Node3D).global_position
		to_pos = Vector2(gp2.x, gp2.z)
		recip_node.play_gesture("terima", 1.9)
	owner._fx.spawn_transfer(from_pos, to_pos, true)
	if bool(rec.get("favor", false)):
		var skipped = owner._sim.person_by_id(
			int(rec.get("skipped_id", -1)))
		if skipped != null and skipped.alive \
				and skipped.village == e.variant:
			var snode = owner._npc_nodes.get(skipped.person_id, null)
			if snode != null and is_instance_valid(snode):
				snode.play_gesture("disalip", 1.4)
	if owner._ambient != null:
		owner.get_tree().create_timer(0.9).timeout.connect(
			owner._ambient.play_knock)


static func update_onboarding(owner, me) -> void:
	var stage = owner._sim.onboarding_stage
	if stage >= 99:
		owner._hud.set_guide("")
		owner._hud.set_primary_override("")
		return
	# Panduan tidak mati diam-diam lewat tengah hari atau hari
	# berikutnya. Abaikan hanya menidurkannya sesi ini.
	if owner._guide_snoozed:
		owner._hud.set_guide("")
		owner._hud.set_primary_override("")
		return
	var greeter = owner._sim.person_by_id(owner._sim.greeter_person_id)
	var greeter_near = greeter != null and greeter.alive \
		and me.pos.distance_to(greeter.pos) <= 5.2
	var done: Dictionary = owner._sim.onboarding_done
	# Save lama tahap 1 sampai 3 tanpa milestone: tahap itu
	# sendiri bukti milestone sebelumnya sudah lewat.
	if done.is_empty() and stage > 0:
		for i in mini(stage, 3):
			done[["bicara", "bantu", "makan"][i]] = true
		owner._sim.onboarding_done = done
	if not bool(done.get("bicara", false)):
		if greeter_near and owner._lock_person_id == greeter.person_id:
			owner._hud.set_guide("Kamu bertudung hijau. %s menyapamu. Ketuk Bicara." % greeter.display_name)
		else:
			owner._hud.set_guide("Ketuk warga untuk Bicara. Cincin menandai sasaranmu.")
		owner._hud.set_primary_override("")
	elif not bool(done.get("bantu", false)):
		owner._hud.set_guide("Ketuk warga, ladang atau pasar. Cek upah lalu pilih Bantu Kerja.")
		owner._hud.set_primary_override("")
	elif not bool(done.get("makan", false)):
		if me.food > 0:
			owner._hud.set_guide("Ada pangan di tas. Buka Jeda → Diri → Makan atau bagikan ke warga.")
			owner._hud.set_primary_override("makan")
		else:
			owner._hud.set_guide("Bantu Kerja di ladang atau beli pangan di pasar. Makan lewat Jeda → Diri.")
			owner._hud.set_primary_override("")
	else:
		owner._hud.set_guide("Dekati rumah atau kuil. Buka Jeda → Diri untuk cek biaya dan jam bangun sebelum tidur.")
		owner._hud.set_primary_override("")


static func advance_onboarding(owner, action: String) -> void:
	if owner._sim.onboarding_stage >= 99:
		return
	if action not in ["bicara", "bantu", "makan", "tidur"]:
		return
	owner._sim.onboarding_done[action] = true
	# Tidur pertama tidak mematikan milestone lain yang belum
	# selesai. Tahap selalu menunjuk yang pertama belum beres.
	var order = ["bicara", "bantu", "makan", "tidur"]
	for i in order.size():
		if not bool(owner._sim.onboarding_done.get(order[i], false)):
			owner._sim.onboarding_stage = i
			return
	owner._sim.onboarding_stage = 99


static func update_marker_and_ghost(owner) -> void:
	if owner._sim == null:
		return
	var me = owner._sim.player()
	if owner._sheet_open == "Bangun":
		owner._fx.hide_marker()
	elif owner._lock_person_id > 0:
		var node = owner._npc_nodes.get(owner._lock_person_id, null)
		if node != null and is_instance_valid(node):
			var gp = (node as Node3D).global_position
			owner._fx.set_marker(Vector2(gp.x, gp.z), 0.68,
				Color(0.35, 0.95, 0.88), 2.28)
		else:
			var p = owner._sim.person_by_id(owner._lock_person_id)
			if p != null:
				owner._fx.set_marker(p.pos, 0.68, Color(0.35, 0.95, 0.88), 2.28)
	elif owner._lock_building_id > 0:
		var b = owner._sim.building_by_id(owner._lock_building_id)
		if b != null:
			owner._fx.set_marker(b.pos, minf(b.radius + 0.35, 2.6),
				Color(1.0, 0.78, 0.38), 0.0)
	elif owner._lock_kind == "makhluk" and owner._sim.creature_alive:
		owner._fx.set_marker(owner._engine.creature_pos(), 3.4,
			Color(0.98, 0.62, 0.30), 0.0)
	else:
		owner._fx.hide_marker()
	if owner._sheet_open != "Bangun" or owner._ghost_build_kind == "":
		owner._fx.hide_ghost()
	elif owner._ghost_build_kind in ["tanah-naik", "tanah-turun"]:
		var resolved = owner._engine.resolver.resolve(owner._ghost_build_kind,
			-1, -1, owner._facing(), true)
		owner._fx.set_ghost(resolved["spot"], 1.6, bool(resolved["ok"]))
	else:
		var kind = owner._ghost_build_kind
		var spot = owner._engine.sandbox.build_spot(me, owner._facing())
		owner._fx.set_ghost(spot, owner._engine.sandbox.build_radius(kind),
			owner._engine.sandbox.build_blocker(kind, spot) == "", kind)


static func on_debug_action(owner, action: String) -> void:
	owner._cancel_work("")
	var note = ""
	match action:
		"loncat":
			for i in 60:
				owner._engine.tick()
			note = "Waktu maju satu jam."
		"tension":
			note = owner._engine.debug_force_tension()
		"kill":
			note = owner._engine.debug_kill_player()
		"revive":
			note = owner._engine.debug_revive_player()
	var err = SaveManager.save(owner._sim)
	if action == "save":
		note = "Tersimpan." if err == OK else "Gagal menyimpan."
	owner._hud.set_debug_note(note.trim_prefix("Debug: "))
	owner._update_status(owner._sim.player())
	owner._update_debug_text()
