extends Carrier
## Kundin oder Kunde im Hofladen. Kommt über den Gehweg, geht durch den Eingang,
## holt die Ware von der Einkaufsliste aus den Regalen, stellt sich an der Kasse an,
## bezahlt und geht durch den Ausgang wieder. Ist ein Regal leer, wartet sie eine Weile
## und lässt die Ware dann weg. Wer gar nichts bekommt, geht ohne zu bezahlen.
## (Ohne class_name, damit Updates ohne neues APK funktionieren.)

enum State { ARRIVE, ENTER, SHOP, QUEUE, PAY, EXIT, GONE }

const WALK_SPEED := 4.0
const PATIENCE := 10.0  # so lange wartet jemand vor einem leeren Regal
const TAKE_INTERVAL := 0.35

var state := State.ARRIVE
var wish := {}          # Ware -> Anzahl, die noch fehlt
var order: Array = []   # Reihenfolge, in der die Regale besucht werden
var paid := 0.0
var got := 0
var missed := 0
var wait_time := 0.0
var take_timer := 0.0
var queue_spot := Vector3.ZERO
var pick_offset := 0.0
var path: Array = []
var bubble: Label3D
var bubble_bg: Sprite3D


func _ready() -> void:
	var shirts := [Color(0.95, 0.55, 0.3), Color(0.4, 0.65, 0.95), Color(0.85, 0.4, 0.6), Color(0.55, 0.8, 0.45), Color(0.98, 0.82, 0.3), Color(0.6, 0.5, 0.85)]
	var hair := [Color(0.3, 0.2, 0.15), Color(0.9, 0.75, 0.4), Color(0.15, 0.12, 0.1), Color(0.7, 0.35, 0.2)]
	var skins := [Color(1.0, 0.82, 0.6), Color(0.85, 0.62, 0.45), Color(0.6, 0.42, 0.3)]
	build_body(shirts[randi() % shirts.size()], hair[randi() % hair.size()], skins[randi() % skins.size()])
	can_harvest = false
	speed = WALK_SPEED
	stack_columns = 2
	stack_spacing = 0.4
	pick_offset = randf_range(-0.7, 0.7)
	bubble_bg = Sprite3D.new()
	bubble_bg.texture = Util.bubble_texture()
	bubble_bg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	bubble_bg.no_depth_test = true
	bubble_bg.render_priority = 1
	bubble_bg.pixel_size = 0.008
	bubble_bg.position = Vector3(0, 2.0, 0)
	add_child(bubble_bg)
	bubble = Util.billboard_label("", 36, Color(0.2, 0.17, 0.17))
	bubble.outline_size = 0
	bubble.render_priority = 2
	bubble.position = Vector3(0, 2.0, 0)
	add_child(bubble)
	path = [Game.ENTRY_DOOR + Vector3(0, 0, -1.3), Game.ENTRY_DOOR]
	_update_bubble()


## Einkaufsliste festlegen (vor add_child).
func set_list(list: Dictionary) -> void:
	wish = list.duplicate()
	order = wish.keys()
	# Regale von rechts nach links abgehen, weil man rechts hereinkommt
	order.sort_custom(func(a, b): return Game.SHELF_X[a] > Game.SHELF_X[b])


func _process(delta: float) -> void:
	match state:
		State.ARRIVE, State.ENTER:
			if _follow_path(delta):
				state = State.SHOP
		State.SHOP:
			_shop(delta)
		State.QUEUE:
			_move_to(queue_spot, delta)
		State.PAY:
			_move_to(queue_spot, delta)
		State.EXIT:
			if _follow_path(delta):
				state = State.GONE
				queue_free()


func _shop(delta: float) -> void:
	if order.is_empty():
		_done_shopping()
		return
	var kind: String = order[0]
	var shelf = game.shelves.get(kind)
	if shelf == null:
		order.pop_front()
		return
	var spot: Vector3 = shelf.pick_spot + Vector3(pick_offset, 0, 0)
	if not _move_to(spot, delta):
		return
	_turn_towards(Vector3(0, 0, 1), delta)
	if shelf.stock > 0:
		wait_time = 0.0
		take_timer -= delta
		if take_timer > 0.0:
			return
		take_timer = TAKE_INTERVAL
		if shelf.take():
			game.fly_item(kind, shelf.global_position + Vector3(0, 1.0, 0), position + Vector3(0, 1.2, 0))
			add_item(kind)
			paid += game.price(kind)
			got += 1
			wish[kind] -= 1
			if wish[kind] <= 0:
				order.pop_front()
			_update_bubble()
		return
	# Regal leer: warten und das Regal zeigt ein Ausrufezeichen
	shelf.mark_waiting()
	wait_time += delta
	bubble.text = "Keine %s?" % Game.ITEM_NAMES[kind]
	bubble.modulate = Color(0.75, 0.2, 0.15)
	bubble_bg.scale = Vector3(0.4 + 0.15 * bubble.text.length(), 1.0, 1)
	if wait_time >= PATIENCE:
		missed += wish[kind]
		wish[kind] = 0
		order.pop_front()
		wait_time = 0.0
		game.popup_text(shelf.global_position, "Leer!", Color(1.0, 0.45, 0.35))
		_update_bubble()


func _done_shopping() -> void:
	if got == 0:
		bubble.text = "Schade ..."
		bubble.modulate = Color(0.55, 0.35, 0.3)
		bubble_bg.scale = Vector3(1.6, 1.0, 1)
		game.on_shopper_left_empty(self)
		_start_exit()
		return
	state = State.QUEUE
	game.join_queue(self)
	bubble.text = "Kasse"
	bubble.modulate = Color(0.25, 0.35, 0.55)
	bubble_bg.scale = Vector3(1.3, 1.0, 1)


## Wird von der Kasse aufgerufen, wenn bezahlt ist.
func paid_and_leave() -> void:
	bubble.text = "Danke!" if missed == 0 else "Danke."
	bubble.modulate = Color(0.2, 0.6, 0.25)
	bubble_bg.scale = Vector3(1.3, 1.0, 1)
	_start_exit()


func _start_exit() -> void:
	state = State.EXIT
	path = [Game.EXIT_DOOR, Game.EXIT_DOOR + Vector3(0, 0, -1.3), Vector3(-22.0, 0, Game.SIDEWALK_Z)]


func is_waiting_at(spot: Vector3) -> bool:
	return state == State.QUEUE and position.distance_to(spot) < 0.15


## Läuft eine Liste von Punkten ab. Gibt true zurück, wenn der letzte erreicht ist.
func _follow_path(delta: float) -> bool:
	if path.is_empty():
		return true
	if _move_to(path[0], delta):
		path.pop_front()
	return path.is_empty()


## Eigene Bewegung ohne Kartengrenze (Kunden laufen auch auf dem Gehweg).
func _move_to(target: Vector3, delta: float) -> bool:
	var to := target - position
	to.y = 0.0
	var dist := to.length()
	if dist <= 0.08:
		_idle_pose(delta)
		return true
	var dir := to / dist
	position += dir * minf(dist, speed * delta)
	_turn_towards(dir, delta)
	walk_time += delta
	var bob := absf(sin(walk_time * 12.0))
	body_root.position.y = bob * 0.1
	hand_l.position.z = -0.1 + sin(walk_time * 12.0) * 0.12
	hand_r.position.z = -0.1 - sin(walk_time * 12.0) * 0.12
	return false


func _update_bubble() -> void:
	var parts: PackedStringArray = []
	for k in order:
		if wish.get(k, 0) > 0:
			parts.append("%d %s" % [wish[k], Game.ITEM_NAMES[k]])
	bubble.modulate = Color(0.2, 0.17, 0.17)
	bubble.text = "\n".join(parts)
	var longest := 4
	for part in parts:
		longest = maxi(longest, part.length())
	bubble_bg.scale = Vector3(0.4 + 0.15 * longest, 0.35 + 0.65 * maxi(1, parts.size()), 1)
