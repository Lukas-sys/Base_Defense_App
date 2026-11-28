class_name Helper
extends Carrier
## Angestelltes Personal, das selbstständig arbeitet:
##   "gardener"      – Gärtner: erntet Gemüse und räumt es ins leerste Regal
##   "veg_harvester" – kleine Erntemaschine: das Gleiche, schneller und mit großem Tank
##   "cashier"       – steht an der Kasse im Hofladen und kassiert
##   "farmhand"      – Hofhelfer: erntet Weizen und bringt ihn zur Mühle oder zu den Hühnern
##   "stocker"       – Regal-Auffüller: holt Mehl, Eier und Milch und räumt sie ins Regal
##   "seller"        – steht an der Verkaufstheke eines Fachladens (shop_id)
##   "baker"         – trägt fertiges Brot oder Pizza vom Ofen in die Theke (shop_id)
##   "courier"       – Lieferhelfer: bringt Mehl, Eier, Milch und Tomaten zu den Öfen
## Ab der Ladenzeile schlafen Mitarbeiter ab und zu ein (Zzz). Hinlaufen weckt sie auf.

enum State { FETCH, DELIVER }

var role := "gardener"
var state := State.FETCH
var idle_spot := Vector3.ZERO
var target_kind := ""
var target_station = null
var shop_id := ""
var job := {}
var asleep := false
var awake_left := 60.0
var zzz: Label3D


func setup_role(g: Game, helper_role: String) -> void:
	setup(g)
	role = helper_role


func _ready() -> void:
	match role:
		"cashier":
			build_body(Color(0.35, 0.7, 0.35), Color(0.98, 0.98, 0.98))
			can_harvest = false
		"gardener":
			build_body(Color(0.35, 0.6, 0.85), Color(0.95, 0.85, 0.5))
			speed = 3.0
		"veg_harvester":
			_build_machine(Color(0.3, 0.65, 0.35))
		"farmhand":
			build_body(Color(0.85, 0.6, 0.25), Color(0.6, 0.4, 0.2))
			speed = 4.4
		"stocker":
			build_body(Color(0.95, 0.95, 0.95), Color(0.3, 0.55, 0.85))
			speed = 4.0
			can_harvest = false
		"seller":
			build_body(Color(0.95, 0.6, 0.7), Color(0.98, 0.98, 0.98))
			can_harvest = false
		"baker":
			build_body(Color(0.98, 0.98, 0.96), Color(0.98, 0.98, 0.98))
			speed = 3.8
			can_harvest = false
		"courier":
			build_body(Color(0.55, 0.45, 0.8), Color(0.9, 0.7, 0.3))
			speed = 4.2
			harvest_only = "-"
	idle_spot = position
	awake_left = randf_range(90.0, 180.0)
	zzz = Util.billboard_label("Zzz", 64, Color(0.35, 0.45, 0.95))
	zzz.position = Vector3(0, 2.0, 0)
	zzz.visible = false
	add_child(zzz)


func _process(delta: float) -> void:
	if _sleepy(delta):
		return
	match role:
		"cashier":
			walk_to(game.cash_zone + Vector3(0.3, 0, 0), 0.2, delta)
		"gardener":
			capacity = game.gardener_capacity()
			_gardener(delta)
		"veg_harvester":
			capacity = game.harvester_capacity()
			speed = game.harvester_speed()
			harvest_radius = 1.0
			_gardener(delta)
		"farmhand":
			capacity = game.helper_capacity()
			harvest_only = "wheat"
			_farmhand(delta)
		"stocker":
			capacity = game.helper_capacity()
			_stocker(delta)
		"seller":
			walk_to(game.shops[shop_id].sell_zone + Vector3(0.2, 0, 0), 0.2, delta)
			_turn_towards(Vector3(0, 0, -1), delta)
		"baker":
			capacity = game.helper_capacity()
			_baker(delta)
		"courier":
			capacity = game.helper_capacity() * 2  # Handwagen: der Weg zur Ladenzeile ist weit
			_courier(delta)


## Schlafen und Aufwachen. Gibt true zurück, solange die Figur schläft.
func _sleepy(delta: float) -> bool:
	if is_machine or not game.sleep_enabled():
		return false
	if asleep:
		if position.distance_to(game.player.position) < 1.8:
			asleep = false
			zzz.visible = false
			awake_left = randf_range(90.0, 180.0)
			game.popup_text(position, "Bin wach!", Color(1.0, 0.9, 0.4))
			return false
		zzz.position.y = 2.0 + fmod(Time.get_ticks_msec() / 1000.0, 1.2) * 0.4
		body_root.rotation.x = lerpf(body_root.rotation.x, 0.25, 1.0 - exp(-4.0 * delta))
		return true
	body_root.rotation.x = lerpf(body_root.rotation.x, 0.0, 1.0 - exp(-8.0 * delta))
	awake_left -= delta
	if awake_left <= 0.0:
		asleep = true
		zzz.visible = true
		_idle_pose(delta)
	return false


## Bäcker: holt fertige Ware am Ofen seines Ladens und legt sie in die Theke.
func _baker(delta: float) -> void:
	var shop = game.shops[shop_id]
	if state == State.FETCH:
		if is_full() or (stack.size() > 0 and shop.output_stock == 0):
			state = State.DELIVER
			return
		walk_to(shop.oven_out, 0.4, delta)
	else:
		if stack.is_empty():
			state = State.FETCH
			return
		walk_to(shop.display_zone, 0.4, delta)


## Lieferhelfer: holt die Zutat, die einem Ofen am meisten fehlt, und bringt sie hin.
func _courier(delta: float) -> void:
	if state == State.FETCH:
		if job.is_empty() or not job["shop"].wants(job["kind"]):
			job = game.courier_job(self) if stack.is_empty() else {}
			target_station = job.get("station")
			if job.is_empty():
				if stack.size() > 0:
					state = State.DELIVER
				else:
					harvest_only = "-"
					walk_to(idle_spot, 0.3, delta)
				return
		var kind: String = job["kind"]
		var source_empty: bool = (game.beds["tomato"].grown_count == 0) if kind == "tomato" else (target_station.output_stock == 0)
		if is_full() or (stack.size() > 0 and source_empty):
			state = State.DELIVER
			return
		if source_empty:
			job = {}
			return
		if kind == "tomato":
			harvest_only = "tomato"
			var plant: Vector3 = game.beds["tomato"].nearest_grown(position)
			if plant != Vector3.INF:
				walk_to(plant, 0.3, delta)
		else:
			harvest_only = "-"
			walk_to(target_station.output_zone, 0.4, delta)
	else:
		harvest_only = "-"
		if stack.is_empty():
			state = State.FETCH
			job = {}
			target_station = null
			return
		var kind: String = stack[0]
		if job.is_empty() or not job["shop"].wants(kind):
			# Ofen ist voll: einen anderen Ofen suchen, der das noch braucht
			job = {}
			for sid in game.shops:
				var s = game.shops[sid]
				if s.visible and s.wants(kind):
					job = {"shop": s, "kind": kind, "station": null}
			if job.is_empty():
				walk_to(idle_spot, 0.3, delta)
				return
		walk_to(job["shop"].oven_in, 0.4, delta)


## Hofhelfer: erntet Weizen und füttert die Station, die am wenigsten davon hat.
func _farmhand(delta: float) -> void:
	if state == State.FETCH:
		if is_full() or (stack.size() > 0 and game.wheat_field.grown_count == 0):
			state = State.DELIVER
			return
		if game.station_needing_input() == null and stack.size() == 0:
			walk_to(idle_spot, 0.3, delta)
			return
		var plant: Vector3 = game.wheat_field.nearest_grown(position)
		if plant == Vector3.INF:
			return
		walk_to(plant, 0.3, delta)
	else:
		if stack.is_empty():
			state = State.FETCH
			target_station = null
			return
		if target_station == null or not target_station.wants_input():
			target_station = game.station_needing_input()
			if target_station == null:
				return
		walk_to(target_station.input_zone, 0.4, delta)


## Regal-Auffüller: holt fertige Ware an der Station, deren Regal am leersten ist.
## Er ist langsam, damit der Spieler in vollen Momenten selbst mit anpacken muss.
func _stocker(delta: float) -> void:
	if state == State.FETCH:
		if target_station == null or target_station.output_stock == 0:
			target_station = game.station_for_stocker()
		if is_full() or (target_station == null and stack.size() > 0):
			state = State.DELIVER
			return
		if target_station == null:
			walk_to(idle_spot, 0.3, delta)
			return
		if stack.size() > 0 and target_station.output_kind != stack[0]:
			state = State.DELIVER
			return
		walk_to(target_station.output_zone, 0.4, delta)
	else:
		if stack.is_empty():
			state = State.FETCH
			target_station = null
			return
		var shelf = game.shelves.get(stack[0])
		walk_to(shelf.drop_zone, 0.5, delta)
		if not shelf.accepts() and position.distance_to(shelf.drop_zone) < 0.6:
			state = State.FETCH  # Regal voll: andere Ware holen, Rest bleibt in der Hand


## Gärtner: erntet das Gemüse, dessen Regal am leersten ist, und räumt es dort ein.
## Er ist absichtlich langsamer als der Spieler, Engpässe fängt man selbst ab.
func _gardener(delta: float) -> void:
	if state == State.FETCH:
		if is_full():
			state = State.DELIVER
			return
		var kind := game.emptiest_shelf_kind(target_kind if stack.size() > 0 else "")
		if kind == "":
			if stack.size() > 0:
				state = State.DELIVER
			else:
				walk_to(idle_spot, 0.3, delta)
			return
		if stack.size() > 0 and kind != target_kind:
			state = State.DELIVER
			return
		target_kind = kind
		harvest_only = kind
		var plant: Vector3 = game.beds[kind].nearest_grown(position)
		if plant == Vector3.INF:
			if stack.size() > 0:
				state = State.DELIVER
			return
		walk_to(plant, 0.3, delta)
	else:
		if stack.is_empty():
			state = State.FETCH
			return
		var shelf = game.shelves.get(target_kind)
		if shelf == null:
			stack.clear()
			_refresh_stack()
			state = State.FETCH
			return
		walk_to(shelf.drop_zone, 0.5, delta)


## Kleiner Mähdrescher: rote Karosserie, Fahrerkabine, gelbe Haspel vorn, Korntank hinten.
func _build_machine(paint: Color) -> void:
	is_machine = true
	stack_columns = 3
	stack_spacing = 0.42
	model = Node3D.new()
	add_child(model)
	body_root = Node3D.new()
	model.add_child(body_root)
	var red := paint
	body_root.add_child(Util.box(Vector3(1.3, 0.6, 1.9), red, Vector3(0, 0.6, 0.1), 0.3))
	body_root.add_child(Util.box(Vector3(0.9, 0.62, 0.8), Color(0.72, 0.88, 0.98), Vector3(0, 1.2, -0.25), 0.3))
	body_root.add_child(Util.box(Vector3(1.0, 0.1, 0.9), red.lightened(0.15), Vector3(0, 1.55, -0.25), 0.4))
	# Haspel vorne
	var reel := Util.cylinder(0.28, 0.28, 1.9, Color(0.98, 0.8, 0.22), Vector3(0, 0.45, -1.15), 10)
	reel.rotation_degrees = Vector3(0, 0, 90)
	body_root.add_child(reel)
	body_root.add_child(Util.box(Vector3(2.0, 0.12, 0.5), Color(0.4, 0.42, 0.46), Vector3(0, 0.2, -1.1), 0.3))
	for x in [-0.62, 0.62]:
		for z in [-0.45, 0.75]:
			var wheel := Util.cylinder(0.32 if z > 0 else 0.4, 0.32 if z > 0 else 0.4, 0.22, Color(0.16, 0.16, 0.18), Vector3(x, 0.38 if z < 0 else 0.32, z), 12)
			wheel.rotation_degrees = Vector3(0, 0, 90)
			body_root.add_child(wheel)
	hand_l = Node3D.new()
	hand_r = Node3D.new()
	body_root.add_child(hand_l)
	body_root.add_child(hand_r)
	var shadow := Util.box(Vector3(1.6, 0.01, 2.4), Color(0, 0, 0), Vector3(0, 0.02, 0), 0.0)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0, 0, 0, 0.18)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shadow.material_override = sm
	add_child(shadow)
	stack_root = Node3D.new()
	stack_root.position = Vector3(0, 0.95, 0.65)
	body_root.add_child(stack_root)
