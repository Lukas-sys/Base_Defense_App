extends Node3D
## Eine Station auf dem Hof, die etwas herstellt:
##   "mill"    – Mühle: Weizen rein, Mehl raus
##   "chicken" – Hühnerstall: Weizen als Futter rein, Eier raus
##   "cow"     – Kuhstall: Kühe geben von selbst Milch, man muss sie nur abholen (melken)
## Vorne links ist der weiße Rahmen zum Abgeben, vorne rechts der grüne zum Abholen.
## (Ohne class_name, damit Updates ohne neues APK funktionieren.)

const MAX_INPUT := 30
const MAX_OUTPUT := 24

var game: Game
var id := "mill"
var input_kind := ""
var output_kind := "flour"
var base_time := 2.0
var input_stock := 0
var output_stock := 0
var progress := 0.0
var input_zone := Vector3.ZERO
var output_zone := Vector3.ZERO
var input_pile: Pile
var output_pile: Pile
var sails: Node3D
var animals: Array[Node3D] = []
var _t := 0.0


func setup(g: Game, station_id: String) -> void:
	game = g
	id = station_id
	match id:
		"mill":
			input_kind = "wheat"
			output_kind = "flour"
			base_time = 1.6
			_build_mill()
		"chicken":
			input_kind = "wheat"
			output_kind = "egg"
			base_time = 2.4
			_build_coop()
		"cow":
			input_kind = ""
			output_kind = "milk"
			base_time = 3.2
			_build_barn()
	input_zone = position + Vector3(-1.3, 0, 2.4)
	output_zone = position + Vector3(1.3, 0, 2.4)
	if input_kind != "":
		var im := Util.zone_marker(Vector2(1.8, 1.3), Color(1, 1, 1))
		im.position = Vector3(-1.3, 0, 2.4)
		add_child(im)
		input_pile = Pile.new()
		input_pile.setup(input_kind, 16, 2)
		input_pile.position = Vector3(-2.0, 0.05, 1.2)
		add_child(input_pile)
	var om := Util.zone_marker(Vector2(1.8, 1.3), Color(0.45, 0.95, 0.35))
	om.position = Vector3(1.3, 0, 2.4)
	add_child(om)
	output_pile = Pile.new()
	output_pile.setup(output_kind, 16, 2)
	output_pile.position = Vector3(1.4, 0.05, 1.2)
	add_child(output_pile)
	var label := Util.floor_label(Game.ITEM_NAMES[output_kind].to_upper(), 36, Color(0.45, 0.95, 0.35))
	label.position = Vector3(1.3, 0.05, 3.35)
	add_child(label)


## Wie lange ein Stück dauert (wird mit Upgrades schneller).
func unit_time() -> float:
	var lvl := game.level("mill_speed") if id == "mill" else game.level("animals")
	return base_time * pow(0.82, lvl)


func wants_input() -> bool:
	return input_kind != "" and input_stock < MAX_INPUT


func put_input() -> void:
	input_stock += 1
	input_pile.show_count(input_stock)


func take_output() -> bool:
	if output_stock <= 0:
		return false
	output_stock -= 1
	output_pile.show_count(output_stock)
	return true


func _process(delta: float) -> void:
	_t += delta
	var working := output_stock < MAX_OUTPUT and (input_kind == "" or input_stock > 0)
	if sails != null and working:
		sails.rotation.z += delta * 1.6
	for i in animals.size():
		var a := animals[i]
		a.position.y = absf(sin(_t * (3.0 + i) + i)) * (0.12 if id == "chicken" else 0.03)
	if not working:
		return
	progress += delta
	if progress < unit_time():
		return
	progress = 0.0
	if input_kind != "":
		input_stock -= 1
		input_pile.show_count(input_stock)
	output_stock += 1
	output_pile.show_count(output_stock)


func _build_mill() -> void:
	var stone := Color(0.85, 0.82, 0.76)
	add_child(Util.cylinder(1.0, 1.25, 2.6, stone, Vector3(0, 1.3, -0.6), 10))
	add_child(Util.cylinder(0.0, 1.15, 1.0, Color(0.7, 0.35, 0.25), Vector3(0, 3.1, -0.6), 10))
	add_child(Util.box(Vector3(0.6, 1.0, 0.1), Color(0.55, 0.38, 0.26), Vector3(0, 0.5, 0.55), 0.2))
	sails = Node3D.new()
	sails.position = Vector3(0, 2.6, 0.55)
	add_child(sails)
	for k in 4:
		var arm := Node3D.new()
		arm.rotation.z = k * PI * 0.5
		sails.add_child(arm)
		arm.add_child(Util.box(Vector3(0.12, 1.6, 0.06), Color(0.55, 0.38, 0.26), Vector3(0, 0.85, 0), 0.2))
		arm.add_child(Util.box(Vector3(0.5, 1.2, 0.03), Color(0.97, 0.95, 0.9), Vector3(0.3, 1.0, 0), 0.1))


func _build_coop() -> void:
	var wood := Color(0.82, 0.4, 0.3)
	add_child(Util.box(Vector3(2.2, 1.3, 1.6), wood, Vector3(0, 0.65, -1.0), 0.2))
	var roof := Util.box(Vector3(2.5, 0.12, 1.2), Color(0.45, 0.32, 0.25), Vector3(0, 1.55, -1.45), 0.3)
	roof.rotation_degrees = Vector3(35, 0, 0)
	add_child(roof)
	var roof2 := Util.box(Vector3(2.5, 0.12, 1.2), Color(0.45, 0.32, 0.25), Vector3(0, 1.55, -0.55), 0.3)
	roof2.rotation_degrees = Vector3(-35, 0, 0)
	add_child(roof2)
	add_child(Util.box(Vector3(0.5, 0.6, 0.06), Color(0.3, 0.2, 0.15), Vector3(0, 0.3, -0.18), 0.2))
	# kleiner Auslauf mit Hühnern
	for i in 4:
		var hen := Node3D.new()
		hen.rotation.y = randf() * TAU
		var p := Vector3(-1.8 + i * 1.2, 0, 0.3 + (i % 2) * 0.4)
		var root := Node3D.new()
		root.position = p
		root.add_child(hen)
		add_child(root)
		hen.add_child(Util.sphere(0.22, Color(0.98, 0.97, 0.94), Vector3(0, 0.24, 0)))
		hen.add_child(Util.sphere(0.13, Color(0.98, 0.97, 0.94), Vector3(0, 0.45, -0.14)))
		hen.add_child(Util.sphere(0.05, Color(0.9, 0.2, 0.2), Vector3(0, 0.58, -0.14)))
		hen.add_child(Util.sphere(0.04, Color(0.98, 0.7, 0.2), Vector3(0, 0.44, -0.27)))
		animals.append(hen)


func _build_barn() -> void:
	var red := Color(0.75, 0.25, 0.22)
	add_child(Util.box(Vector3(2.8, 1.8, 1.6), red, Vector3(0, 0.9, -1.2), 0.2))
	add_child(Util.box(Vector3(3.0, 0.16, 1.8), Color(0.35, 0.3, 0.28), Vector3(0, 1.9, -1.2), 0.3))
	add_child(Util.box(Vector3(0.9, 1.1, 0.06), Color(0.97, 0.95, 0.9), Vector3(0, 0.55, -0.38), 0.2))
	# zwei Kühe vor dem Stall
	for i in 2:
		var cow := Node3D.new()
		cow.position = Vector3(-1.0 + i * 2.0, 0, 0.5)
		cow.rotation.y = 0.4 - i * 0.8
		add_child(cow)
		var body := Util.box(Vector3(0.55, 0.5, 1.0), Color(0.98, 0.98, 0.96), Vector3(0, 0.6, 0), 0.4)
		cow.add_child(body)
		cow.add_child(Util.box(Vector3(0.3, 0.2, 0.35), Color(0.15, 0.15, 0.15), Vector3(0.1, 0.75, 0.1), 0.5))
		cow.add_child(Util.box(Vector3(0.36, 0.34, 0.36), Color(0.98, 0.98, 0.96), Vector3(0, 0.75, -0.62), 0.4))
		cow.add_child(Util.box(Vector3(0.3, 0.14, 0.12), Color(0.95, 0.7, 0.7), Vector3(0, 0.66, -0.82), 0.4))
		for lx in [-0.18, 0.18]:
			for lz in [-0.35, 0.35]:
				cow.add_child(Util.box(Vector3(0.1, 0.36, 0.1), Color(0.95, 0.95, 0.93), Vector3(lx, 0.18, lz), 0.3))
		animals.append(cow)
