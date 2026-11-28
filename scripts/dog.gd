extends Node3D
## Der Hofhund: läuft dir hinterher und verscheucht Krähen. Er ist nicht besonders schnell
## und kümmert sich immer nur um eine Krähe, bei vielen Krähen musst du selbst mit ran.
## (Ohne class_name, damit Updates ohne neues APK funktionieren.)

const SPEED := 4.6
const FOLLOW_DIST := 1.6

var game: Game
var chase = null
var model: Node3D
var tail: Node3D
var walk_time := 0.0
var bark_cooldown := 0.0


func setup(g: Game) -> void:
	game = g


func _ready() -> void:
	model = Node3D.new()
	add_child(model)
	var fur := Color(0.85, 0.6, 0.35)
	var light := Color(0.98, 0.92, 0.82)
	model.add_child(Util.box(Vector3(0.36, 0.32, 0.7), fur, Vector3(0, 0.42, 0), 0.45))
	model.add_child(Util.box(Vector3(0.34, 0.32, 0.32), fur, Vector3(0, 0.66, -0.42), 0.45))
	model.add_child(Util.box(Vector3(0.2, 0.16, 0.2), light, Vector3(0, 0.6, -0.62), 0.45))
	model.add_child(Util.sphere(0.05, Color(0.1, 0.1, 0.1), Vector3(0, 0.64, -0.73)))
	for x in [-0.12, 0.12]:
		model.add_child(Util.sphere(0.035, Color(0.1, 0.1, 0.1), Vector3(x, 0.74, -0.58)))
		var ear := Util.box(Vector3(0.1, 0.16, 0.06), fur.darkened(0.25), Vector3(x * 1.4, 0.84, -0.4), 0.4)
		model.add_child(ear)
	for lx in [-0.12, 0.12]:
		for lz in [-0.22, 0.22]:
			model.add_child(Util.box(Vector3(0.1, 0.28, 0.1), light, Vector3(lx, 0.14, lz), 0.4))
	tail = Node3D.new()
	tail.position = Vector3(0, 0.55, 0.35)
	tail.add_child(Util.box(Vector3(0.07, 0.07, 0.3), fur, Vector3(0, 0.08, 0.12), 0.5))
	model.add_child(tail)


func _process(delta: float) -> void:
	bark_cooldown -= delta
	tail.rotation.y = sin(Time.get_ticks_msec() / 90.0) * 0.6
	if chase != null and (not is_instance_valid(chase) or chase.state != chase.State.EAT):
		chase = null
	if chase == null:
		for c in game.crows:
			if is_instance_valid(c) and c.state == c.State.EAT:
				chase = c
				break
	var target: Vector3
	var reach := 0.3
	if chase != null:
		target = chase.position
		if bark_cooldown <= 0.0:
			bark_cooldown = 3.0
			game.popup_text(position, "Wuff!", Color(0.95, 0.75, 0.4))
	else:
		target = game.player.position + Vector3(0.9, 0, 0.9)
		reach = FOLLOW_DIST
	var to := target - position
	to.y = 0.0
	if to.length() <= reach:
		model.position.y = lerpf(model.position.y, 0.0, 0.2)
		return
	var dir := to.normalized()
	var spd := SPEED * (1.4 if chase == null and to.length() > 6.0 else 1.0)
	position += dir * minf(to.length(), spd * delta)
	model.rotation.y = lerp_angle(model.rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-12.0 * delta))
	walk_time += delta
	model.position.y = absf(sin(walk_time * 16.0)) * 0.08
