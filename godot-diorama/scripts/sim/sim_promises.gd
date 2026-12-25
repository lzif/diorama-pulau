extends RefCounted
## Janji bekal lahir dari perut warga, bukan daftar misi.
## Tidak ada hadiah saat bicara. Hanya Beri Pangan kepada orang yang
## dijanjikan sebelum tenggat yang menepati kata; warga tetap hidup biasa.

const PromiseRecord = preload("res://scripts/sim/promise_record.gd")
const DURATION := 360
const COOLDOWN := 1440

var e: RefCounted
var state: RefCounted


func _init(engine: RefCounted) -> void:
	e = engine
	state = engine.state


func refusal(me, near) -> String:
	if me == null or not me.alive or me.person_id != state.player_person_id:
		return "Tidak ada wajah pemain yang bisa berjanji."
	if near == null or not near.alive or near.person_id == me.person_id:
		return "Dekati warga hidup yang butuh bekal."
	if me.pos.distance_to(near.pos) > 5.2:
		return "Dekati %s untuk berjanji." % near.display_name
	if state.food_promise != null:
		return "Tuntaskan janji yang masih kamu pegang."
	if e._cooldown_remaining("janji-pangan", str(me.person_id)) > 0:
		return "Satu janji tiap 24 jam. Beri langsung kalau ingin membantu."
	if near.hunger < 55.0 or near.food > 0:
		return "%s belum membutuhkan janji bekal." % near.display_name
	if me.food > 0:
		return "Kamu sudah punya pangan. Beri langsung, tak perlu berjanji."
	return ""


func deadline_text(ticks_from_now: int = DURATION) -> String:
	var minutes := int(state.minute_of_day) + maxi(0, ticks_from_now)
	return "H%d %02d:%02d" % [state.day + minutes / 1440,
		(minutes % 1440) / 60, minutes % 60]


func active_for(near) -> bool:
	var rec = state.food_promise
	return rec != null and near != null and near.alive \
		and rec.actor_id == state.player_person_id \
		and rec.recipient_id == near.person_id


func status_text() -> String:
	var rec = state.food_promise
	if rec == null or rec.actor_id != state.player_person_id:
		return ""
	var near = state.person_by_id(rec.recipient_id)
	if near == null or not near.alive:
		return ""
	return "Janji: %s · desa %s\n1 pangan sebelum %s" % [
		near.display_name, rec.village, deadline_text(rec.due_tick - state.tick_count)]


func person_text(near) -> String:
	if active_for(near):
		return "Kau janji seporsi sebelum %s. Beri Pangan saat kembali." % \
			deadline_text(state.food_promise.due_tick - state.tick_count)
	if near != null and near.alive and near.person_id != state.player_person_id \
			and near.hunger >= 55.0 and near.food == 0:
		return "Bekalku habis. Seporsi pangan akan membantu."
	return ""


func make(me, near) -> String:
	var reason := refusal(me, near)
	if reason != "":
		return reason
	var rec = PromiseRecord.new()
	rec.actor_id = me.person_id
	rec.recipient_id = near.person_id
	rec.village = near.village
	rec.started_tick = state.tick_count
	rec.due_tick = state.tick_count + DURATION
	state.food_promise = rec
	e._cooldown_blocked("janji-pangan", str(me.person_id), COOLDOWN)
	var message := "%s berjanji membawa seporsi bekal untuk %s dari desa %s sebelum %s." % [
		me.display_name, near.display_name, rec.village, deadline_text()]
	state.add_chronicle("janji", message)
	return "Kamu berjanji kepada %s: beri 1 pangan sebelum %s. Ingkar: hormat −2, sayang −2." % [
		near.display_name, deadline_text()]


## Pemberian sudah terjadi dan memakai biaya/cooldown Beri Pangan biasa.
## Hasil tambahan diambil sebelum waktu aksi maju, sama seperti barter.
func delivered(me, near) -> String:
	if not active_for(near) or me.person_id != state.food_promise.actor_id:
		return ""
	if state.tick_count >= state.food_promise.due_tick:
		tick_check()
		return ""
	state.food_promise = null
	# Gabungkan pemberian dan bonus agar penyebab terakhir memuat
	# seluruh perubahan sesudah batas reputasi diterapkan.
	var key: String = near.faction + ":" + str(me.person_id)
	var before: float = state.reputation.get(key, [0, 0, 0, 0])[1]
	state.add_reputation(near.faction, me.person_id, 0, 2.0, 2.0, -1.0,
		"Bonus janji + bekal untuk " + near.display_name)
	state.remember(near, "janji", me.person_id, 3.0,
		"%s menepati janji seporsi bekal kepadaku." % me.display_name)
	state.add_chronicle("janji",
		"%s menepati janji seporsi bekal untuk %s di desa %s." % [
			me.display_name, near.display_name, near.village])
	var gained := snappedf(state.reputation[key][1] - before, 0.01)
	return " Janji ditepati. " + ("Hormat +%s." % str(gained).replace(".", ",") if gained > 0 else "Hormat sudah penuh.")


func tick_check() -> void:
	var rec = state.food_promise
	if rec == null:
		return
	var actor = state.person_by_id(rec.actor_id)
	var recipient = state.person_by_id(rec.recipient_id)
	if actor == null or not actor.alive or rec.actor_id != state.player_person_id:
		_close_death(actor, recipient, true)
		return
	if recipient == null or not recipient.alive:
		_close_death(actor, recipient, false)
		return
	if state.tick_count < rec.due_tick:
		return
	state.food_promise = null
	state.add_reputation(recipient.faction, actor.person_id, 0, -2.0, -2.0, 0,
		"Ingkar pada " + recipient.display_name)
	state.remember(recipient, "janji", actor.person_id, -3.0,
		"%s mengingkari janji seporsi bekal kepadaku." % actor.display_name)
	var message := "%s mengingkari janji seporsi bekal untuk %s di desa %s." % [
		actor.display_name, recipient.display_name, rec.village]
	state.add_chronicle("janji", message)
	state.emit("janji", message + " Hormat −2, sayang −2.",
		recipient.person_id, recipient.pos, rec.village)


func on_death(person) -> void:
	var rec = state.food_promise
	if rec == null:
		return
	if person.person_id == rec.actor_id or person.person_id == rec.recipient_id:
		_close_death(state.person_by_id(rec.actor_id),
			state.person_by_id(rec.recipient_id), person.person_id == rec.actor_id)


func _close_death(actor, recipient, actor_died: bool) -> void:
	var actor_name: String = actor.display_name if actor != null else "Wajah lama"
	var recipient_name: String = recipient.display_name if recipient != null else "warga yang telah tiada"
	state.food_promise = null
	state.add_chronicle("janji", "Janji %s kepada %s gugur: %s telah tiada." % [
		actor_name, recipient_name, actor_name if actor_died else recipient_name])
