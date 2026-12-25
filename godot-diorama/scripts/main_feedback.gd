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


## Enam sorotan. Milestone disimpan terpisah agar aksi bebas urutan.
static func _stage(s, done: Dictionary) -> int:
	if not done.has("bicara"):
		return 1 if done.has("gerak") else 0
	if not done.has("makan") or not done.has("bantu"):
		return 1
	if not done.has("kayu") and not done.has("dunia"):
		return 2
	if not done.has("dunia") or (s.chronicle.is_empty() and not done.has("sosial")):
		return 3
	return 5 if s.day >= 15 or s.deaths > 0 or done.has("sejarah") else 4


static func update_onboarding(owner, me) -> void:
	var s = owner._sim
	var hud = owner._hud
	var done: Dictionary = s.onboarding_done
	var prev: Dictionary = owner._last_previews
	var kind: String = owner._lock_kind
	if me.wood > 0:
		done.kayu = true
	if kind == "kuil" or s.tension_food or prev.get("sembuh", {}).get("ok", false):
		done.kuasa = true
	var promoted := []
	if done.has("kayu"):
		promoted.append("Bangun")
	if done.has("kuasa"):
		promoted.append("Kuasa")
	if not s.chronicle.is_empty():
		promoted.append("Kronik")
	hud._menu.promote(promoted)
	var guided: bool = s.onboarding_stage != 99 and not owner._guide_snoozed
	if guided:
		if owner._hud.joystick_active() or owner._elapsed >= 8.0:
			done.gerak = true
		s.onboarding_stage = _stage(s, done)
	hud.first_greeting = guided and not done.has("bicara")
	hud.finding_wage = guided and done.has("bicara") and not done.has("bantu")
	var action := ""
	var tip := ""
	var talk: bool = kind == "warga" and prev.get("bicara", {}).get("ok", false)
	var work: bool = prev.get("bantu", {}).get("ok", false)
	var meal: bool = me.food > 0 and prev.get("makan", {}).get("ok", false)
	var village := "A" if me.pos.distance_to(Geo.VILLAGE_A) <= me.pos.distance_to(Geo.VILLAGE_B) else "B"
	if owner._work != null and owner._work.active:
		pass # Meter kerja memberi petunjuk batal.
	elif guided and hud.first_greeting:
		if talk:
			tip = "Kamu Pendatang bertudung hijau di Desa %s. Lapar? Bicara untuk cari bekal." % village
			if owner.get("avatar") != null:
				tip = "Kamu Pendatang di Desa %s. Lapar? Bicara untuk cari bekal." % village
			if s.onboarding_stage == 1:
				tip = "Seret kiri untuk jalan, kanan untuk kamera. Bicara dengan warga bercincin."
		else:
			tip = "Seret kiri untuk jalan, kanan untuk kamera. Dekati warga untuk mencari bekal."
	elif guided and hud.finding_wage and work:
		action = "bantu"
		tip = "Lihat upah sebelum bekerja. Waktu berhenti saat membaca tawaran."
	elif meal and (me.hunger >= 80 or (guided and not done.has("makan"))):
		action = "makan"
		if guided:
			tip = "Makan memakai 1 pangan dari tas. Bekalmu tetap ada jika disimpan."
	elif prev.get("makan-lumbung", {}).get("ok", false) and not meal:
		action = "makan-lumbung"
		if guided:
			tip = "Lihat Makan di Lumbung untuk memakai jatah desa. Tas tetap utuh."
	elif guided and s.onboarding_stage == 1:
		if work:
			action = "bantu"
			tip = "Lihat upah. Ladang atau lapak yang cukup stok bisa membayar pangan."
		else:
			tip = "Upah pangan tersedia di ladang atau lapak dengan stok cukup."
	elif guided and me.fatigue >= 85 and prev.get("tidur", {}).get("ok", false):
		action = "tidur"
		tip = "Lihat biaya tidur. Periksa jam bangun dan utang sebelum menginap."
	elif guided:
		tip = _island_tip(s, kind, prev, hud)
	hud.set_primary_override(action)
	hud.set_guide(tip)
	hud._apply_context()


static func _island_tip(s, kind: String, prev: Dictionary, hud) -> String:
	match s.onboarding_stage:
		2:
			if prev.get("janji-pangan", {}).get("ok", false):
				return "Janji Seporsi berlaku 6 jam. Beri Pangan ke penerima menepatinya."
			if kind == "pasar":
				return "Harga tiap desa mengikuti stok. Lapak bergaris menerima barter."
			if s.minute_of_day >= 700 and s.minute_of_day < 780:
				return "Ransum dibagi di alun-alun pukul 12.45. Saat stok tipis, keluarga dulu."
			return "Seporsi bisa kamu berikan ke warga. Dua porsi bisa ditukar kayu di pasar."
		3:
			if kind == "sumur" or kind == "bengkel":
				return "Pompa dan bengkel berbagi bara. Tambang menambah pasokannya."
			if kind in ["kuil", "makhluk"] or s.tension_food:
				return "Kuasa mengubah cuaca. Makhluk bisa diberi makan atau diburu."
			return "Bangun kini ada di Jeda. Pagar butuh 2 kayu, pohon butuh 1."
		4:
			if hud._dialogue_origin != "":
				return "Saksi dan pendengar rumor mengingat hal berbeda. Jawaban ada di Lainnya."
			if prev.get("ajak-ikut", {}).get("ok", false):
				return "Warga yang ingat bantuanmu bisa jadi pengikut lewat Ajak Ikut."
			return "Kronik mencatat kabar pulau. Reputasi faksi bisa memberimu gelar."
		5:
			if hud._festival_active:
				return "Pesta panen pukul 18.00 bergantung pada stok. Urunan ada di Diri."
			if s.minute_of_day >= 960 and s.minute_of_day < 1140:
				return "Magang penyembuh berlangsung pukul 19.00 di kuil bersama pendeta."
			return "Saat mati, kamu berganti wajah. Pengikut memilih penerus atau berpisah."
	return ""


static func advance_onboarding(owner, action: String) -> void:
	var s = owner._sim
	if s.onboarding_stage == 99:
		return
	var done: Dictionary = s.onboarding_done
	done[action] = true
	if action == "makan-lumbung":
		done.makan = true
	if s.player().wood > 0:
		done.kayu = true
	if action.begins_with("bangun-") or action in ["hancurkan", "pompa", "kuasa", "buru", "sembah", "beri-makhluk"]:
		done.dunia = true
	if action in ["beri-makanan", "beri-kayu", "janji-pangan", "ajak-ikut", "ambil-makanan", "bohong", "rayu", "ancam"]:
		done.sosial = true
	if action in ["minta-rawat", "urunan-pesta", "ambil-jatah", "mengaku"]:
		done.sejarah = true
	s.onboarding_stage = _stage(s, done)


static func bind_placement(owner) -> void:
	var hud = owner._hud
	var sb = owner._engine.sandbox
	hud.build_kind_hover.connect(func(kind: String) -> void:
		# Panel konfirmasi lebih pendek dari katalog. Kembalikan ruang
		# di atas atap tanpa mengubah jarak kamera atau arah pemain.
		if hud._sheet_open == "Bangun" and not owner._panel_open:
			if sb.rotatable(kind):
				owner._camera_rig.clear_frame()
			elif sb.rotatable(owner._ghost_build_kind):
				owner._camera_rig.frame_bottom_sheet()
		owner._ghost_build_kind = kind
		if kind == "":
			if sb.copying:
				sb.has_spot_override = false
			sb.copying = false
		if kind == "" and sb.turns != 0:
			sb.turns = 0
			if hud._sheet_open == "Bangun":
				owner._refresh_lock_context(owner._sim.player())
		if kind == "" and (sb.area != null or sb.fence_vertical or sb.two_points):
			if (sb.two_points or sb.area != null) and owner._work.active:
				owner._cancel_work("Batal, tidak ada biaya.")
			sb.reset_fence()
			if hud._sheet_open == "Bangun":
				owner._refresh_lock_context(owner._sim.player()))
	hud.draw_fence.connect(func() -> void:
		if owner._ghost_build_kind != "pagar" or owner._panel_open or owner._work.active:
			return
		if not sb.two_points:
			sb.reset_fence(true)
		elif owner._engine.resolver.resolve("bangun-pagar").ok:
			sb.extend_fence()
		owner._refresh_lock_context(owner._sim.player())
		owner._update_marker_and_ghost())
	hud.rotate_fence.connect(func() -> void:
		if owner._panel_open or owner._work.active:
			return
		if sb.area != null and sb.area.operation != "Hapus":
			sb.area.turns = (sb.area.turns + 1) % 4
		elif sb.rotatable(owner._ghost_build_kind):
			sb.turns = (sb.turns + 1) % 4
		elif owner._ghost_build_kind != "pagar":
			return
		elif not sb.two_points:
			sb.fence_vertical = not sb.fence_vertical
		elif sb.copying:
			sb.rotate_copy()
		elif sb.stakes.is_empty():
			sb.reset_fence()
		else:
			sb.undo_fence()
		owner._refresh_lock_context(owner._sim.player())
		owner._update_marker_and_ghost())


static func update_marker_and_ghost(owner) -> void:
	if owner._sim == null:
		return
	var me = owner._sim.player()
	var templates = owner._hud._actions.templates
	owner._fx.mark_rails(templates.library.points)
	var area = owner._engine.sandbox.area
	owner._fx.show_area(templates.area if templates.area != null else area,
		owner._last_previews.get("bangun-area", {}).get("ok", false))
	if owner._sheet_open == "Bangun":
		var source = templates.source
		if source != null and source.kind != "pagar":
			owner._fx.set_marker(source.pos, source.radius + 0.2, Color("ffc24c"), 1.6, true)
		else:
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
			var nav = owner._engine.nav
			var site = nav.sites.get(b)
			if site != null and b.kind != "tembok":
				var blocked: bool = nav.is_solid_at(site.door)
				var color := Color("ef503b") if blocked else Color("ffc24c")
				owner._fx.set_marker(site.door, 0.48, color, 0.0 if blocked else 0.62, blocked)
			else:
				owner._fx.set_marker(b.pos, minf(b.radius + 0.35, 2.6),
					Color(1.0, 0.78, 0.38), 0.0)
	elif owner._lock_kind == "makhluk" and owner._sim.creature_alive:
		owner._fx.set_marker(owner._engine.creature_pos(), 3.4,
			Color(0.98, 0.62, 0.30), 0.0)
	else:
		owner._fx.hide_marker()
	if owner._sheet_open != "Bangun" or owner._ghost_build_kind in ["", "area"] or owner._hud._actions.receipt \
			or (owner._ghost_build_kind == "pohon" and owner._work.active):
		owner._fx.hide_ghost()
	elif owner._ghost_build_kind in ["tanah-naik", "tanah-turun"]:
		var resolved = owner._engine.resolver.resolve(owner._ghost_build_kind,
			-1, -1, owner._facing(), true)
		owner._fx.set_ghost(resolved["spot"], 1.6, bool(resolved["ok"]))
	else:
		var kind = owner._ghost_build_kind
		var sb = owner._engine.sandbox
		if kind == "pagar" and sb.two_points:
			# Hasil HUD diperbarui saat input dan 4 Hz. Jangan memeriksa
			# semua ruas setiap frame render.
			var prev = owner._last_previews["bangun-pagar"]
			if sb.anchor == Vector2.INF:
				owner._fx.hide_ghost()
				return
			owner._fx.set_ghost(sb.anchor + sb.fence_span * 0.5, sb.build_radius(kind),
				prev.ok or (prev.can_position and sb.stakes.size() == 1 and sb.fence_span == Vector2.ZERO), kind, false, sb.fence_span, true, sb.stakes, 0, sb.copying)
			return
		var plan = owner._last_previews["bangun-" + kind]
		owner._fx.set_ghost(plan.at, sb.build_radius(kind), plan.ok, kind,
			sb.fence_vertical, sb.fence_span, sb.two_points, PackedVector2Array(), plan.get("turns", 0))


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
