class_name Game
extends Node3D
## Hofmarkt – das Herz des Spiels.
## Phase 1: der Hofladen mit Gemüse. Phase 2: der Hofmarkt mit Anbau, Weizen, Mühle, Hühnern, Kühen.
##
## Kreislauf:  Gemüse im Beet ernten -> ins passende Regal räumen -> Kunden holen sich die Ware
##             und zahlen an der Kasse -> Geld einsammeln -> Geld auf Bezahlfelder bringen
##             -> neues Beet mit Regal, Personal, größere Regale ...
## Leere Regale kosten Geld: Kunden warten davor (rotes Ausrufezeichen) und lassen die Ware
## irgendwann weg. Das Personal ist langsamer als der Spieler, Engpässe fängt man selbst ab.

const SAVE_PATH := "user://hofkueche_save.json"
const SAVE_VERSION := 2  # 2 = Hofladen. Ältere Stände gehörten zur alten Pizzeria.

# --- Aufbau der Karte (oben im Bild = -z) ---
const ROAD_Z := -16.6
const SIDEWALK_Z := -14.2
const STORE_CENTER := Vector3(0, 0, -7.0)
const STORE_SIZE := Vector2(14.4, 12.0)  # Hofladen von z = -13 bis z = -1
const ENTRY_DOOR := Vector3(5.0, 0, -12.8)
const EXIT_DOOR := Vector3(-5.6, 0, -12.8)
const SHELF_Z := -5.0
const KASSE_POS := Vector3(-3.0, 0, -9.6)
const QUEUE_SPACING := 1.15
const BED_Z := 1.6
const MAP_X := 10.6
const MIN_Z := -8.9  # weiter nach oben darf der Spieler nicht (dort ist der Kundenbereich)

const VEG := ["tomato", "carrot", "potato", "lettuce"]
const PRODUCTS := ["tomato", "carrot", "potato", "lettuce", "flour", "egg", "milk"]
const ITEM_NAMES := {"tomato": "Tomaten", "carrot": "Karotten", "potato": "Kartoffeln", "lettuce": "Salat", "wheat": "Weizen", "flour": "Mehl", "egg": "Eier", "milk": "Milch", "bread": "Brot", "pizza": "Pizza"}
const BASE_PRICE := {"tomato": 4.0, "carrot": 6.0, "potato": 8.0, "lettuce": 11.0, "flour": 14.0, "egg": 18.0, "milk": 24.0}
const SHELF_X := {"tomato": -1.65, "carrot": 1.65, "potato": -4.95, "lettuce": 4.95, "flour": 9.15, "egg": 12.45, "milk": 15.75}
const BED_X := {"tomato": -2.5, "carrot": 2.5, "potato": -7.5, "lettuce": 7.5}
## Welches Upgrade ein Produkt freischaltet (Tomaten gibt es von Anfang an).
const PRODUCT_UPGRADE := {"tomato": "", "carrot": "carrot", "potato": "potato", "lettuce": "lettuce", "flour": "hofmarkt", "egg": "chicken", "milk": "cow"}

# --- Phase 2: Anbau rechts am Laden und Hof dahinter ---
const ANNEX_CENTER := Vector3(12.3, 0, -7.0)
const ANNEX_SIZE := Vector2(10.2, 12.0)
const WHEAT_POS := Vector3(13.3, 0, 1.6)
const STATION_POS := {"mill": Vector3(20.5, 0, -4.4), "chicken": Vector3(20.5, 0, 1.6), "cow": Vector3(20.5, 0, 7.8)}
const STATION_UPGRADE := {"mill": "hofmarkt", "chicken": "chicken", "cow": "cow"}
const HOF_MAP_X := 25.4

## Ziele: Phase 1 = alle Gemüse-Regale und 100 zufriedene Kunden,
## Phase 2 = alle sieben Regale und insgesamt 300 zufriedene Kunden.
const GOAL_CUSTOMERS := 150
const GOAL_CUSTOMERS_2 := 450

# Phase 3: Ladenzeile links an der Straße
const SHOP_POS := {"bakery": Vector3(-17.5, 0, -8.5), "pizzeria": Vector3(-27.5, 0, -8.5)}
const SHOP_MAP_X := {"bakery": 21.6, "pizzeria": 31.6}
const GOAL_SHOP_SALES := 150

## Alle Upgrades. "req" = welche Upgrades (mit Mindeststufe) vorher gekauft sein müssen.
## "titles" = eigener Name pro Stufe. Jedes neue Personal schaltet gleichzeitig eine neue
## Ware frei, die man erst wieder selbst ernten muss.
const UPGRADES := {
	"capacity": {"title": "Größerer Korb", "max": 10, "base": 12.0, "growth": 1.7, "pos": Vector3(-8.8, 0, -3.4), "req": {}},
	"carrot": {"title": "Karotten: Beet und Regal", "max": 1, "base": 45.0, "growth": 1.0, "pos": Vector3(2.5, 0, 3.0), "req": {"capacity": 1}},
	"cashier": {"title": "Kassiererin", "max": 1, "base": 120.0, "growth": 1.0, "pos": Vector3(-8.8, 0, -9.4), "req": {"carrot": 1}},
	"gardener": {"title": "Gartenhilfe", "titles": ["Gärtner", "Zweiter Gärtner", "Erntemaschine"], "max": 3, "base": 260.0, "growth": 3.2, "pos": Vector3(-11.8, 0, -3.4), "req": {"cashier": 1}},
	"potato": {"title": "Kartoffeln: Beet und Regal", "max": 1, "base": 400.0, "growth": 1.0, "pos": Vector3(-7.5, 0, 3.0), "req": {"cashier": 1}},
	"shelf_size": {"title": "Größere Regale", "max": 5, "base": 180.0, "growth": 2.1, "pos": Vector3(-11.8, 0, -6.4), "req": {"potato": 1}},
	"customers": {"title": "Hofschild: mehr Kundschaft", "max": 5, "base": 220.0, "growth": 2.2, "pos": Vector3(-11.8, 0, -9.4), "req": {"cashier": 1}},
	"beds": {"title": "Beete vergrößern", "max": 3, "base": 500.0, "growth": 2.4, "pos": Vector3(-8.8, 0, -0.4), "req": {"gardener": 1}},
	"lettuce": {"title": "Salat: Beet und Regal", "max": 1, "base": 1200.0, "growth": 1.0, "pos": Vector3(7.5, 0, 3.0), "req": {"gardener": 1, "shelf_size": 1}},
	"dog": {"title": "Hofhund: verscheucht Krähen", "max": 1, "base": 900.0, "growth": 1.0, "pos": Vector3(-11.8, 0, -0.4), "req": {"beds": 1}},
	"prices": {"title": "Bio-Qualität (+25% Preis)", "max": 8, "base": 900.0, "growth": 2.3, "pos": Vector3(-8.8, 0, -6.4), "req": {"potato": 1}},
	# --- Phase 2 (erscheint erst, wenn Phase 1 geschafft ist) ---
	"hofmarkt": {"title": "Hofmarkt-Anbau: Weizenfeld, Mühle, Mehl", "max": 1, "base": 2500.0, "growth": 1.0, "pos": Vector3(13.3, 0, 3.0), "req": {}},
	"chicken": {"title": "Hühnerstall: Eier", "max": 1, "base": 3500.0, "growth": 1.0, "pos": Vector3(20.5, 0, 1.6), "req": {"hofmarkt": 1}},
	"mill_speed": {"title": "Mühle schneller", "max": 5, "base": 1500.0, "growth": 2.1, "pos": Vector3(24.0, 0, -0.6), "req": {"hofmarkt": 1}},
	"farmhand": {"title": "Hofhelfer (Weizen)", "max": 1, "base": 2800.0, "growth": 1.0, "pos": Vector3(24.0, 0, -3.6), "req": {"chicken": 1}},
	"cow": {"title": "Kuhstall: Milch", "max": 1, "base": 4500.0, "growth": 1.0, "pos": Vector3(20.5, 0, 7.8), "req": {"farmhand": 1}},
	"animals": {"title": "Mehr Tiere", "max": 5, "base": 3000.0, "growth": 2.2, "pos": Vector3(24.0, 0, 2.4), "req": {"chicken": 1}},
	"stocker": {"title": "Auffüller", "titles": ["Regal-Auffüller", "Zweiter Regal-Auffüller"], "max": 2, "base": 5000.0, "growth": 2.5, "pos": Vector3(24.0, 0, 5.4), "req": {"cow": 1}},
	# --- Phase 3: Ladenzeile (erscheint erst, wenn der Hofmarkt fertig ist) ---
	"bakery": {"title": "Bäckerei: Brot aus Mehl und Eiern", "max": 1, "base": 8000.0, "growth": 1.0, "pos": Vector3(-17.5, 0, -9.0), "req": {}},
	"bakery_seller": {"title": "Verkäuferin Bäckerei", "max": 1, "base": 5000.0, "growth": 1.0, "pos": Vector3(-20.1, 0, -9.0), "req": {"bakery": 1}},
	"bakery_baker": {"title": "Bäcker (Ofen zur Theke)", "max": 1, "base": 7000.0, "growth": 1.0, "pos": Vector3(-14.9, 0, -9.0), "req": {"bakery_seller": 1}},
	"oven_speed": {"title": "Öfen schneller", "max": 4, "base": 6000.0, "growth": 2.0, "pos": Vector3(-19.5, 0, -2.8), "req": {"bakery": 1}},
	"courier": {"title": "Lieferhelfer", "titles": ["Lieferhelfer (Zutaten)", "Zweiter Lieferhelfer"], "max": 2, "base": 9000.0, "growth": 2.2, "pos": Vector3(-15.5, 0, -2.8), "req": {"bakery_baker": 1}},
	"pizzeria": {"title": "Pizzeria: Mehl, Tomaten, Milch", "max": 1, "base": 12000.0, "growth": 1.0, "pos": Vector3(-27.5, 0, -9.0), "req": {"bakery_seller": 1}},
	"pizza_seller": {"title": "Verkäufer Pizzeria", "max": 1, "base": 9000.0, "growth": 1.0, "pos": Vector3(-30.1, 0, -9.0), "req": {"pizzeria": 1}},
	"pizza_baker": {"title": "Pizzabäcker", "max": 1, "base": 12000.0, "growth": 1.0, "pos": Vector3(-24.9, 0, -9.0), "req": {"pizza_seller": 1}},
	"street": {"title": "Straßenwerbung: mehr Laufkundschaft", "max": 3, "base": 8000.0, "growth": 2.3, "pos": Vector3(-25.5, 0, -2.8), "req": {"pizzeria": 1}},
}

var money := 0.0
var levels := {}
var tile_paid := {}
var total_sales := 0
var happy_customers := 0
var old_save_found := false

var player: Player
var hud: Hud
var camera: Camera3D
var money_pile: MoneyPile
var helpers: Array[Helper] = []
var tiles := {}
var beds := {}      # Ware -> Field
var shelves := {}   # Ware -> Regal (shelf.gd)
var shoppers: Array = []
var checkout_queue: Array = []
var cash_zone := Vector3.ZERO
var spawn_timer := 1.0
var pay_timer := 0.0
var save_timer := 0.0
var autopilot_input := Vector2.ZERO
var goal_announced := false
var goal2_announced := false
var goal3_announced := false
var shops := {}      # id -> Fachladen (specialty_shop.gd)
var shop_sales := 0
var crows: Array = []
var crow_timer := 30.0
var crows_scared := 0
var dog: Node3D
var bus_timer := 150.0
var bus_guests := 0
var wheat_field: Field
var stations := {}  # id -> Station (producer.gd)
var annex: Node3D
var store_east_rail: Node3D

const ShelfScript := preload("res://scripts/shelf.gd")
const ShopperScript := preload("res://scripts/shopper.gd")
const ProducerScript := preload("res://scripts/producer.gd")
const SpecialtyShopScript := preload("res://scripts/specialty_shop.gd")
const CrowScript := preload("res://scripts/crow.gd")
const DogScript := preload("res://scripts/dog.gd")

var smoke_test := false
var balance_mode := false
var screenshot_dir := ""
var shot_time := 0.0
var shot_index := 0
var smoke_time := 0.0
var smoke_phase := 0
var smoke_woken := 0


func _ready() -> void:
	randomize()
	smoke_test = "--smoke" in OS.get_cmdline_user_args()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--screenshots="):
			screenshot_dir = arg.substr(14)
			smoke_test = true
	var balance := "--balance" in OS.get_cmdline_user_args()
	var balance2 := "--balance2" in OS.get_cmdline_user_args()
	var balance3 := "--balance3" in OS.get_cmdline_user_args()
	if balance3:
		# Testspieler startet direkt in Phase 3 (Hofmarkt fertig ausgebaut, Geld bei null)
		balance = true
		levels = {"capacity": 10, "carrot": 1, "cashier": 1, "gardener": 3, "potato": 1, "shelf_size": 4, "customers": 4, "beds": 3, "lettuce": 1, "prices": 4, "hofmarkt": 1, "chicken": 1, "mill_speed": 3, "farmhand": 1, "cow": 1, "animals": 3, "stocker": 2}
		happy_customers = GOAL_CUSTOMERS_2
		goal_announced = true
		goal2_announced = true
	elif balance2:
		# Testspieler startet direkt in Phase 2 (Phase 1 ist fertig ausgebaut, Geld bei null)
		balance = true
		levels = {"capacity": 10, "carrot": 1, "cashier": 1, "gardener": 3, "potato": 1, "shelf_size": 3, "customers": 3, "beds": 2, "lettuce": 1, "prices": 2}
		happy_customers = GOAL_CUSTOMERS
		goal_announced = true
	if balance:
		smoke_test = true
	if smoke_test:
		Engine.time_scale = 4.0
		print("Selbsttest gestartet")
		if not _test_save_safety():
			print("SMOKE_TEST_FAIL Sicheres Speichern funktioniert nicht")
			get_tree().quit(1)
		else:
			print("Selbsttest: Sicheres Speichern OK")
	else:
		_load_game()
	_build_world()
	player = Player.new()
	player.setup(self)
	player.position = Vector3(-1.0, 0, -2.4)
	add_child(player)
	camera = Camera3D.new()
	camera.rotation_degrees = Vector3(-52, 0, 0)
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = 12.5
	camera.far = 80.0
	add_child(camera)
	camera.position = player.position + _camera_offset()
	hud = Hud.new()
	hud.setup(self)
	add_child(hud)
	_apply_levels()
	_refresh_tiles()
	if old_save_found:
		hud.show_message("Willkommen im neuen Hofladen! Die alte Pizzeria ist Geschichte, es geht frisch los.", 6.0)
	if balance:
		Engine.time_scale = 6.0
		var bot: Node = preload("res://scripts/balance_bot.gd").new()
		bot.set("game", self)
		add_child(bot)
		balance_mode = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		save_game()


func _process(delta: float) -> void:
	camera.position = camera.position.lerp(player.position + _camera_offset(), 1.0 - exp(-6.0 * delta))
	player.capacity = 8 + 4 * level("capacity")
	_carrier_interact(player, delta)
	for h in helpers:
		_carrier_interact(h, delta)
	_player_only(delta)
	_update_shoppers(delta)
	_update_checkout(delta)
	_update_events(delta)
	save_timer += delta
	if save_timer > 10.0:
		save_timer = 0.0
		save_game()
	if screenshot_dir != "":
		_screenshot_step(delta)
	elif smoke_test and not balance_mode:
		_smoke_step(delta)


func _camera_offset() -> Vector3:
	return Vector3(0, 22.0, 17.2)


func clamp_to_map(p: Vector3) -> Vector3:
	var max_z := BED_Z + 1.2
	for kind in beds:
		if beds[kind].visible:
			max_z = maxf(max_z, BED_Z + beds[kind].size_z() + 1.2)
	if wheat_field.visible:
		max_z = maxf(max_z, WHEAT_POS.z + wheat_field.size_z() + 1.2)
	for sid in stations:
		if stations[sid].visible:
			max_z = maxf(max_z, stations[sid].output_zone.z + 1.0)
	var min_x := -MAP_X
	var max_x := HOF_MAP_X if level("hofmarkt") > 0 else MAP_X
	for sid in shops:
		if level(sid) > 0:
			min_x = minf(min_x, -SHOP_MAP_X[sid])
	# Jedes Bezahlfeld muss erreichbar sein.
	for id in tiles:
		var tp: Vector3 = tiles[id].position
		max_z = maxf(max_z, tp.z + 1.3)
		min_x = minf(min_x, tp.x - 1.3)
		max_x = maxf(max_x, tp.x + 1.3)
	# In den Fachläden darf man bis hinter die Verkaufstheke (weicher Übergang).
	var min_z := MIN_Z
	if level("bakery") > 0:
		min_z = lerpf(MIN_Z, -11.7, clampf((-12.6 - p.x) / 0.8, 0.0, 1.0))
	return Vector3(clampf(p.x, min_x, max_x), p.y, clampf(p.z, min_z, max_z))


## Alle Waren, die gerade verkauft werden.
func products() -> Array[String]:
	var list: Array[String] = []
	for kind in PRODUCTS:
		var u: String = PRODUCT_UPGRADE[kind]
		if u == "" or level(u) > 0:
			list.append(kind)
	return list


## Alle Beete, die gerade bepflanzt sind.
func active_fields() -> Array[Field]:
	var list: Array[Field] = []
	for kind in products():
		if beds.has(kind):
			list.append(beds[kind])
	if level("hofmarkt") > 0:
		list.append(wheat_field)
	return list


## Ware, deren Regal am leersten ist (und deren Beet etwas Reifes hat). "" = nichts zu tun.
func emptiest_shelf_kind(prefer := "") -> String:
	if prefer != "" and shelves.has(prefer) and shelves[prefer].visible and shelves[prefer].accepts():
		return prefer
	var best := ""
	var best_ratio := 2.0
	for kind in products():
		if not beds.has(kind):
			continue
		var sh = shelves[kind]
		if not sh.accepts() or beds[kind].grown_count == 0:
			continue
		if sh.fill_ratio() < best_ratio:
			best_ratio = sh.fill_ratio()
			best = kind
	return best


## Station, die am dringendsten Weizen braucht (für den Hofhelfer und den Testspieler).
func station_needing_input():
	var best = null
	for sid in stations:
		var st = stations[sid]
		if not st.visible or not st.wants_input():
			continue
		if best == null or st.input_stock < best.input_stock:
			best = st
	return best


## Station mit fertiger Ware, deren Regal am leersten ist (für den Regal-Auffüller).
func station_for_stocker():
	var best = null
	var best_ratio := 2.0
	for sid in stations:
		var st = stations[sid]
		if not st.visible or st.output_stock == 0:
			continue
		var sh = shelves[st.output_kind]
		if not sh.accepts():
			continue
		if sh.fill_ratio() < best_ratio:
			best_ratio = sh.fill_ratio()
			best = st
	return best


# ------------------------------------------------------------ Werte & Stufen

func level(id: String) -> int:
	return int(levels.get(id, 0))


func price(kind: String) -> float:
	return BASE_PRICE[kind] * (1.0 + 0.25 * level("prices"))


func helper_capacity() -> int:
	return 4 + level("capacity") / 2


## Gärtner tragen weniger, damit der Spieler im Hofladen gebraucht wird.
func gardener_capacity() -> int:
	return 2 + level("capacity") / 4


func harvester_capacity() -> int:
	return 14 + level("capacity")


func harvester_speed() -> float:
	return 5.0


func upgrade_cost(id: String) -> float:
	var u: Dictionary = UPGRADES[id]
	return ceilf(u["base"] * pow(u["growth"], level(id)))


func upgrade_title(id: String) -> String:
	var u: Dictionary = UPGRADES[id]
	var t: String = u["title"]
	if u.has("titles"):
		return u["titles"][mini(level(id), u["titles"].size() - 1)]
	if u["max"] > 1:
		t += "  %d/%d" % [level(id) + 1, u["max"]]
	return t


func _is_unlocked(id: String) -> bool:
	var u: Dictionary = UPGRADES[id]
	if level(id) >= u["max"]:
		return false
	if id == "hofmarkt" and not phase_done():
		return false
	if id == "bakery" and not phase2_done():
		return false
	var req: Dictionary = u["req"]
	for r in req:
		if level(r) < req[r]:
			return false
	return true


## Ist Phase 1 geschafft? (alle Gemüse-Regale gebaut und genug zufriedene Kunden)
func phase_done() -> bool:
	for kind in VEG:
		if not products().has(kind):
			return false
	return happy_customers >= GOAL_CUSTOMERS


## Ist Phase 2 geschafft? (alle sieben Regale und insgesamt genug zufriedene Kunden)
func phase2_done() -> bool:
	return products().size() == PRODUCTS.size() and happy_customers >= GOAL_CUSTOMERS_2


## Ist Phase 3 geschafft? (Bäckerei und Pizzeria stehen und genug an der Theke verkauft)
func phase3_done() -> bool:
	return level("bakery") > 0 and level("pizzeria") > 0 and shop_sales >= GOAL_SHOP_SALES


## Text für die Ziel-Anzeige oben links.
func goal_text() -> String:
	if phase3_done():
		return "Ladenzeile fertig!  Die Einkaufsstraße kommt bald."
	if phase2_done():
		var n := int(level("bakery") > 0) + int(level("pizzeria") > 0)
		return "Ziel: %d/2 Läden  ·  %d/%d Kunden an der Theke" % [n, mini(shop_sales, GOAL_SHOP_SALES), GOAL_SHOP_SALES]
	if phase_done():
		return "Ziel: %d/%d Regale  ·  %d/%d zufriedene Kunden" % [products().size(), PRODUCTS.size(), mini(happy_customers, GOAL_CUSTOMERS_2), GOAL_CUSTOMERS_2]
	var veg := 0
	for kind in VEG:
		if products().has(kind):
			veg += 1
	return "Ziel: %d/%d Regale  ·  %d/%d zufriedene Kunden" % [veg, VEG.size(), mini(happy_customers, GOAL_CUSTOMERS), GOAL_CUSTOMERS]


# ------------------------------------------------------------------ Kaufen

func buy_upgrade(id: String) -> void:
	levels[id] = level(id) + 1
	if tiles.has(id):
		celebrate(tiles[id].position)
	match id:
		"carrot", "potato", "lettuce":
			_apply_products()
			hud.show_message("Neues Regal: %s!" % ITEM_NAMES[id], 2.5)
		"hofmarkt", "chicken", "cow":
			_apply_products()
			var kind: String = {"hofmarkt": "flour", "chicken": "egg", "cow": "milk"}[id]
			hud.show_message("Neues Regal: %s!" % ITEM_NAMES[kind], 2.5)
		"farmhand", "stocker", "bakery_seller", "bakery_baker", "pizza_seller", "pizza_baker", "courier":
			_sync_staff()
		"bakery", "pizzeria":
			_apply_products()
			hud.show_message("%s eröffnet! Die Leute kommen über den Gehweg." % ("Bäckerei" if id == "bakery" else "Pizzeria"), 3.0)
		"beds":
			_apply_products()
		"shelf_size":
			for kind in shelves:
				shelves[kind].refresh()
		"gardener", "cashier":
			_sync_staff()
		"dog":
			_sync_dog()
			hud.show_message("Der Hofhund passt jetzt auf die Beete auf.", 2.5)
	_refresh_tiles()
	save_game()


func _refresh_tiles() -> void:
	for id in UPGRADES:
		var show_tile := _is_unlocked(id)
		if show_tile and not tiles.has(id):
			var t := PayTile.new()
			t.setup(self, id)
			t.paid = float(tile_paid.get(id, 0.0))
			t.position = UPGRADES[id]["pos"]
			add_child(t)
			tiles[id] = t
		elif not show_tile and tiles.has(id):
			tiles[id].queue_free()
			tiles.erase(id)
		elif show_tile:
			tiles[id].refresh()


func _apply_levels() -> void:
	_apply_products()
	for kind in _saved_shelves:
		if shelves.has(kind):
			var sh = shelves[kind]
			sh.stock = clampi(int(_saved_shelves[kind]), 0, sh.capacity())
			sh.refresh()
	for sid in _saved_stations:
		if stations.has(sid) and typeof(_saved_stations[sid]) == TYPE_ARRAY and _saved_stations[sid].size() == 2:
			var st = stations[sid]
			st.input_stock = clampi(int(_saved_stations[sid][0]), 0, st.MAX_INPUT) if st.input_kind != "" else 0
			st.output_stock = clampi(int(_saved_stations[sid][1]), 0, st.MAX_OUTPUT)
			if st.input_pile != null:
				st.input_pile.show_count(st.input_stock)
			st.output_pile.show_count(st.output_stock)
	for sid in _saved_shops:
		if shops.has(sid) and typeof(_saved_shops[sid]) == TYPE_DICTIONARY:
			shops[sid].load_state(_saved_shops[sid])
	if _saved_pile > 0.0:
		money_pile.add(_saved_pile)
	_sync_staff()
	_sync_dog()


## Beete und Regale passend zu den gekauften Waren ein- oder ausblenden.
func _apply_products() -> void:
	var open := products()
	for kind in PRODUCTS:
		var on := open.has(kind)
		var nodes: Array = [shelves[kind]]
		if beds.has(kind):
			nodes.append(beds[kind])
		for node in nodes:
			_set_active(node, on)
		if on and beds.has(kind) and beds[kind].rows != beds[kind].base_rows + beds[kind].rows_per_level * level("beds"):
			beds[kind].set_level(level("beds"))
	var hof := level("hofmarkt") > 0
	_set_active(annex, hof)
	_set_active(wheat_field, hof)
	store_east_rail.visible = not hof
	if hof and wheat_field.rows != wheat_field.base_rows + wheat_field.rows_per_level * level("beds"):
		wheat_field.set_level(level("beds"))
	for sid in stations:
		_set_active(stations[sid], level(STATION_UPGRADE[sid]) > 0)
	for sid in shops:
		_set_active(shops[sid], level(sid) > 0)


func _set_active(node: Node3D, on: bool) -> void:
	node.visible = on
	node.process_mode = Node.PROCESS_MODE_INHERIT if on else Node.PROCESS_MODE_DISABLED


## Personal passend zu den Stufen aufstellen.
## Gartenhilfe: Stufe 1 und 2 sind Gärtner, Stufe 3 bringt zusätzlich eine Erntemaschine.
func _sync_staff() -> void:
	var want := {
		"gardener:": mini(level("gardener"), 2), "veg_harvester:": 1 if level("gardener") >= 3 else 0,
		"cashier:": level("cashier"), "farmhand:": level("farmhand"), "stocker:": level("stocker"),
		"seller:bakery": level("bakery_seller"), "baker:bakery": level("bakery_baker"),
		"seller:pizzeria": level("pizza_seller"), "baker:pizzeria": level("pizza_baker"),
		"courier:": level("courier"),
	}
	var have := {}
	for key in want:
		have[key] = 0
	for h: Helper in helpers.duplicate():
		var key := h.role + ":" + h.shop_id
		if have.has(key) and have[key] < want[key]:
			have[key] += 1
		else:
			helpers.erase(h)
			h.queue_free()
	for key in want:
		var parts: PackedStringArray = key.split(":")
		for k in want[key] - have[key]:
			_spawn_helper(parts[0], parts[1])


func _spawn_helper(role: String, shop_id := "") -> void:
	var h := Helper.new()
	h.setup_role(self, role)
	h.shop_id = shop_id
	match role:
		"seller":
			h.position = shops[shop_id].sell_zone
		"baker":
			h.position = shops[shop_id].oven_out
		"courier":
			h.position = SHOP_POS["bakery"] + Vector3(2.0, 0, 4.0)
		"gardener", "veg_harvester":
			h.position = Vector3(randf_range(-3, 3), 0, BED_Z - 0.6)
		"cashier":
			h.position = cash_zone
		"farmhand":
			h.position = WHEAT_POS + Vector3(0, 0, -0.6)
		"stocker":
			h.position = ANNEX_CENTER + Vector3(0, 0, 3.5)
	add_child(h)
	helpers.append(h)


# ------------------------------------------------------- Abgeben & Abholen

func _in_zone(p: Vector3, center: Vector3, half: Vector2) -> bool:
	return absf(p.x - center.x) <= half.x and absf(p.z - center.z) <= half.y


func _carrier_interact(c: Carrier, delta: float) -> void:
	if c.can_harvest and not c.is_full():
		for f in active_fields():
			if f.covers(c.position) and (c.harvest_only == "" or c.harvest_only == f.kind):
				f.harvest_near(c)
	c.transfer_timer -= delta
	if c.transfer_timer > 0.0:
		return
	var role := (c as Helper).role if c is Helper else "player"
	if role in ["player", "baker", "courier"] and _shop_interact(c, role):
		return
	if role in ["player", "farmhand", "stocker", "courier"]:
		for sid in stations:
			var st = stations[sid]
			if not st.visible:
				continue
			if role != "stocker" and _in_zone(c.position, st.input_zone, Vector2(0.9, 0.7)) and c.has_item(st.input_kind) and st.wants_input():
				c.take_item(st.input_kind)
				fly_item(st.input_kind, c.position + Vector3(0, 1.0, 0), st.input_pile.global_position + Vector3(0, 0.4, 0))
				st.put_input()
				c.transfer_timer = Carrier.TRANSFER_INTERVAL
				return
			if role == "courier" and (c as Helper).target_station != st:
				continue
			if role != "farmhand" and _in_zone(c.position, st.output_zone, Vector2(0.9, 0.7)) and not c.is_full() and st.output_stock > 0:
				st.take_output()
				fly_item(st.output_kind, st.output_pile.global_position + Vector3(0, 0.3, 0), c.position + Vector3(0, 1.0, 0))
				c.add_item(st.output_kind)
				c.transfer_timer = Carrier.TRANSFER_INTERVAL
				return
	if role in ["courier", "baker"]:
		return
	for kind in products():
		var sh = shelves[kind]
		if _in_zone(c.position, sh.drop_zone, Vector2(1.1, 0.75)) and c.has_item(kind) and sh.accepts():
			c.take_item(kind)
			fly_item(kind, c.position + Vector3(0, 1.0, 0), sh.global_position + Vector3(0, 1.0, 0))
			sh.put()
			c.transfer_timer = Carrier.TRANSFER_INTERVAL
			return


## Ofen füllen, fertige Ware abholen und in die Theke legen (Fachläden).
func _shop_interact(c: Carrier, role: String) -> bool:
	for sid in shops:
		var shop = shops[sid]
		if not shop.visible:
			continue
		if role != "baker" and _in_zone(c.position, shop.oven_in, Vector2(0.9, 0.7)):
			for k in shop.recipe:
				if c.has_item(k) and shop.wants(k):
					c.take_item(k)
					fly_item(k, c.position + Vector3(0, 1.0, 0), shop.ingredient_piles[k].global_position + Vector3(0, 0.4, 0))
					shop.put_ingredient(k)
					c.transfer_timer = Carrier.TRANSFER_INTERVAL
					return true
		if role != "courier" and (role != "baker" or (c as Helper).shop_id == sid):
			if _in_zone(c.position, shop.oven_out, Vector2(0.9, 0.7)) and not c.is_full() and shop.output_stock > 0:
				shop.take_output()
				fly_item(shop.product, shop.output_pile.global_position + Vector3(0, 0.3, 0), c.position + Vector3(0, 1.0, 0))
				c.add_item(shop.product)
				c.transfer_timer = Carrier.TRANSFER_INTERVAL
				return true
			if _in_zone(c.position, shop.display_zone, Vector2(0.9, 0.7)) and c.has_item(shop.product) and shop.display_accepts():
				c.take_item(shop.product)
				fly_item(shop.product, c.position + Vector3(0, 1.0, 0), shop.display_pile.global_position + Vector3(0, 0.3, 0))
				shop.put_display()
				c.transfer_timer = Carrier.TRANSFER_INTERVAL
				return true
	return false


## Wer gerade am dringendsten Zutaten braucht und wo es sie gibt (für den Lieferhelfer).
## Gibt {shop, kind, station} zurück oder ein leeres Dictionary.
func courier_job(me = null) -> Dictionary:
	var taken := []
	for h in helpers:
		if h != me and h.role == "courier" and not h.job.is_empty():
			taken.append(str(h.job["shop"].id) + h.job["kind"])
	var best := {}
	var best_stock := 999
	for sid in shops:
		var shop = shops[sid]
		if not shop.visible:
			continue
		for k in shop.recipe:
			if not shop.wants(k) or shop.ingredients[k] >= best_stock or taken.has(str(shop.id) + k):
				continue
			var source = null
			if k == "tomato":
				if beds["tomato"].grown_count == 0:
					continue
			else:
				for st_id in stations:
					var st = stations[st_id]
					if st.visible and st.output_kind == k and st.output_stock > 0:
						source = st
				if source == null:
					continue
			best_stock = shop.ingredients[k]
			best = {"shop": shop, "kind": k, "station": source}
	return best


## Ist jemand mit dieser Aufgabe da und wach?
func staff_awake(role: String, shop_id := "") -> bool:
	for h in helpers:
		if h.role == role and h.shop_id == shop_id and not h.asleep:
			return true
	return false


## Ab der Ladenzeile werden Mitarbeiter ab und zu müde und schlafen ein.
func sleep_enabled() -> bool:
	return level("bakery") > 0


func on_shop_sale(shop, value: float) -> void:
	shop_sales += 1
	popup_text(shop.money_pile.global_position, "+$" + Util.money_text(value), Color(0.6, 1.0, 0.5))
	if phase3_done() and not goal3_announced:
		goal3_announced = true
		hud.show_message("Ladenzeile fertig! Als Nächstes kommt die Einkaufsstraße.", 5.0)
		celebrate(player.position)


func _collect_pile(pile: MoneyPile) -> void:
	if pile.amount > 0.0 and _in_zone(player.position, pile.global_position, Vector2(1.7, 1.5)):
		var got := pile.collect()
		money += got
		popup_text(player.position, "+$" + Util.money_text(got), Color(0.6, 1.0, 0.5))


func _player_only(delta: float) -> void:
	_collect_pile(money_pile)
	for sid in shops:
		if shops[sid].visible:
			_collect_pile(shops[sid].money_pile)
	var standing_on: PayTile = null
	for id in tiles:
		var t: PayTile = tiles[id]
		if standing_on == null and t.contains(player.position):
			standing_on = t
		else:
			t.reset_wait()
	if standing_on != null:
		standing_on.pay_step(delta)


# ------------------------------------------------------------------ Kunden

func max_shoppers() -> int:
	return 4 + level("customers") + products().size()


func _update_shoppers(delta: float) -> void:
	for s in shoppers.duplicate():
		if not is_instance_valid(s) or s.state == s.State.GONE:
			shoppers.erase(s)
	var inside := 0
	for s in shoppers:
		if s.state != s.State.EXIT:
			inside += 1
	spawn_timer -= delta
	if spawn_timer <= 0.0 and inside < max_shoppers():
		spawn_timer = 2.2 / (1.0 + 0.3 * level("customers"))
		_spawn_shopper()


func _spawn_shopper() -> void:
	var kinds := products()
	kinds.shuffle()
	var variety := mini(kinds.size(), randi_range(1, 3))
	var list := {}
	for i in randi_range(1, 3 + level("customers")):
		var k: String = kinds[i % variety]
		list[k] = list.get(k, 0) + 1
	var s = ShopperScript.new()
	s.setup(self)
	s.set_list(list)
	s.position = Vector3(18.0, 0, SIDEWALK_Z)
	add_child(s)
	shoppers.append(s)


func join_queue(s) -> void:
	checkout_queue.append(s)


func on_shopper_left_empty(_s) -> void:
	pass


## Ist die Kasse besetzt? Entweder durch Personal oder weil der Spieler dort steht.
func register_staffed() -> bool:
	return staff_awake("cashier") or _in_zone(player.position, cash_zone, Vector2(0.9, 0.7))


func _update_checkout(delta: float) -> void:
	for i in checkout_queue.size():
		checkout_queue[i].queue_spot = KASSE_POS + Vector3(i * QUEUE_SPACING, 0, -1.05)
	if checkout_queue.is_empty():
		return
	var front = checkout_queue[0]
	if not register_staffed() or not front.is_waiting_at(front.queue_spot):
		pay_timer = 0.5
		return
	pay_timer -= delta
	if pay_timer > 0.0:
		return
	pay_timer = 0.5
	checkout_queue.pop_front()
	money_pile.add(front.paid)
	total_sales += 1
	if front.missed == 0:
		happy_customers += 1
	popup_text(money_pile.position, "+$" + Util.money_text(front.paid), Color(0.6, 1.0, 0.5))
	front.paid_and_leave()
	if phase_done() and not goal_announced:
		goal_announced = true
		hud.show_message("Hofladen fertig! Rechts wartet der Hofmarkt-Anbau.", 5.0)
		celebrate(player.position)
	if phase2_done() and not goal2_announced:
		goal2_announced = true
		hud.show_message("Hofmarkt fertig! Als Nächstes kommt die Ladenzeile.", 5.0)
		celebrate(player.position)


# ------------------------------------------------- Leben im Hof: Krähen, Bus

func _sync_dog() -> void:
	if level("dog") > 0 and dog == null:
		dog = DogScript.new()
		dog.setup(self)
		dog.position = player.position + Vector3(1.0, 0, 1.0)
		add_child(dog)


## Wie viele Krähen gleichzeitig kommen dürfen (mehr, je größer der Hof ist).
func max_crows() -> int:
	if level("gardener") == 0:
		return 0
	return 1 + int(level("hofmarkt") > 0) + int(level("bakery") > 0)


func _update_events(delta: float) -> void:
	for c in crows.duplicate():
		if not is_instance_valid(c):
			crows.erase(c)
	crow_timer -= delta
	if crow_timer <= 0.0:
		crow_timer = randf_range(30.0, 55.0)
		if crows.size() < max_crows():
			spawn_crow()
	if level("customers") > 0:
		bus_timer -= delta
		if bus_timer <= 0.0:
			bus_timer = randf_range(200.0, 320.0)
			spawn_bus()


func spawn_crow() -> void:
	var options: Array = []
	for f in active_fields():
		if f.grown_count > 6:
			options.append(f)
	if options.is_empty():
		return
	var f: Field = options[randi() % options.size()]
	var c = CrowScript.new()
	c.setup(self, f)
	c.position = f.position + Vector3(randf_range(-8, 8), 9.0, randf_range(-10, -4))
	add_child(c)
	crows.append(c)


func on_crow_scared(_c) -> void:
	crows_scared += 1


## Ein Reisebus hält an der Straße, und viele Gäste kommen auf einmal in den Hofladen.
func spawn_bus() -> void:
	var bus := Node3D.new()
	var yellow := Color(0.98, 0.78, 0.25)
	bus.add_child(Util.box(Vector3(6.0, 1.7, 1.9), yellow, Vector3(0, 1.15, 0), 0.25))
	bus.add_child(Util.box(Vector3(6.05, 0.5, 1.95), Color(0.95, 0.95, 0.95), Vector3(0, 0.45, 0), 0.2))
	for i in 5:
		bus.add_child(Util.box(Vector3(0.85, 0.55, 0.05), Color(0.6, 0.85, 1.0), Vector3(-2.2 + i * 1.1, 1.45, 0.96), 0.2))
	for x in [-2.0, 2.0]:
		for z in [-0.9, 0.9]:
			var w := Util.cylinder(0.38, 0.38, 0.22, Color(0.15, 0.15, 0.17), Vector3(x, 0.38, z), 12)
			w.rotation_degrees = Vector3(90, 0, 0)
			bus.add_child(w)
	var lbl := Util.floor_label("REISEBUS", 40, Color(0.35, 0.25, 0.1))
	lbl.position = Vector3(0, 2.02, 0.2)
	bus.add_child(lbl)
	bus.position = Vector3(46.0, 0, ROAD_Z - 0.4)
	add_child(bus)
	var guests := 6 + level("customers")
	var stop_x := ENTRY_DOOR.x + 1.0
	var tw := bus.create_tween()
	tw.tween_property(bus, "position:x", stop_x, 3.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(func() -> void:
		hud.show_message("Reisebus! %d Gäste auf einmal" % guests, 3.0)
		for i in guests:
			get_tree().create_timer(0.35 * i).timeout.connect(_spawn_bus_guest.bind(Vector3(stop_x + randf_range(-1.5, 1.5), 0, SIDEWALK_Z - 0.3))))
	tw.tween_interval(0.35 * guests + 1.5)
	tw.tween_property(bus, "position:x", -50.0, 5.0).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_CUBIC)
	tw.tween_callback(bus.queue_free)


func _spawn_bus_guest(at: Vector3) -> void:
	var kinds := products()
	kinds.shuffle()
	var list := {}
	for i in randi_range(2, 4):
		var k: String = kinds[i % mini(kinds.size(), 2)]
		list[k] = list.get(k, 0) + 1
	var s = ShopperScript.new()
	s.setup(self)
	s.set_list(list)
	s.position = at
	add_child(s)
	shoppers.append(s)
	bus_guests += 1


# --------------------------------------------------------------- Welt-Aufbau

func _build_world() -> void:
	var grass := Color(0.55, 0.72, 0.4)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = grass
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.95, 0.95, 1.0)
	env.ambient_light_energy = 0.38
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55, -40, 0)
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.light_energy = 0.8
	sun.shadow_enabled = true
	sun.shadow_blur = 1.5
	sun.shadow_opacity = 0.55
	sun.directional_shadow_max_distance = 40.0
	add_child(sun)

	# Wiese
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90, 90)
	ground.mesh = plane
	ground.material_override = Util.mat(grass)
	ground.position.y = -0.03
	add_child(ground)
	for i in 160:
		var p := Vector3(randf_range(-44, 30), 0, randf_range(-14, 24))
		if p.x > -33.0 and p.x < 27.0 and p.z > -14.0 and p.z < 14.0:
			continue
		add_child(Util.cylinder(0.0, 0.12, 0.3, grass.darkened(0.15), p + Vector3(0, 0.12, 0), 4))
	# Straße mit Gehweg
	add_child(Util.box(Vector3(100, 0.05, 3.4), Color(0.66, 0.67, 0.7), Vector3(0, 0.0, ROAD_Z), 0.1))
	add_child(Util.box(Vector3(100, 0.12, 0.25), Color(0.92, 0.92, 0.92), Vector3(0, 0.03, ROAD_Z + 1.8), 0.4))
	var x := -48.0
	while x < 48.0:
		add_child(Util.box(Vector3(1.2, 0.06, 0.14), Color(1, 1, 1), Vector3(x, 0.01, ROAD_Z), 0.5))
		x += 2.4
	add_child(Util.box(Vector3(100, 0.06, 1.6), Color(0.86, 0.84, 0.8), Vector3(0, 0.0, SIDEWALK_Z), 0.1))
	_build_store()
	# Beete und Regale für alle Waren (unsichtbar, bis freigeschaltet)
	for kind in VEG:
		var bed := Field.new()
		bed.game = self
		bed.configure(kind, 6, 5, 2)
		bed.position = Vector3(BED_X[kind], 0, BED_Z)
		add_child(bed)
		beds[kind] = bed
	for kind in PRODUCTS:
		var sh = ShelfScript.new()
		sh.position = Vector3(SHELF_X[kind], 0, SHELF_Z)
		add_child(sh)
		sh.setup(self, kind)
		shelves[kind] = sh
	_build_annex()
	wheat_field = Field.new()
	wheat_field.game = self
	wheat_field.configure("wheat", 8, 5, 2)
	wheat_field.position = WHEAT_POS
	add_child(wheat_field)
	for sid in STATION_POS:
		var st = ProducerScript.new()
		st.position = STATION_POS[sid]
		add_child(st)
		st.setup(self, sid)
		stations[sid] = st
	# Bäume und Büsche ringsum
	for i in 36:
		var p := Vector3(-randf_range(34.0, 41.0), 0, randf_range(-12.0, 18.0))
		if i % 3 == 1:
			p = Vector3(randf_range(27.0, 33.0), 0, randf_range(-12.0, 18.0))
		elif i % 3 == 2:
			p = Vector3(randf_range(-33.0, 25.0), 0, randf_range(13.5, 20.0))
		if randf() < 0.5:
			_add_tree(p)
		else:
			_add_bush(p)
	for i in 8:
		_add_bush(Vector3(randf_range(-36, 22), 0, randf_range(-21.0, -18.8)))
	for xx in [-10.5, 10.5]:
		Models.add(self, "city-builder-bits/streetlight", 3.4, Vector3(xx, 0, SIDEWALK_Z + 0.2), 0.0 if xx < 0 else 180.0)
	Models.add(self, "city-builder-bits/bench", 3.2, Vector3(8.0, 0, SIDEWALK_Z - 0.3))
	Models.add(self, "city-builder-bits/trash_A", 3.0, Vector3(9.2, 0, SIDEWALK_Z - 0.3))
	for sid in SHOP_POS:
		var shop = SpecialtyShopScript.new()
		shop.position = SHOP_POS[sid]
		add_child(shop)
		shop.setup(self, sid)
		shops[sid] = shop
	money_pile = MoneyPile.new()
	money_pile.position = KASSE_POS + Vector3(-2.7, 0, 1.2)
	add_child(money_pile)


## Der Hofladen: Holzboden, niedrige Wände mit Ein- und Ausgang zur Straße, Kasse, Schild.
func _build_store() -> void:
	var floor_mesh := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = STORE_SIZE
	floor_mesh.mesh = fp
	floor_mesh.material_override = Util.textured_mat(Util.plank_texture(), STORE_SIZE / 4.0, Color(0.86, 0.82, 0.76))
	floor_mesh.position = STORE_CENTER + Vector3(0, 0.02, 0)
	add_child(floor_mesh)
	add_child(Util.box(Vector3(STORE_SIZE.x + 0.3, 0.06, STORE_SIZE.y + 0.3), Color(0.93, 0.86, 0.68), STORE_CENTER + Vector3(0, -0.025, 0), 0.2))
	var wall := Color(0.96, 0.92, 0.82)
	var top := STORE_CENTER.z - STORE_SIZE.y * 0.5
	var hx := STORE_SIZE.x * 0.5
	# Vorderwand zur Straße mit zwei Türen
	for seg in [[-hx, EXIT_DOOR.x - 0.9], [EXIT_DOOR.x + 0.9, ENTRY_DOOR.x - 0.9], [ENTRY_DOOR.x + 0.9, hx]]:
		var w: float = seg[1] - seg[0]
		add_child(Util.box(Vector3(w, 1.1, 0.3), wall, Vector3((seg[0] + seg[1]) * 0.5, 0.55, top), 0.2))
		add_child(Util.box(Vector3(w + 0.05, 0.12, 0.38), Color(0.55, 0.38, 0.26), Vector3((seg[0] + seg[1]) * 0.5, 1.12, top), 0.3))
	# Seitenwände als niedriges Geländer (der Spieler soll drübersehen).
	# Rechts verschwindet es, sobald der Hofmarkt-Anbau steht.
	store_east_rail = Node3D.new()
	add_child(store_east_rail)
	for side in [-1.0, 1.0]:
		var parent: Node3D = self if side < 0 else store_east_rail
		_add_rail(parent, side * (hx + 0.05), top + 0.5, STORE_CENTER.z + STORE_SIZE.y * 0.5 - 0.3)
	# Schild über der Vorderwand
	var sign := Util.billboard_label("HOFLADEN", 70, Color.WHITE)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.no_depth_test = false
	sign.outline_size = 12
	sign.outline_modulate = Color(0.3, 0.5, 0.25)
	sign.position = Vector3(0, 2.0, top)
	sign.rotation_degrees = Vector3(-20, 0, 0)
	add_child(sign)
	for door in [ENTRY_DOOR, EXIT_DOOR]:
		var arrow := Util.floor_label("REIN" if door == ENTRY_DOOR else "RAUS", 40, Color(1, 1, 1, 0.7))
		arrow.position = Vector3(door.x, 0.05, top + 0.7)
		add_child(arrow)
	# Kasse: Tresen mit Kassengerät, Kunden stehen oben, der Spieler unten
	var wood := Color(0.78, 0.55, 0.34)
	add_child(Util.box(Vector3(2.4, 0.95, 0.9), wood, KASSE_POS + Vector3(0, 0.475, 0), 0.15))
	add_child(Util.box(Vector3(2.6, 0.1, 1.05), Color(0.95, 0.9, 0.78), KASSE_POS + Vector3(0, 0.99, 0), 0.3))
	add_child(Util.box(Vector3(0.6, 0.35, 0.45), Color(0.3, 0.3, 0.34), KASSE_POS + Vector3(0.6, 1.22, 0), 0.3))
	add_child(Util.box(Vector3(0.5, 0.2, 0.06), Color(0.45, 0.9, 0.55), KASSE_POS + Vector3(0.6, 1.32, 0.24), 0.3))
	cash_zone = KASSE_POS + Vector3(0, 0, 1.2)
	var cm := Util.zone_marker(Vector2(1.8, 1.2), Color(0.45, 0.95, 0.35))
	cm.position = cash_zone
	add_child(cm)
	var cash_label := Util.floor_label("KASSE", 44, Color(0.45, 0.95, 0.35))
	cash_label.position = cash_zone + Vector3(0, 0.05, 0.95)
	add_child(cash_label)
	# Deko
	Models.add(self, "restaurant-bits/crate_lettuce", 0.5, Vector3(-6.6, 0.03, -12.0))
	Models.add(self, "restaurant-bits/crate_potatoes", 0.5, Vector3(6.6, 0.03, -12.0))
	Models.add(self, "restaurant-bits/crate_tomatoes", 0.5, Vector3(6.6, 0.03, -11.0))


func _add_rail(parent: Node3D, gx: float, z0: float, z1: float) -> void:
	var z := z0
	while z <= z1:
		parent.add_child(Util.box(Vector3(0.18, 0.7, 0.18), Color(0.95, 0.9, 0.75), Vector3(gx, 0.35, z), 0.3))
		z += 1.0
	parent.add_child(Util.box(Vector3(0.14, 0.12, z1 - z0), Color(0.95, 0.9, 0.75), Vector3(gx, 0.62, (z0 + z1) * 0.5), 0.4))


## Anbau rechts neben dem Laden für Mehl, Eier und Milch (unsichtbar bis zum Kauf).
func _build_annex() -> void:
	annex = Node3D.new()
	add_child(annex)
	var floor_mesh := MeshInstance3D.new()
	var fp := PlaneMesh.new()
	fp.size = ANNEX_SIZE
	floor_mesh.mesh = fp
	floor_mesh.material_override = Util.textured_mat(Util.plank_texture(), ANNEX_SIZE / 4.0, Color(0.9, 0.84, 0.74))
	floor_mesh.position = ANNEX_CENTER + Vector3(0, 0.02, 0)
	annex.add_child(floor_mesh)
	annex.add_child(Util.box(Vector3(ANNEX_SIZE.x + 0.3, 0.06, ANNEX_SIZE.y + 0.3), Color(0.93, 0.86, 0.68), ANNEX_CENTER + Vector3(0, -0.025, 0), 0.2))
	var top := ANNEX_CENTER.z - ANNEX_SIZE.y * 0.5
	annex.add_child(Util.box(Vector3(ANNEX_SIZE.x, 1.1, 0.3), Color(0.96, 0.92, 0.82), Vector3(ANNEX_CENTER.x, 0.55, top), 0.2))
	annex.add_child(Util.box(Vector3(ANNEX_SIZE.x + 0.05, 0.12, 0.38), Color(0.55, 0.38, 0.26), Vector3(ANNEX_CENTER.x, 1.12, top), 0.3))
	var rx := ANNEX_CENTER.x + ANNEX_SIZE.x * 0.5 + 0.05
	_add_rail(annex, rx, top + 0.5, ANNEX_CENTER.z + ANNEX_SIZE.y * 0.5 - 0.3)
	var sign := Util.billboard_label("HOFMARKT", 60, Color.WHITE)
	sign.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	sign.no_depth_test = false
	sign.outline_size = 12
	sign.outline_modulate = Color(0.55, 0.35, 0.2)
	sign.position = Vector3(ANNEX_CENTER.x, 2.0, top)
	sign.rotation_degrees = Vector3(-20, 0, 0)
	annex.add_child(sign)


func _add_tree(p: Vector3) -> void:
	var s := randf_range(0.8, 1.3)
	var t := Node3D.new()
	t.position = p
	t.scale = Vector3.ONE * s
	t.rotation.y = randf() * TAU
	t.add_child(Util.cylinder(0.14, 0.2, 1.2, Color(0.55, 0.36, 0.24), Vector3(0, 0.6, 0), 7))
	t.add_child(Util.lowpoly_sphere(0.9, Color(0.36, 0.66, 0.34), Vector3(0, 1.7, 0)))
	t.add_child(Util.lowpoly_sphere(0.65, Color(0.42, 0.72, 0.36), Vector3(0.35, 2.2, 0.1)))
	add_child(t)


func _add_bush(p: Vector3) -> void:
	var b := Node3D.new()
	b.position = p
	b.rotation.y = randf() * TAU
	var c := Color(0.4, 0.7, 0.38).lightened(randf_range(-0.08, 0.08))
	b.add_child(Util.lowpoly_sphere(0.8, c, Vector3(0, 0.35, 0)))
	b.add_child(Util.lowpoly_sphere(0.6, c.lightened(0.06), Vector3(0.7, 0.25, 0.2)))
	b.add_child(Util.lowpoly_sphere(0.55, c.darkened(0.05), Vector3(-0.6, 0.22, -0.1)))
	b.scale = Vector3(1, 0.8, 1) * randf_range(0.8, 1.3)
	add_child(b)


# ------------------------------------------------------------ Effekte

var _last_burst := 0


## Kleine Ernte-Partikel, wenn ein Halm geschnitten wird.
func on_harvest(where: Vector3) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_burst < 70:
		return
	_last_burst = now
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.amount = 10
	p.lifetime = 0.6
	p.explosiveness = 0.95
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 2.0
	p.initial_velocity_max = 3.5
	p.gravity = Vector3(0, -9, 0)
	p.scale_amount_min = 0.6
	p.scale_amount_max = 1.0
	var m := BoxMesh.new()
	m.size = Vector3(0.08, 0.08, 0.08)
	p.mesh = m
	p.material_override = Util.mat(Color(1.0, 0.85, 0.35))
	p.position = where + Vector3(0, 0.6, 0)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(1.0).timeout.connect(p.queue_free)


## Konfetti, wenn etwas gekauft wurde.
func celebrate(where: Vector3) -> void:
	var colors := [Color(1.0, 0.85, 0.3), Color(0.45, 0.85, 0.4), Color(0.4, 0.7, 1.0), Color(1.0, 0.45, 0.45)]
	for c in colors:
		var p := CPUParticles3D.new()
		p.one_shot = true
		p.amount = 10
		p.lifetime = 1.1
		p.explosiveness = 1.0
		p.direction = Vector3.UP
		p.spread = 50.0
		p.initial_velocity_min = 5.0
		p.initial_velocity_max = 8.0
		p.gravity = Vector3(0, -12, 0)
		p.angular_velocity_min = -360.0
		p.angular_velocity_max = 360.0
		var m := BoxMesh.new()
		m.size = Vector3(0.14, 0.03, 0.09)
		p.mesh = m
		p.material_override = Util.mat(c)
		p.position = where + Vector3(0, 0.3, 0)
		add_child(p)
		p.emitting = true
		get_tree().create_timer(1.5).timeout.connect(p.queue_free)


## Lässt einen Gegenstand im Bogen von a nach b fliegen (nur Optik).
func fly_item(kind: String, from: Vector3, to: Vector3) -> void:
	var it := Util.item(kind)
	it.position = from
	add_child(it)
	var t := it.create_tween()
	t.tween_method(func(k: float) -> void:
		var pos := from.lerp(to, k)
		pos.y += sin(k * PI) * 1.2
		it.position = pos
		it.rotation.y = k * PI, 0.0, 1.0, 0.22)
	t.tween_callback(it.queue_free)


func popup_text(where: Vector3, text: String, color: Color) -> void:
	var label := Util.billboard_label(text, 72, color)
	label.position = where + Vector3(0, 2.4, 0)
	add_child(label)
	var t := label.create_tween()
	t.set_parallel(true)
	t.tween_property(label, "position:y", label.position.y + 1.5, 1.0)
	t.tween_property(label, "modulate:a", 0.0, 1.0)
	t.chain().tween_callback(label.queue_free)




# -------------------------------------------------------------- Spielstand

func save_game() -> void:
	if smoke_test:
		return
	var data := {
		"version": SAVE_VERSION,
		"money": money,
		"levels": levels,
		"tile_paid": tile_paid,
		"sales": total_sales,
		"happy": happy_customers,
		"shelves": _shelf_stock(),
		"stations": _station_stock(),
		"shop_sales": shop_sales,
		"shops": _shop_state(),
		"pile": money_pile.amount,
	}
	if not write_save_file(SAVE_PATH, data):
		push_warning("Spielstand konnte nicht gespeichert werden")


func _station_stock() -> Dictionary:
	var d := {}
	for sid in stations:
		d[sid] = [stations[sid].input_stock, stations[sid].output_stock]
	return d


func _shop_state() -> Dictionary:
	var d := {}
	for sid in shops:
		d[sid] = shops[sid].save_state()
	return d


func _shelf_stock() -> Dictionary:
	var d := {}
	for kind in shelves:
		d[kind] = shelves[kind].stock
	return d


# Sicheres Schreiben: erst in eine Zwischendatei, die geprüft wird, dann die alte
# Datei als Sicherung behalten und die Zwischendatei an ihren Platz schieben.
# Bricht die App mittendrin ab, liegt immer noch eine lesbare Version auf der Platte.
static func write_save_file(path: String, data: Dictionary) -> bool:
	var tmp := path + ".tmp"
	var bak := path + ".bak"
	var text := JSON.stringify(data)
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(text)
	f.flush()
	f.close()
	if read_save_file(tmp).is_empty():
		return false
	if FileAccess.file_exists(path):
		if not read_save_file(path).is_empty():
			if FileAccess.file_exists(bak):
				DirAccess.remove_absolute(bak)
			DirAccess.rename_absolute(path, bak)
		else:
			DirAccess.remove_absolute(path)
	return DirAccess.rename_absolute(tmp, path) == OK


# Liest eine Spielstand-Datei. Gibt ein leeres Dictionary zurück, wenn sie fehlt oder kaputt ist.
static func read_save_file(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var data = JSON.parse_string(FileAccess.get_file_as_string(path))
	if typeof(data) != TYPE_DICTIONARY or not data.has("money"):
		return {}
	return data


# Sucht den besten lesbaren Spielstand: Hauptdatei, dann eine fertig geschriebene
# Zwischendatei (Abbruch kurz vor dem Umbenennen), dann die Sicherung.
static func load_save_data(path: String) -> Dictionary:
	for candidate in [path, path + ".tmp", path + ".bak"]:
		var data := read_save_file(candidate)
		if not data.is_empty():
			if candidate != path:
				push_warning("Spielstand war beschädigt, lade Sicherung: " + candidate)
			return data
	return {}


var _saved_shelves := {}
var _saved_stations := {}
var _saved_shops := {}
var _saved_pile := 0.0


func _load_game() -> void:
	var data := load_save_data(SAVE_PATH)
	if data.is_empty():
		return
	# Spielstände vor Version 2 gehören zur alten Pizzeria: frisch anfangen.
	if int(data.get("version", 1)) < SAVE_VERSION:
		old_save_found = true
		return
	money = float(data.get("money", 0.0))
	levels = data.get("levels", {})
	tile_paid = data.get("tile_paid", {})
	total_sales = int(data.get("sales", 0))
	happy_customers = int(data.get("happy", 0))
	_saved_shelves = data.get("shelves", {})
	_saved_stations = data.get("stations", {})
	_saved_shops = data.get("shops", {})
	_saved_pile = maxf(0.0, float(data.get("pile", 0.0)))
	shop_sales = int(data.get("shop_sales", 0))
	goal_announced = phase_done()
	goal2_announced = phase2_done()
	goal3_announced = phase3_done()


func reset_save() -> void:
	for path in [SAVE_PATH, SAVE_PATH + ".tmp", SAVE_PATH + ".bak"]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	get_tree().reload_current_scene()


# Prüft das sichere Speichern mit einer Testdatei, ohne den echten Spielstand anzufassen.
func _test_save_safety() -> bool:
	var path := "user://selbsttest_save.json"
	for p in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	var ok := true
	ok = ok and write_save_file(path, {"money": 1.0})
	ok = ok and write_save_file(path, {"money": 2.0})
	ok = ok and float(load_save_data(path).get("money", 0)) == 2.0
	# Abbruch mitten im Schreiben simulieren: Hauptdatei ist nur halb da
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("{\"money\": 3")
	f.close()
	ok = ok and float(load_save_data(path).get("money", 0)) == 1.0
	# Nach dem Fehler muss wieder sauber gespeichert werden können
	ok = ok and write_save_file(path, {"money": 4.0})
	ok = ok and float(load_save_data(path).get("money", 0)) == 4.0
	for p in [path, path + ".tmp", path + ".bak"]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)
	return ok




# ------------------------------------------------------- Selbsttest (CI)

func _smoke_step(delta: float) -> void:
	smoke_time += delta
	match smoke_phase:
		0:
			# Spieler läuft ins Tomatenbeet, erntet und räumt ins Regal
			if player.count_item("tomato") < 4 and smoke_time < 20.0:
				var target: Vector3 = beds["tomato"].position + Vector3(0, 0, 1.2)
				autopilot_input = (Vector2(target.x, target.z) - Vector2(player.position.x, player.position.z)).normalized()
			elif player.has_item("tomato"):
				var d: Vector3 = shelves["tomato"].drop_zone
				autopilot_input = (Vector2(d.x, d.z) - Vector2(player.position.x, player.position.z)).normalized()
				if smoke_time > 30.0:
					print("SMOKE_TEST_FAIL Spieler konnte nicht einräumen")
					get_tree().quit(1)
			elif shelves["tomato"].stock > 0:
				autopilot_input = Vector2.ZERO
				print("Selbsttest: Spieler hat geerntet und %d Tomaten eingeräumt" % shelves["tomato"].stock)
				smoke_phase = 1
			else:
				print("SMOKE_TEST_FAIL Spieler konnte nicht ernten")
				get_tree().quit(1)
		1:
			money = 1000000.0
			happy_customers = GOAL_CUSTOMERS_2
			for _r in 16:
				for id in UPGRADES:
					if _is_unlocked(id):
						buy_upgrade(id)
			print("Selbsttest: Stufen %s" % str(levels))
			print("Selbsttest: Personal=%d Bezahlfelder=%d Waren=%s" % [helpers.size(), tiles.size(), str(products())])
			player.position = Vector3(-10.0, 0, 9.0)
			spawn_bus()
			spawn_crow()
			spawn_crow()
			smoke_phase = 2
		2:
			# Schlafende Mitarbeiter aufwecken (testet die Zzz-Mechanik gleich mit)
			for h in helpers:
				if h.asleep:
					player.position = h.position + Vector3(0.5, 0, 0)
					smoke_woken += 1
					break
			if smoke_time > 170.0:
				var sold := []
				for kind in shelves:
					if shelves[kind].sales > 0:
						sold.append(kind)
				var ok := total_sales > 0 and sold.size() >= 4 and tiles.is_empty()
				ok = ok and (sold.has("flour") or sold.has("egg") or sold.has("milk"))
				var shop_ok: bool = shops["bakery"].sales + shops["pizzeria"].sales >= 3
				print("Selbsttest: Theke Bäckerei=%d Pizzeria=%d, geweckt=%d, Läden=%s" % [shops["bakery"].sales, shops["pizzeria"].sales, smoke_woken, str(_shop_state())])
				print("Selbsttest: Reisebus-Gäste=%d, Krähen verscheucht=%d" % [bus_guests, crows_scared])
				ok = ok and shop_ok and smoke_woken > 0 and bus_guests > 0 and crows_scared > 0
				print("%s Verkäufe=%d zufrieden=%d verkauft=%s Regale=%s Stationen=%s Geldstapel=%d Personal=%d" % ["SMOKE_TEST_OK" if ok else "SMOKE_TEST_FAIL", total_sales, happy_customers, str(sold), str(_shelf_stock()), str(_station_stock()), int(money_pile.amount), helpers.size()])
				Engine.time_scale = 1.0
				get_tree().quit(0 if ok else 1)


# ------------------------------------------- Bildschirmfotos (für die Entwicklung)

func _screenshot_step(delta: float) -> void:
	shot_time += delta
	if shot_index == 0 and shot_time > 1.0:
		_save_shot("1_start")
		money = 1000000.0
		for _r in 2:
			for id in ["capacity", "carrot", "cashier", "potato", "gardener", "customers"]:
				if _is_unlocked(id):
					buy_upgrade(id)
		money = 870.0
		player.position = Vector3(0, 0, -6.0)
		bus_timer = 11.0
		crow_timer = 8.0
		shot_index = 1
	elif shot_index == 1 and shot_time > 16.0:
		_save_shot("2_hofladen")
		player.position = Vector3(0, 0, 3.5)
		camera.position = player.position + _camera_offset()
		shot_index = 2
	elif shot_index == 2 and shot_time > 17.5:
		_save_shot("3_beete")
		money = 1000000.0
		happy_customers = GOAL_CUSTOMERS
		for _r in 2:
			for id in ["shelf_size", "lettuce", "hofmarkt", "chicken", "farmhand", "cow", "stocker"]:
				if _is_unlocked(id):
					buy_upgrade(id)
		money = 870.0
		player.position = Vector3(14.0, 0, -3.0)
		camera.position = player.position + _camera_offset()
		shot_index = 3
	elif shot_index == 3 and shot_time > 32.0:
		_save_shot("4_hofmarkt")
		player.position = Vector3(18.0, 0, 3.5)
		camera.position = player.position + _camera_offset()
		shot_index = 4
	elif shot_index == 4 and shot_time > 33.5:
		_save_shot("5_hof")
		money = 1000000.0
		happy_customers = GOAL_CUSTOMERS_2
		for _r in 3:
			for id in ["cow", "stocker", "bakery", "bakery_seller", "bakery_baker", "courier", "pizzeria"]:
				if _is_unlocked(id):
					buy_upgrade(id)
		money = 870.0
		player.position = Vector3(-19.0, 0, -9.5)
		camera.position = player.position + _camera_offset()
		shot_index = 5
	elif shot_index == 5 and shot_time > 60.0:
		_save_shot("6_baeckerei")
		player.position = Vector3(-27.5, 0, -10.0)
		camera.position = player.position + _camera_offset()
		shot_index = 6
	elif shot_index == 6 and shot_time > 61.5:
		_save_shot("7_pizzeria")
		get_tree().quit(0)


func _save_shot(shot_name: String) -> void:
	var img := get_viewport().get_texture().get_image()
	var path := screenshot_dir.path_join(shot_name + ".png")
	img.save_png(path)
	var small := img.duplicate() as Image
	small.resize(img.get_width() / 2, img.get_height() / 2)
	small.save_jpg(screenshot_dir.path_join(shot_name + "_klein.jpg"), 0.7)
	print("Bildschirmfoto gespeichert: ", path)
