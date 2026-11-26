extends Node3D

var talk_time := 0.0
var _t := 0.0
var body: Node3D
var head: Node3D
var base_y := 0.0


func attach(figure: Node3D) -> void:
	body = figure.get_node("Body")
	head = body.get_node("Head")
	base_y = body.position.y


func talk(seconds: float) -> void:
	talk_time = maxf(talk_time, seconds)


func _process(delta: float) -> void:
	_t += delta
	if body == null:
		return
	body.position.y = base_y + sin(_t * 1.6) * 0.012
	if talk_time > 0.0:
		talk_time -= delta
		head.rotation.x = sin(_t * 14.0) * 0.08
		head.rotation.z = sin(_t * 5.0) * 0.06
	else:
		head.rotation.x = lerpf(head.rotation.x, sin(_t * 0.5) * 0.05, delta * 3.0)
		head.rotation.z = lerpf(head.rotation.z, 0.0, delta * 3.0)
	var cam := get_viewport().get_camera_3d()
	if cam:
		var to := cam.global_position - global_position
		var target := atan2(-to.x, -to.z) - global_rotation.y
		var cur := head.rotation.y
		head.rotation.y = lerp_angle(cur, clampf(wrapf(target, -PI, PI), -0.9, 0.9), delta * 3.0)
