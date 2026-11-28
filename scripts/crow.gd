extends Node3D
## Eine Krähe: fliegt in ein Beet oder ins Weizenfeld und frisst reife Pflanzen.
## Wer hinläuft (Spieler oder Hofhund), verscheucht sie. Sie zerstört nichts dauerhaft,
## die Pflanzen wachsen einfach nach.
## (Ohne class_name, damit Updates ohne neues APK funktionieren.)

enum State { FLY_IN, EAT, FLY_AWAY }

const SCARE_RADIUS := 2.0
const EAT_INTERVAL := 2.2
const MAX_BITES := 10

var game: Game
var field: Field
var state := State.FLY_IN
var target := Vector3.ZERO
var start := Vector3.ZERO
var t := 0.0
var bites := 0
var eat_timer := 0.0
var body: Node3D
var wing_l: Node3D
var wing_r: Node3D
var scared := false


func setup(g: Game, f: Field) -> void:
	game = g
	field = f


func _ready() -> void:
	body = Node3D.new()
	add_child(body)
	var black := Color(0.16, 0.16, 0.2)
	var b := Util.sphere(0.22, black, Vector3(0, 0.3, 0))
	b.scale = Vector3(0.9, 0.85, 1.3)
	body.add_child(b)
	body.add_child(Util.sphere(0.14, black, Vector3(0, 0.48, -0.25)))
	body.add_child(Util.box(Vector3(0.07, 0.06, 0.16), Color(0.95, 0.75, 0.2), Vector3(0, 0.46, -0.42), 0.3))
	body.add_child(Util.sphere(0.035, Color(1, 1, 1), Vector3(0.08, 0.52, -0.33)))
	body.add_child(Util.sphere(0.035, Color(1, 1, 1), Vector3(-0.08, 0.52, -0.33)))
	body.add_child(Util.box(Vector3(0.16, 0.04, 0.24), black, Vector3(0, 0.33, 0.3), 0.3))
	wing_l = Node3D.new()
	wing_l.position = Vector3(-0.15, 0.36, 0)
	wing_l.add_child(Util.box(Vector3(0.36, 0.04, 0.26), black.lightened(0.08), Vector3(-0.18, 0, 0), 0.3))
	body.add_child(wing_l)
	wing_r = Node3D.new()
	wing_r.position = Vector3(0.15, 0.36, 0)
	wing_r.add_child(Util.box(Vector3(0.36, 0.04, 0.26), black.lightened(0.08), Vector3(0.18, 0, 0), 0.3))
	body.add_child(wing_r)
	target = field.nearest_grown(position + Vector3(0, -position.y, 0))
	if target == Vector3.INF:
		target = field.position
	start = position
	_face(target - start)


func _process(delta: float) -> void:
	t += delta
	match state:
		State.FLY_IN:
			var k := minf(1.0, t / 2.5)
			position = start.lerp(target, k)
			position.y = lerpf(start.y, 0.0, k) + sin(k * PI) * 1.5
			_flap(true)
			if k >= 1.0:
				state = State.EAT
				t = 0.0
		State.EAT:
			_flap(false)
			body.position.y = absf(sin(t * 9.0)) * 0.06 if fmod(t, 1.0) < 0.4 else 0.0
			if _threatened():
				scare()
				return
			eat_timer -= delta
			if eat_timer <= 0.0:
				eat_timer = EAT_INTERVAL
				if field.eat_near(position):
					bites += 1
					game.on_harvest(position)
				if bites >= MAX_BITES:
					_fly_off()
					return
				var next := field.nearest_grown(position)
				if next == Vector3.INF:
					_fly_off()
					return
				if next.distance_to(position) > 0.3:
					_face(next - position)
					var tw := create_tween()
					tw.tween_property(self, "position", next, 0.5)
		State.FLY_AWAY:
			_flap(true)
			position += (target - start).normalized() * delta * 9.0
			position.y += delta * 4.0
			if position.y > 14.0:
				game.crows.erase(self)
				queue_free()


func _threatened() -> bool:
	if position.distance_to(game.player.position) < SCARE_RADIUS:
		return true
	if game.dog != null and game.dog.visible and position.distance_to(game.dog.position) < SCARE_RADIUS * 0.75:
		return true
	return false


func scare() -> void:
	scared = true
	game.on_crow_scared(self)
	_fly_off()


func _fly_off() -> void:
	state = State.FLY_AWAY
	start = position
	target = position + Vector3(randf_range(-1, 1), 0, -1).normalized() * 10.0
	_face(target - start)
	if scared:
		game.popup_text(position, "Kraa!", Color(0.25, 0.25, 0.3))


func _face(dir: Vector3) -> void:
	dir.y = 0.0
	if dir.length() > 0.01:
		rotation.y = atan2(-dir.x, -dir.z)


func _flap(flying: bool) -> void:
	var a := sin(t * 22.0) * 0.9 if flying else 0.0
	wing_l.rotation.z = a
	wing_r.rotation.z = -a
