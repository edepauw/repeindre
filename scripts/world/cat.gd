extends Node3D

var room: Node3D
var def: Dictionary
var target := Vector3.ZERO
var wait := 1.0
var body: Node3D
var tail: Node3D
var _t := 0.0


func setup(r: Node3D) -> void:
	room = r
	def = r.def
	var fur := Geo.std(Color(0.95, 0.6, 0.25), 0.9)
	var dark := Geo.std(Color(0.2, 0.15, 0.1), 0.6)
	body = Node3D.new()
	add_child(body)
	Geo.sphere(body, 0.16, Vector3(0, 0.2, 0), fur, Vector3(1.0, 0.85, 1.7))
	var head := Geo.sphere(body, 0.11, Vector3(0, 0.33, -0.26), fur)
	Geo.box(head, Vector3(0.05, 0.08, 0.03), Vector3(-0.06, 0.1, 0), fur, false, Vector3(0, 0, 0.4))
	Geo.box(head, Vector3(0.05, 0.08, 0.03), Vector3(0.06, 0.1, 0), fur, false, Vector3(0, 0, -0.4))
	Geo.sphere(head, 0.018, Vector3(-0.04, 0.02, -0.1), dark)
	Geo.sphere(head, 0.018, Vector3(0.04, 0.02, -0.1), dark)
	for p in [Vector3(-0.08, 0.06, -0.15), Vector3(0.08, 0.06, -0.15), Vector3(-0.08, 0.06, 0.15), Vector3(0.08, 0.06, 0.15)]:
		Geo.cyl(body, 0.03, 0.12, p, fur)
	tail = Node3D.new()
	tail.position = Vector3(0, 0.25, 0.26)
	body.add_child(tail)
	Geo.cyl(tail, 0.025, 0.32, Vector3(0, 0.14, 0.05), fur, Vector3(0.4, 0, 0))
	var y := BuildingLayout.floor_y(def.floor)
	position = Vector3(lerpf(def.x0 + 0.6, def.x1 - 0.6, 0.5), y, lerpf(def.z0 + 0.6, def.z1 - 0.6, 0.5))
	target = position
	var prompt := func() -> String:
		return "Caresser le chat"
	var use := func() -> void:
		Sfx.play_var("meow", 0.12)
		var flags: Dictionary = Game.room_data(room.id).flags
		if not flags.get("cat_gift", false):
			flags["cat_gift"] = true
			Game.keys += 1
			Game.stats_changed.emit()
			Game.toast.emit("Le chat ronronne… et pousse une clé vers toi.", "big")
		else:
			Game.toast.emit("Le chat ronronne.", "info")
		wait = 3.0
		var tw := create_tween()
		tw.tween_property(body, "scale", Vector3(1.15, 0.85, 1.1), 0.12)
		tw.tween_property(body, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_ELASTIC)
	Interactable.make(self, Vector3(0.5, 0.6, 0.8), Vector3(0, 0.3, 0), prompt, use)


func _process(delta: float) -> void:
	_t += delta
	tail.rotation.z = sin(_t * 3.0) * 0.5
	if wait > 0.0:
		wait -= delta
		if wait <= 0.0:
			var y := BuildingLayout.floor_y(def.floor)
			target = Vector3(randf_range(def.x0 + 0.5, def.x1 - 0.5), y, randf_range(def.z0 + 0.5, def.z1 - 0.5))
		return
	var to := target - position
	to.y = 0.0
	if to.length() < 0.05:
		wait = randf_range(2.0, 6.0)
		return
	var dir := to.normalized()
	position += dir * minf(delta * 0.7, to.length())
	rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), delta * 6.0)
	body.position.y = absf(sin(_t * 12.0)) * 0.02
