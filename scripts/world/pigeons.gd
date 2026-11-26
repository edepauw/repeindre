extends Node3D

var room: Node3D
var birds: Array[Node3D] = []
var flown := false
var exit_point := Vector3.ZERO
var _t := 0.0


func setup(r: Node3D) -> void:
	room = r
	var def: Dictionary = r.def
	var wi := 0
	for i in r.walls_def.size():
		if r.walls_def[i].get("window", false):
			wi = i
	var wd: Dictionary = r.walls_def[wi]
	var hole: Rect2 = wd.hole
	exit_point = r.wall_point(wi, hole.position.x + hole.size.x * 0.5, hole.position.y + hole.size.y * 0.5, -1.0)
	var grey := Geo.std(Color(0.55, 0.57, 0.62), 0.8)
	var neck := Geo.std(Color(0.35, 0.5, 0.45), 0.5, 0.3)
	for k in 4:
		var b := Node3D.new()
		add_child(b)
		Geo.sphere(b, 0.1, Vector3(0, 0.1, 0), grey, Vector3(0.9, 0.8, 1.4))
		Geo.sphere(b, 0.06, Vector3(0, 0.2, -0.1), neck)
		Geo.cyl(b, 0.012, 0.05, Vector3(0, 0.2, -0.17), Geo.std(Color(0.9, 0.7, 0.3)), Vector3(PI * 0.5, 0, 0), 0.003)
		b.position = r.wall_point(wi, hole.position.x + hole.size.x * (0.2 + 0.2 * k), 0.0, 0.5 + 0.35 * (k % 2))
		b.rotation.y = randf() * TAU
		birds.append(b)


func _process(delta: float) -> void:
	_t += delta
	if flown:
		return
	for b in birds:
		b.rotation.x = maxf(0.0, sin(_t * 4.0 + b.position.x * 7.0)) * 0.4
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for b in birds:
		if cam.global_position.distance_to(b.global_position) < 2.6:
			_fly()
			return


func _fly() -> void:
	flown = true
	Game.room_data(room.id).flags["pigeons_gone"] = true
	Sfx.play("flutter")
	Game.toast.emit("Des pigeons s'envolent par la fenêtre !", "info")
	for b in birds:
		var tw := create_tween()
		var mid := b.position.lerp(exit_point, 0.5) + Vector3(randf_range(-0.4, 0.4), 1.2, randf_range(-0.4, 0.4))
		tw.tween_property(b, "position", mid, 0.5).set_trans(Tween.TRANS_SINE)
		tw.tween_property(b, "position", exit_point + Vector3(0, 0.5, 0), 0.6)
		tw.tween_callback(b.queue_free)
