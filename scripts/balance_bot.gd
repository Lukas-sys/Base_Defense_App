extends Node
## Testspieler für die Balance (nur in der Entwicklung, Option --balance).
## Spielt den Hofladen wie ein Mensch: ernten, Regale auffüllen, kassieren, Geld holen,
## Upgrades kaufen. Er protokolliert, wann welches Upgrade gekauft wird, womit er seine Zeit
## verbringt und wie oft Kunden vor leeren Regalen aufgeben.

const RUN_MINUTES := 30.0

var game: Game
var t := 0.0
var mode := "start"
var mode_time := {}
var log_timer := 0.0
var pay_target := ""
var phase_logged := false
var phase2_logged := false
var phase3_logged := false
var calm_time := 0.0       # Zeit, in der der Laden auch ohne den Spieler läuft
var calm_minute := 0.0


func _process(delta: float) -> void:
	t += delta
	var goal := _choose()
	mode_time[mode] = mode_time.get(mode, 0.0) + delta
	var to := goal - game.player.position
	to.y = 0.0
	var dist := to.length()
	if dist < 0.2:
		game.autopilot_input = Vector2.ZERO
	else:
		var dir := Vector2(to.x, to.z).normalized()
		game.autopilot_input = dir * clampf(dist / 1.2, 0.25, 1.0)
	if _shop_is_calm():
		calm_time += delta
		calm_minute += delta
	log_timer += delta
	if log_timer >= 60.0:
		log_timer = 0.0
		_log_status()
	if not phase_logged and game.phase_done():
		phase_logged = true
		print("BAL %5.0fs  PHASE 1 GESCHAFFT" % t)
	if not phase2_logged and game.phase2_done():
		phase2_logged = true
		print("BAL %5.0fs  PHASE 2 GESCHAFFT" % t)
	if not phase3_logged and game.phase3_done():
		phase3_logged = true
		print("BAL %5.0fs  PHASE 3 GESCHAFFT" % t)
	if t >= RUN_MINUTES * 60.0:
		_summary()
		Engine.time_scale = 1.0
		game.get_tree().quit(0)


func _cheapest_tile() -> PayTile:
	var best: PayTile = null
	for id in game.tiles:
		var tile: PayTile = game.tiles[id]
		if best == null or tile.cost - tile.paid < best.cost - best.paid:
			best = tile
	return best


func _choose() -> Vector3:
	var p := game.player
	var tile := _cheapest_tile()
	var pile: float = game.money_pile.amount
	var richest: MoneyPile = game.money_pile
	for sid in game.shops:
		var sp: MoneyPile = game.shops[sid].money_pile
		if game.shops[sid].visible:
			pile += sp.amount
			if sp.amount > richest.amount:
				richest = sp	# 1. Upgrade kaufen, wenn genug Geld da ist (oder schon angefangen)
	if tile != null and (game.money >= tile.cost - tile.paid or (pay_target == tile.upgrade_id and game.money > 0.0)):
		if pay_target != tile.upgrade_id:
			pay_target = tile.upgrade_id
			print("BAL %5.0fs  gehe zu %s (%s)" % [t, tile.upgrade_id, Util.money_text(tile.cost)])
		mode = "upgrade"
		return tile.position
	pay_target = ""
	# 2. Geld einsammeln, wenn es für das nächste Upgrade reicht
	if tile != null and game.money + pile >= tile.cost - tile.paid and pile > 0.0:
		mode = "geld"
		return richest.global_position
	# 2b. Schlafende Mitarbeiter wecken
	for h in game.helpers:
		if h.asleep:
			mode = "wecken"
			return h.position
	# 2d. Krähen verscheuchen, um die sich der Hofhund gerade nicht kümmert
	for c in game.crows:
		if is_instance_valid(c) and c.state == c.State.EAT and (game.dog == null or game.dog.chase != c):
			mode = "krähe"
			return c.position
	# 2c. Fachläden: Ware in die Theke, verkaufen, Ofen leeren und füttern
	var shop_goal := _shop_goal()
	if shop_goal != Vector3.INF:
		return shop_goal
	# 3. Kasse besetzen, solange jemand ansteht und keine Kassiererin da ist
	if game.level("cashier") == 0 and game.checkout_queue.size() > 0:
		mode = "kasse"
		return game.cash_zone
	# 4. Getragene Ware ins passende Regal räumen
	for kind in game.products():
		if p.has_item(kind) and game.shelves[kind].accepts():
			if not game.beds.has(kind) or p.is_full() or game.emptiest_shelf_kind(kind) != kind or game.beds[kind].grown_count == 0:
				mode = "einräumen"
				return game.shelves[kind].drop_zone
	# 4b. Weizen zur Mühle oder zu den Hühnern
	if p.has_item("wheat"):
		var st = game.station_needing_input()
		if st != null and (p.is_full() or game.wheat_field.grown_count == 0 or st.input_stock < 3):
			mode = "füttern"
			return st.input_zone
	# 4c. Fertige Ware abholen, wenn ihr Regal knapp wird
	if not p.is_full():
		var out = game.station_for_stocker()
		if out != null and out.output_stock >= 3 and game.shelves[out.output_kind].fill_ratio() < 0.5:
			mode = "abholen"
			return out.output_zone
	# 4d. Weizen ernten, wenn eine Station leer läuft und kein Hofhelfer da ist
	if not p.is_full() and game.level("farmhand") == 0:
		var hungry = game.station_needing_input()
		if hungry != null and hungry.input_stock < 5 and game.wheat_field.grown_count > 0:
			mode = "ernten"
			p.harvest_only = "wheat"
			return game.wheat_field.nearest_grown(p.position)
	# 5. Viel Geld liegt herum: holen
	if richest.amount > 50.0:
		mode = "geld"
		return richest.global_position
	# 6. Ernten, was im leersten Regal fehlt
	if not p.is_full():
		var kind := game.emptiest_shelf_kind(p.harvest_only if p.stack.size() > 0 else "")
		if kind != "":
			var plant: Vector3 = game.beds[kind].nearest_grown(p.position)
			if plant != Vector3.INF:
				mode = "ernten"
				p.harvest_only = kind
				return plant
	for kind in game.products():
		if p.has_item(kind):
			mode = "einräumen"
			return game.shelves[kind].drop_zone
	mode = "leerlauf"
	return game.cash_zone


func _shop_goal() -> Vector3:
	var p := game.player
	for sid in game.shops:
		var shop = game.shops[sid]
		if not shop.visible:
			continue
		if p.has_item(shop.product):
			mode = "theke"
			return shop.display_zone
		var front_waiting: bool = shop.queue.size() > 0 and shop.queue[0].is_at(shop.position.x)
		if front_waiting and shop.display_stock > 0 and not game.staff_awake("seller", sid):
			mode = "verkaufen"
			return shop.sell_zone
		if not p.is_full() and shop.output_stock >= 3 and shop.display_stock < 8 and not game.staff_awake("baker", sid):
			mode = "ofen leeren"
			return shop.oven_out
	for sid in game.shops:
		var shop = game.shops[sid]
		if not shop.visible:
			continue
		for k in shop.recipe:
			if p.has_item(k) and shop.wants(k) and shop.ingredients[k] < 6:
				mode = "ofen füttern"
				return shop.oven_in
	if game.level("courier") == 0 and not p.is_full():
		for sid in game.shops:
			var shop = game.shops[sid]
			if not shop.visible:
				continue
			for k in shop.recipe:
				if shop.ingredients[k] >= 3:
					continue
				if k == "tomato":
					if game.beds["tomato"].grown_count > 0:
						mode = "zutaten"
						p.harvest_only = "tomato"
						return game.beds["tomato"].nearest_grown(p.position)
				else:
					for st_id in game.stations:
						var st = game.stations[st_id]
						if st.visible and st.output_kind == k and st.output_stock >= 2:
							mode = "zutaten"
							return st.output_zone
	return Vector3.INF


## Läuft der Hofladen gerade auch ohne den Spieler? (alle Regale gut gefüllt, Kasse besetzt)
func _shop_is_calm() -> bool:
	if not game.register_staffed() and game.checkout_queue.size() > 0:
		return false
	for kind in game.products():
		if game.shelves[kind].fill_ratio() < 0.6:
			return false
	return true


func _log_status() -> void:
	print("BAL %5.0fs  ruhig=%d%% (Laden läuft ohne Spieler)" % [t, int(100.0 * calm_minute / 60.0)])
	calm_minute = 0.0
	var stock := {}
	for kind in game.products():
		stock[kind] = game.shelves[kind].stock
	var roles: PackedStringArray = []
	for h in game.helpers:
		roles.append("%s:%d" % [h.role, h.stack.size()])
	print("BAL %5.0fs  Geld=%s  Verkäufe=%d  zufrieden=%d  Regale=%s  Stationen=%s  Kunden=%d  Kasse=%d  Personal=[%s]" % [t, Util.money_text(game.money), game.total_sales, game.happy_customers, str(stock), str(game._station_stock()), game.shoppers.size(), game.checkout_queue.size(), ", ".join(roles)])
	if game.level("bakery") > 0:
		print("BAL %5.0fs  Theke=%d  Läden=%s" % [t, game.shop_sales, str(game._shop_state())])


func _summary() -> void:
	print("BAL ===== Ergebnis nach %.0f Minuten =====" % (t / 60.0))
	print("BAL Stufen: %s" % str(game.levels))
	print("BAL Verkäufe=%d, davon zufrieden=%d" % [game.total_sales, game.happy_customers])
	var parts: PackedStringArray = []
	var keys := mode_time.keys()
	keys.sort_custom(func(a, b): return mode_time[a] > mode_time[b])
	for k in keys:
		parts.append("%s %d%%" % [k, int(100.0 * mode_time[k] / t)])
	print("BAL Zeit: " + ", ".join(parts))
	print("BAL Laden lief ohne Spieler: %d%% der Zeit" % int(100.0 * calm_time / t))
	print("BAL Krähen verscheucht=%d, Reisebus-Gäste=%d" % [game.crows_scared, game.bus_guests])
