extends Node3D
## Ein Regal im Hofladen. Vorne (zum Hof hin) räumt man Ware ein, hinten (zum Eingang hin)
## nehmen die Kunden sie heraus. Fehlt Ware, während jemand davor wartet, erscheint ein
## rotes Ausrufezeichen über dem Regal.
## (Ohne class_name, damit Updates ohne neues APK funktionieren.)

const WIDTH := 2.6
const DEPTH := 0.9
const DROP_OFFSET := 1.45  # Abstand der Einräum-Zone vor dem Regal
const PICK_OFFSET := 1.4   # Abstand der Kundenseite hinter dem Regal
const BOARDS := [0.35, 0.8, 1.25]
const PER_ROW := 4
const VISIBLE_MAX := 24    # BOARDS * PER_ROW * 2 Reihen tief

var game: Game
var kind := "tomato"
var stock := 0
var drop_zone := Vector3.ZERO
var pick_spot := Vector3.ZERO
var waiting_until := 0.0
var sales := 0
var items: Array[Node3D] = []
var alert: Label3D
var _shown := -1


func setup(g: Game, item_kind: String) -> void:
	game = g
	kind = item_kind
	drop_zone = position + Vector3(0, 0, DROP_OFFSET)
	pick_spot = position + Vector3(0, 0, -PICK_OFFSET)
	var wood := Color(0.8, 0.6, 0.4)
	# Gestell: zwei Seitenwände, Rückwand in der Mitte, drei Böden
	for side in [-1.0, 1.0]:
		add_child(Util.box(Vector3(0.12, 1.6, DEPTH), wood.darkened(0.12), Vector3(side * (WIDTH * 0.5 - 0.06), 0.8, 0), 0.2))
	add_child(Util.box(Vector3(WIDTH - 0.2, 1.4, 0.06), wood.lightened(0.1), Vector3(0, 0.85, 0), 0.2))
	for y in BOARDS:
		add_child(Util.box(Vector3(WIDTH - 0.1, 0.07, DEPTH), wood, Vector3(0, y - 0.04, 0), 0.25))
	# Preisschild oben mit dem Namen der Ware
	var sign_board := Util.box(Vector3(1.6, 0.42, 0.08), Color(0.98, 0.96, 0.88), Vector3(0, 1.85, 0), 0.4)
	add_child(sign_board)
	var label := Util.billboard_label(Game.ITEM_NAMES[kind].to_upper(), 40, Color(0.35, 0.25, 0.15))
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.no_depth_test = false
	label.outline_size = 0
	label.position = Vector3(0, 1.85, 0.06)
	add_child(label)
	# Ware: auf jedem Boden zwei Reihen (eine pro Seite)
	for b in BOARDS.size():
		for row in 2:
			for c in PER_ROW:
				var it := Util.item(kind)
				it.scale = Vector3.ONE * 0.85
				it.position = Vector3((c - (PER_ROW - 1) * 0.5) * 0.58, BOARDS[b], -0.2 + row * 0.4)
				it.visible = false
				add_child(it)
				items.append(it)
	# Einräum-Zone (weißer Rahmen) vorn
	var dm := Util.zone_marker(Vector2(2.2, 1.3), Color(1, 1, 1))
	dm.position = Vector3(0, 0, DROP_OFFSET)
	add_child(dm)
	alert = Util.billboard_label("!", 110, Color(1.0, 0.3, 0.25))
	alert.position = Vector3(0, 2.7, 0)
	alert.visible = false
	add_child(alert)
	refresh()


func capacity() -> int:
	return 12 + 6 * game.level("shelf_size")


func fill_ratio() -> float:
	return float(stock) / float(capacity())


func accepts() -> bool:
	return stock < capacity()


func put() -> void:
	stock += 1
	refresh()


## Ein Kunde nimmt ein Stück heraus. Gibt false zurück, wenn das Regal leer ist.
func take() -> bool:
	if stock <= 0:
		return false
	stock -= 1
	sales += 1
	refresh()
	return true


## Ein Kunde steht vor dem leeren Regal (wird jedes Bild neu gesetzt, solange er wartet).
func mark_waiting() -> void:
	waiting_until = Time.get_ticks_msec() / 1000.0 + 0.25


func _process(_delta: float) -> void:
	var want := stock == 0 and Time.get_ticks_msec() / 1000.0 < waiting_until
	if want != alert.visible:
		alert.visible = want
	if want:
		alert.position.y = 2.7 + absf(sin(Time.get_ticks_msec() / 160.0)) * 0.25


func refresh() -> void:
	var n := int(ceil(float(stock) / float(capacity()) * VISIBLE_MAX)) if stock > 0 else 0
	n = clampi(n, 0, VISIBLE_MAX)
	if n == _shown:
		return
	_shown = n
	# von unten nach oben auffüllen, damit ein fast leeres Regal auch so aussieht
	for i in items.size():
		items[i].visible = i < n
