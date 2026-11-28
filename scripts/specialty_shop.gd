extends Node3D
## Ein Fachladen in der Ladenzeile (Bäckerei oder Pizzeria).
## Hinten steht der Ofen: Zutaten in den weißen Rahmen legen, fertige Ware am grünen Rahmen
## abholen. Vorn ist die Verkaufstheke zur Straße: Ware in den weißen Rahmen „THEKE“ legen,
## im grünen Rahmen „VERKAUF“ stehen, dann bekommen die Leute auf dem Gehweg ihre Bestellung.
## (Ohne class_name, damit Updates ohne neues APK funktionieren.)

const StreetCustomerScript := preload("res://scripts/street_customer.gd")

const MAX_INGREDIENT := 20
const MAX_OUTPUT := 20
const MAX_DISPLAY := 30
const FLOOR_SIZE := Vector2(8.0, 9.0)
const FRONT_Z := -13.0          # Vorderwand zur Straße
const COUNTER_Z := -12.5
const SERVE_Z := -11.2          # hier steht, wer verkauft
const OVEN_Z := -7.0
const OVEN_ZONE_Z := -5.0
const QUEUE_Z := -13.6
const QUEUE_SPACING := 1.1
const SERVE_INTERVAL := 0.45

var game: Game
var id := "bakery"
var product := "bread"
var recipe: Array = ["flour", "egg"]
var base_time := 3.0
var unit_price := 40.0
var seller_upgrade := "bakery_seller"
var baker_upgrade := "bakery_baker"

var ingredients := {}
var output_stock := 0
var display_stock := 0
var progress := 0.0
var sales := 0

var oven_in := Vector3.ZERO
var oven_out := Vector3.ZERO
var display_zone := Vector3.ZERO
var sell_zone := Vector3.ZERO
var money_pile: MoneyPile
var queue: Array = []
var spawn_timer := 2.0
var serve_timer := 0.0

var ingredient_piles := {}
var output_pile: Pile
var display_pile: Pile
var counter_alert: Label3D
var oven_alert: Label3D
var oven_glow: MeshInstance3D
var _t := 0.0


func setup(g: Game, shop_id: String) -> void:
	game = g
	id = shop_id
	match id:
		"bakery":
			product = "bread"
			recipe = ["flour", "egg"]
			base_time = 2.6
			unit_price = 40.0
			seller_upgrade = "bakery_seller"
			baker_upgrade = "bakery_baker"
		"pizzeria":
			product = "pizza"
			recipe = ["flour", "tomato", "milk"]
			base_time = 3.4
			unit_price = 60.0
			seller_upgrade = "pizza_seller"
			baker_upgrade = "pizza_baker"
	for k in recipe:
		ingredients[k] = 0
	oven_in = position + Vector3(-1.4, 0, OVEN_ZONE_Z - position.z)
	oven_out = position + Vector3(1.4, 0, OVEN_ZONE_Z - position.z)
	display_zone = position + Vector3(1.3, 0, SERVE_Z - position.z)
	sell_zone = position + Vector3(-1.3, 0, SERVE_Z - position.z)
	_build()


func local(world: Vector3) -> Vector3:
	return world - position


# ------------------------------------------------------------------ Ofen

func unit_time() -> float:
	return base_time * pow(0.82, game.level("oven_speed"))


func wants(kind: String) -> bool:
	return ingredients.has(kind) and ingredients[kind] < MAX_INGREDIENT


## Welche Zutat fehlt am meisten? ("" = alles gut gefüllt)
func neediest_ingredient() -> String:
	var best := ""
	for k in recipe:
		if ingredients[k] < MAX_INGREDIENT and (best == "" or ingredients[k] < ingredients[best]):
			best = k
	return best


func put_ingredient(kind: String) -> void:
	ingredients[kind] += 1
	ingredient_piles[kind].show_count(ingredients[kind])


func take_output() -> bool:
	if output_stock <= 0:
		return false
	output_stock -= 1
	output_pile.show_count(output_stock)
	return true


func display_accepts() -> bool:
	return display_stock < MAX_DISPLAY


func put_display() -> void:
	display_stock += 1
	display_pile.show_count(display_stock)


func _can_bake() -> bool:
	if output_stock >= MAX_OUTPUT:
		return false
	for k in recipe:
		if ingredients[k] <= 0:
			return false
	return true


func _process(delta: float) -> void:
	_t += delta
	var baking := _can_bake()
	oven_glow.visible = baking and fmod(_t, 0.6) < 0.45
	if baking:
		progress += delta
		if progress >= unit_time():
			progress = 0.0
			for k in recipe:
				ingredients[k] -= 1
				ingredient_piles[k].show_count(ingredients[k])
			output_stock += 1
			output_pile.show_count(output_stock)
	# Engpass-Anzeigen
	var missing := false
	for k in recipe:
		if ingredients[k] == 0:
			missing = true
	oven_alert.visible = missing and output_stock == 0
	if oven_alert.visible:
		oven_alert.position.y = 2.9 + absf(sin(_t * 6.0)) * 0.25
	_update_customers(delta)


# ------------------------------------------------------------ Laufkundschaft

func max_customers() -> int:
	return 3 + game.level("street")


func staffed() -> bool:
	if game.staff_awake("seller", id):
		return true
	return game._in_zone(game.player.position, sell_zone, Vector2(0.9, 0.7))


func _update_customers(delta: float) -> void:
	for c in queue.duplicate():
		if not is_instance_valid(c):
			queue.erase(c)
	for i in queue.size():
		queue[i].target_x = position.x - i * QUEUE_SPACING
	spawn_timer -= delta
	if spawn_timer <= 0.0 and queue.size() < max_customers():
		spawn_timer = 5.5 / (1.0 + 0.4 * game.level("street"))
		_spawn_customer()
	var front = queue[0] if queue.size() > 0 else null
	var waiting: bool = front != null and front.is_at(position.x)
	counter_alert.visible = waiting and display_stock == 0
	if counter_alert.visible:
		counter_alert.position.y = 2.6 + absf(sin(_t * 6.0)) * 0.25
	if not waiting or display_stock == 0 or not staffed():
		serve_timer = SERVE_INTERVAL
		return
	serve_timer -= delta
	if serve_timer > 0.0:
		return
	serve_timer = SERVE_INTERVAL
	display_stock -= 1
	display_pile.show_count(display_stock)
	game.fly_item(product, display_pile.global_position + Vector3(0, 0.4, 0), front.position + Vector3(0, 1.2, 0))
	front.receive(product, unit_price)
	if front.is_done():
		queue.pop_front()
		money_pile.add(front.paid)
		sales += 1
		game.on_shop_sale(self, front.paid)
		front.leave()


func _spawn_customer() -> void:
	var c = StreetCustomerScript.new()
	c.setup(game)
	c.shop = self
	c.order = {product: randi_range(1, 3)}
	c.position = Vector3(-46.0, 0, QUEUE_Z)
	c.target_x = position.x - queue.size() * QUEUE_SPACING
	game.add_child(c)
	queue.append(c)


# -------------------------------------------------------------- Speichern

func save_state() -> Dictionary:
	return {"ing": ingredients.duplicate(), "out": output_stock, "disp": display_stock, "money": money_pile.amount, "sales": sales}


func load_state(d: Dictionary) -> void:
	var ing: Dictionary = d.get("ing", {})
	for k in recipe:
		ingredients[k] = clampi(int(ing.get(k, 0)), 0, MAX_INGREDIENT)
		ingredient_piles[k].show_count(ingredients[k])
	output_stock = clampi(int(d.get("out", 0)), 0, MAX_OUTPUT)
	output_pile.show_count(output_stock)
	display_stock = clampi(int(d.get("disp", 0)), 0, MAX_DISPLAY)
	display_pile.show_count(display_stock)
	money_pile.add(maxf(0.0, float(d.get("money", 0.0))))
	sales = int(d.get("sales", 0))


# --------------------------------------------------------------- Aussehen

func _build() -> void:
	var floor_center := Vector3(0, 0, (FRONT_Z + FRONT_Z + FLOOR_SIZE.y) * 0.5 - position.z)
	var floor_mesh := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = FLOOR_SIZE
	floor_mesh.mesh = fp
	var tint := Color(0.95, 0.85, 0.72) if id == "bakery" else Color(0.92, 0.8, 0.78)
	floor_mesh.material_override = Util.textured_mat(Util.plank_texture(), FLOOR_SIZE / 4.0, tint)
	floor_mesh.position = floor_center + Vector3(0, 0.02, 0)
	add_child(floor_mesh)
	add_child(Util.box(Vector3(FLOOR_SIZE.x + 0.3, 0.06, FLOOR_SIZE.y + 0.3), Color(0.93, 0.86, 0.68), floor_center + Vector3(0, -0.025, 0), 0.2))
	var wall := Color(0.98, 0.93, 0.84) if id == "bakery" else Color(0.97, 0.88, 0.82)
	var accent := Color(0.75, 0.5, 0.25) if id == "bakery" else Color(0.75, 0.25, 0.2)
	var hx := FLOOR_SIZE.x * 0.5
	var fz := FRONT_Z - position.z
	# Vorderwand mit der Theke in der Mitte
	for seg in [[-hx, -1.7], [1.7, hx]]:
		var w: float = seg[1] - seg[0]
		add_child(Util.box(Vector3(w, 1.1, 0.3), wall, Vector3((seg[0] + seg[1]) * 0.5, 0.55, fz), 0.2))
		add_child(Util.box(Vector3(w + 0.05, 0.12, 0.38), accent, Vector3((seg[0] + seg[1]) * 0.5, 1.12, fz), 0.3))
	for side in [-1.0, 1.0]:
		var gx: float = side * (hx + 0.05)
		var z := fz + 0.5
		while z <= fz + FLOOR_SIZE.y - 0.3:
			add_child(Util.box(Vector3(0.18, 0.7, 0.18), Color(0.95, 0.9, 0.75), Vector3(gx, 0.35, z), 0.3))
			z += 1.0
	# Markise über der Theke
	for k in 6:
		var stripe := Util.box(Vector3(0.58, 0.06, 1.0), Color(1, 1, 1) if k % 2 == 0 else accent, Vector3(-1.45 + k * 0.58, 2.0, COUNTER_Z - position.z - 0.5), 0.1)
		stripe.rotation_degrees = Vector3(-18, 0, 0)
		add_child(stripe)
	var sign := Util.billboard_label("BÄCKEREI" if id == "bakery" else "PIZZERIA", 60, Color.WHITE)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.no_depth_test = false
	sign.outline_size = 12
	sign.outline_modulate = accent.darkened(0.2)
	sign.position = Vector3(0, 3.3, fz - 0.2)
	sign.rotation_degrees = Vector3(-20, 0, 0)
	add_child(sign)
	# Theke mit Auslage
	var cz := COUNTER_Z - position.z
	add_child(Util.box(Vector3(3.4, 0.95, 0.8), Color(0.78, 0.55, 0.34), Vector3(0, 0.475, cz), 0.15))
	add_child(Util.box(Vector3(3.6, 0.1, 0.95), Color(0.96, 0.92, 0.82), Vector3(0, 0.99, cz), 0.3))
	display_pile = Pile.new()
	display_pile.setup(product, 30, 5)
	display_pile.position = Vector3(-1.3, 1.05, cz - 0.2)
	display_pile.scale = Vector3.ONE * 0.8
	add_child(display_pile)
	counter_alert = Util.billboard_label("!", 110, Color(1.0, 0.3, 0.25))
	counter_alert.position = Vector3(0, 2.6, cz)
	counter_alert.visible = false
	add_child(counter_alert)
	var dm := Util.zone_marker(Vector2(1.8, 1.3), Color(1, 1, 1))
	dm.position = local(display_zone)
	add_child(dm)
	var dl := Util.floor_label("THEKE", 36, Color(1, 1, 1))
	dl.position = local(display_zone) + Vector3(0, 0.05, 0.95)
	add_child(dl)
	var sm := Util.zone_marker(Vector2(1.8, 1.3), Color(0.45, 0.95, 0.35))
	sm.position = local(sell_zone)
	add_child(sm)
	var sl := Util.floor_label("VERKAUF", 36, Color(0.45, 0.95, 0.35))
	sl.position = local(sell_zone) + Vector3(0, 0.05, 0.95)
	add_child(sl)
	money_pile = MoneyPile.new()
	money_pile.position = Vector3(-3.3, 0, SERVE_Z - position.z)
	add_child(money_pile)
	# Ofen
	var oz := OVEN_Z - position.z
	var brick := Color(0.78, 0.42, 0.3)
	if id == "bakery":
		add_child(Util.box(Vector3(2.6, 1.4, 1.5), brick, Vector3(0, 0.7, oz), 0.2))
		add_child(Util.box(Vector3(2.8, 0.14, 1.7), Color(0.55, 0.35, 0.25), Vector3(0, 1.45, oz), 0.3))
		add_child(Util.box(Vector3(1.2, 0.6, 0.06), Color(0.2, 0.18, 0.18), Vector3(0, 0.75, oz + 0.76), 0.2))
	else:
		add_child(Util.cylinder(1.1, 1.3, 0.7, Color(0.8, 0.74, 0.66), Vector3(0, 0.35, oz), 14))
		add_child(Util.hemisphere(1.15, brick, Vector3(0, 0.7, oz)))
		add_child(Util.box(Vector3(0.8, 0.5, 0.3), Color(0.2, 0.18, 0.18), Vector3(0, 0.95, oz + 0.95), 0.3))
	add_child(Util.box(Vector3(0.4, 1.2, 0.4), brick.darkened(0.1), Vector3(0.7, 1.9, oz - 0.4), 0.2))
	oven_glow = Util.box(Vector3(1.0, 0.4, 0.05), Color(1.0, 0.6, 0.2), Vector3(0, 0.8 if id == "bakery" else 0.95, oz + (0.8 if id == "bakery" else 1.1)), 0.2)
	oven_glow.material_override = Util.mat(Color(1.0, 0.6, 0.2), true)
	oven_glow.visible = false
	add_child(oven_glow)
	oven_alert = Util.billboard_label("!", 110, Color(1.0, 0.3, 0.25))
	oven_alert.position = Vector3(0, 2.9, oz)
	oven_alert.visible = false
	add_child(oven_alert)
	var im := Util.zone_marker(Vector2(1.8, 1.3), Color(1, 1, 1))
	im.position = local(oven_in)
	add_child(im)
	var names: PackedStringArray = []
	for k in recipe:
		names.append(Game.ITEM_NAMES[k].to_upper())
	var il := Util.floor_label(" + ".join(names), 26, Color(1, 1, 1))
	il.position = local(oven_in) + Vector3(-0.2, 0.05, 0.95)
	add_child(il)
	var om := Util.zone_marker(Vector2(1.8, 1.3), Color(0.45, 0.95, 0.35))
	om.position = local(oven_out)
	add_child(om)
	var ol := Util.floor_label(Game.ITEM_NAMES[product].to_upper(), 36, Color(0.45, 0.95, 0.35))
	ol.position = local(oven_out) + Vector3(0, 0.05, 0.95)
	add_child(ol)
	var i := 0
	for k in recipe:
		var p := Pile.new()
		p.setup(k, 8, 1)
		p.position = Vector3(-3.4 + i * 0.6, 0.05, oz - 0.4)
		p.scale = Vector3.ONE * 0.8
		add_child(p)
		ingredient_piles[k] = p
		i += 1
	output_pile = Pile.new()
	output_pile.setup(product, 16, 2)
	output_pile.position = Vector3(1.7, 0.05, oz + 0.2)
	add_child(output_pile)
