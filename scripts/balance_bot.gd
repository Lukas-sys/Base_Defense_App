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
	# 1. Upgrade kaufen, wenn genug Geld da ist (oder schon angefangen)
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
		return game.money_pile.position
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
	if pile > 50.0:
		mode = "geld"
		return game.money_pile.position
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


func _log_status() -> void:
	var stock := {}
	for kind in game.products():
		stock[kind] = game.shelves[kind].stock
	var roles: PackedStringArray = []
	for h in game.helpers:
		roles.append("%s:%d" % [h.role, h.stack.size()])
	print("BAL %5.0fs  Geld=%s  Verkäufe=%d  zufrieden=%d  Regale=%s  Stationen=%s  Kunden=%d  Kasse=%d  Personal=[%s]" % [t, Util.money_text(game.money), game.total_sales, game.happy_customers, str(stock), str(game._station_stock()), game.shoppers.size(), game.checkout_queue.size(), ", ".join(roles)])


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
