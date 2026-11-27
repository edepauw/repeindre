class_name Player
extends CharacterBody3D

signal paint_hint(text: String)

const WALK := 4.2
const SPRINT := 7.0
const GRAVITY := 18.0
const JUMP := 5.5

var world: Node
var head: Node3D
var cam: Camera3D
var view: Node3D
var tools_nodes: Array[Node3D] = []
var tip_mats: Array[StandardMaterial3D] = []
var pot_view: Node3D
var pot_levels: Array[Node3D] = []
var pots: Array[Node3D] = []
var flashlight: SpotLight3D
var particles: CPUParticles3D
var pitch := 0.0
var yaw := 0.0
var focus: Interactable
var aim_state := "none"
var aim_room := -1
var aim_wall := -1
var brush_screen_radius := 0.0
var brush_key := Vector2i(-1, -1)
var brush_uv := Vector2.ZERO
var painting := false
var _step_dist := 0.0
var _bob := 0.0
var _sway := Vector2.ZERO
var _stroke := 0.0
var _no_paint_cd := 0.0
var _high_cd := 0.0
var flash_forced := false
var flash_user := false


func _ready() -> void:
	collision_layer = 8
	collision_mask = 1
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.75
	cs.shape = cap
	cs.position.y = 0.875
	add_child(cs)
	floor_snap_length = 0.3
	head = Node3D.new()
	head.position.y = 1.62
	add_child(head)
	cam = Camera3D.new()
	cam.fov = float(Game.settings.fov)
	cam.near = 0.03
	cam.far = 1500.0
	head.add_child(cam)
	flashlight = SpotLight3D.new()
	flashlight.light_energy = 3.0
	flashlight.spot_range = 14.0
	flashlight.spot_angle = 28.0
	flashlight.light_color = Color(1.0, 0.95, 0.85)
	flashlight.shadow_enabled = true
	flashlight.visible = false
	flashlight.position = Vector3(0.2, -0.1, 0)
	cam.add_child(flashlight)
	view = Node3D.new()
	view.position = Vector3(0.32, -0.3, -0.55)
	cam.add_child(view)
	_build_tools()
	_build_pots()
	particles = CPUParticles3D.new()
	particles.top_level = true
	particles.amount = 40
	particles.lifetime = 0.6
	particles.emitting = false
	particles.direction = Vector3(0, 0, 1)
	particles.spread = 50.0
	particles.initial_velocity_min = 0.6
	particles.initial_velocity_max = 1.6
	particles.gravity = Vector3(0, -7.0, 0)
	particles.scale_amount_min = 0.4
	particles.scale_amount_max = 1.0
	var sm := SphereMesh.new()
	sm.radius = 0.012
	sm.height = 0.024
	sm.radial_segments = 6
	sm.rings = 3
	var pm := StandardMaterial3D.new()
	pm.vertex_color_use_as_albedo = true
	pm.roughness = 0.3
	sm.material = pm
	particles.mesh = sm
	add_child(particles)
	Game.tool_changed.connect(_refresh_tool)
	Game.paint_changed.connect(_refresh_pots)
	Game.stats_changed.connect(_refresh_pots)
	_refresh_tool()


func _build_tools() -> void:
	var wood := Geo.std(Color(0.55, 0.38, 0.22), 0.6)
	var metal := Geo.std(Color(0.75, 0.75, 0.78), 0.3, 0.9)
	var plastic := Geo.std(Color(0.9, 0.45, 0.15), 0.5)
	for i in Balance.TOOLS.size():
		var t := Node3D.new()
		view.add_child(t)
		var tip := StandardMaterial3D.new()
		tip.roughness = 0.45
		tip_mats.append(tip)
		match i:
			0:
				var brush := _model(t, "res://models/pinceau.glb", tip)
				brush.position = Vector3(-0.04, 0.07, 0.08)
				brush.rotation = Vector3(-1.05, 0.3, 0.15)
				brush.scale = Vector3.ONE * 1.6
			1:
				var sp := _model(t, "res://models/spalter.glb", tip)
				sp.position = Vector3(-0.05, 0.05, 0.02)
				sp.rotation = Vector3(-1.0, 0.2, 0.05)
				sp.scale = Vector3.ONE * 1.35
			2, 3, 4:
				var files := ["res://models/petit_rouleau.glb", "res://models/grand_rouleau.glb", "res://models/perche.glb"]
				var roller := _model(t, files[i - 2], tip)
				roller.position = Vector3(0, 0.06, -0.24)
				roller.rotation = Vector3(0.1, 0.0, 0.0)
				roller.scale = Vector3.ONE * 1.25
			5:
				var gun := _model(t, "res://models/pistolet.glb", tip)
				gun.position = Vector3(-0.02, 0.1, -0.08)
				gun.rotation = Vector3(0.05, 0.55, 0.0)
				gun.scale = Vector3.ONE * 1.5
		tools_nodes.append(t)



func _build_pots() -> void:
	pot_view = Node3D.new()
	pot_view.position = Vector3(-0.33, -0.39, -0.6)
	cam.add_child(pot_view)
	var pm := StandardMaterial3D.new()
	pm.roughness = 0.22
	tip_mats.append(pm)
	for k in 2:
		var holder := Node3D.new()
		pot_view.add_child(holder)
		var pot := _model(holder, "res://models/pot.glb", pm)
		pot.scale = Vector3.ONE * 1.0
		holder.position = Vector3(-0.115 * k, -0.015 * k, 0.03 * k)
		holder.rotation = Vector3(0.55, 0.3 - 0.2 * k, 0.08)
		pots.append(holder)
		var lv := pot.find_child("PaintLevel", true, false) as Node3D
		pot_levels.append(lv)
	_refresh_pots()


func _refresh_pots() -> void:
	if pots.is_empty():
		return
	var two := Game.transport_level >= 1
	pots[1].visible = two
	var per := Game.capacity() / (2.0 if two else 1.0)
	var left := Game.paint
	for k in pots.size():
		var amount := clampf(left, 0.0, per)
		left -= amount
		var lv := pot_levels[k]
		if lv:
			var t := amount / maxf(per, 0.001)
			lv.visible = t > 0.01
			lv.position.y = lerpf(0.012, 0.108, t)

func _model(parent: Node3D, path: String, paint_mat: Material) -> Node3D:
	var scene: PackedScene = load(path)
	var inst := scene.instantiate() as Node3D
	parent.add_child(inst)
	for mi: MeshInstance3D in inst.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m and m.resource_name == "Paint":
				mi.set_surface_override_material(s, paint_mat)
	return inst


func _refresh_tool() -> void:
	for i in tools_nodes.size():
		tools_nodes[i].visible = i == Game.current_tool
	var c := Game.color(Game.current_color)
	for m in tip_mats:
		m.albedo_color = c
	particles.color = c
	var tw := create_tween()
	view.position.y = -0.45
	tw.tween_property(view, "position:y", -0.3, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func teleport(pos: Vector3, yaw_deg: float, pitch_deg := 0.0) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	yaw = deg_to_rad(yaw_deg)
	pitch = deg_to_rad(pitch_deg)
	rotation.y = yaw
	head.rotation.x = pitch
	brush_key = Vector2i(-1, -1)


func _unhandled_input(event: InputEvent) -> void:
	if Game.ui_blocking or not Game.playing:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := float(Game.settings.sensitivity) * 0.01
		yaw -= event.relative.x * s
		pitch = clampf(pitch - event.relative.y * s, deg_to_rad(-88), deg_to_rad(88))
		rotation.y = yaw
		head.rotation.x = pitch
		_sway += event.relative * 0.0004
	elif event.is_action_pressed("interact"):
		if focus and is_instance_valid(focus):
			focus.use()
	elif event.is_action_pressed("tool_next"):
		Game.cycle_tool(1)
	elif event.is_action_pressed("tool_prev"):
		Game.cycle_tool(-1)
	elif event.is_action_pressed("color_next"):
		Game.cycle_color(1)
	elif event.is_action_pressed("color_prev"):
		Game.cycle_color(-1)
	elif event.is_action_pressed("bomb"):
		if world:
			world.place_bomb()
	elif event.is_action_pressed("flashlight"):
		flash_user = not flash_user
		Sfx.play("click")
	else:
		for i in 6:
			if event.is_action_pressed("tool_%d" % (i + 1)):
				Game.select_tool(i)


func _physics_process(delta: float) -> void:
	var active := Game.playing and not Game.ui_blocking
	var dir := Vector3.ZERO
	if active:
		var iv := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		dir = (transform.basis * Vector3(iv.x, 0, iv.y)).normalized()
	var spd := SPRINT if Input.is_action_pressed("sprint") else WALK
	var hv := Vector3(velocity.x, 0, velocity.z)
	hv = hv.lerp(dir * spd, clampf(delta * (12.0 if is_on_floor() else 3.0), 0.0, 1.0))
	velocity.x = hv.x
	velocity.z = hv.z
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	elif active and Input.is_action_just_pressed("jump"):
		velocity.y = JUMP
	move_and_slide()
	if global_position.y < -10.0 and world:
		world.respawn_player()
	var horiz := Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz > 0.5:
		_step_dist += horiz * delta
		_bob += horiz * delta * 2.2
		if _step_dist > (0.62 if spd == WALK else 0.8):
			_step_dist = 0.0
			Sfx.play("step%d" % (randi() % 4), randf_range(0.9, 1.1), -6.0)
	else:
		_bob = lerpf(_bob, roundf(_bob / PI) * PI, delta * 4.0)
	head.position.y = 1.62 + sin(_bob * 2.0) * 0.035
	_update_focus()
	_update_paint(delta, active)
	_update_view(delta)
	_no_paint_cd -= delta
	_high_cd -= delta
	var dark := false
	if Game.current_room_id >= 0 and world:
		var r: PaintRoom = world.get_room(Game.current_room_id)
		if r and r.is_dark and Game.room_state(r.id) != 2:
			dark = true
	flashlight.visible = dark or flash_user


func _ray(length: float, mask: int, areas: bool) -> Dictionary:
	var from := cam.global_position
	var to := from - cam.global_transform.basis.z * length
	var q := PhysicsRayQueryParameters3D.create(from, to, mask, [get_rid()])
	q.collide_with_areas = areas
	q.collide_with_bodies = true
	return get_world_3d().direct_space_state.intersect_ray(q)


func _update_focus() -> void:
	focus = null
	if not Game.playing or Game.ui_blocking:
		return
	var hit := _ray(2.8, 1 | 2, true)
	if hit and hit.collider is Interactable:
		var it: Interactable = hit.collider
		if it.prompt() != "":
			focus = it


func focus_prompt() -> String:
	if focus and is_instance_valid(focus):
		return focus.prompt()
	return ""


func _update_paint(delta: float, active: bool) -> void:
	aim_state = "none"
	aim_room = -1
	aim_wall = -1
	brush_screen_radius = 0.0
	painting = false
	var t := Game.tool_data()
	var hit := _ray(maxf(float(t.range) + 0.4, 8.0), 1, false)
	if hit.is_empty():
		_stop_paint()
		return
	var col: Object = hit.collider
	if not col.has_meta("room"):
		_stop_paint()
		return
	var dist := cam.global_position.distance_to(hit.position)
	var rid: int = col.get_meta("room")
	var wi: int = col.get_meta("wall")
	aim_room = rid
	aim_wall = wi
	var room: PaintRoom = world.get_room(rid) if world else null
	if room == null:
		_stop_paint()
		return
	var width_m := Game.tool_width_cm() / 100.0
	brush_screen_radius = (width_m * 0.5) / (maxf(dist, 0.1) * tan(deg_to_rad(cam.fov * 0.5))) * (get_viewport().get_visible_rect().size.y * 0.5)
	var st := Game.room_state(rid)
	if st == 0:
		aim_state = "locked"
		_stop_paint()
		return
	if st == 2:
		aim_state = "done"
		_stop_paint()
		return
	if dist > float(t.range):
		aim_state = "far"
		_stop_paint()
		return
	var wd: Dictionary = room.walls_def[wi]
	var p: Vector3 = hit.position
	var u: float = (p - wd.origin).dot(wd.u)
	var v: float = p.y - wd.origin.y
	if v > Game.reach_height():
		aim_state = "high"
		if active and Input.is_action_pressed("paint") and _high_cd <= 0.0:
			_high_cd = 2.5
			paint_hint.emit("Trop haut ! Il te faut une grande échelle, un échafaudage ou une perche (droguerie).")
			Sfx.play("deny", 1.0, -8.0)
		_stop_paint()
		return
	aim_state = "ok"
	if not active or not Input.is_action_pressed("paint"):
		_stop_paint()
		return
	var max_px := Game.max_paintable_px()
	if max_px <= 0:
		if _no_paint_cd <= 0.0:
			_no_paint_cd = 3.0
			paint_hint.emit("Plus de peinture ! Retourne à la droguerie" + (" ou commande au monte-charge." if Game.level("monte_charge") > 0 else "."))
			Sfx.play("deny")
		_stop_paint()
		aim_state = "empty"
		return
	var key := Vector2i(rid, wi)
	var target := Vector2(u, v)
	var r := width_m * 0.5
	var painted := 0
	if key != brush_key:
		brush_key = key
		brush_uv = target
		painted += room.paint_disc(wi, target.x, target.y, r, max_px, bool(t.soft))
	else:
		var max_step := Game.tool_speed_cms() / 100.0 * delta
		var to := target - brush_uv
		var moved := to.limit_length(max_step)
		var steps := maxi(1, int(ceil(moved.length() / maxf(r * 0.45, 0.01))))
		var start := brush_uv
		for k in steps:
			var pt := start + moved * (float(k + 1) / steps)
			painted += room.paint_disc(wi, pt.x, pt.y, r, max_px - painted, bool(t.soft))
			if painted >= max_px:
				break
		brush_uv = start + moved
	painting = true
	var brush_world: Vector3 = wd.origin + wd.u * brush_uv.x + Vector3.UP * brush_uv.y + wd.normal * 0.03
	particles.global_position = brush_world
	particles.direction = wd.normal
	particles.emitting = painted > 0
	Sfx.set_brush(1.0 if painted > 0 else 0.25, 0.9 + randf() * 0.05 if t.id == "pinceau" else 0.75)
	_stroke += delta * 9.0


func _stop_paint() -> void:
	particles.emitting = false
	Sfx.set_brush(0.0)
	if not Input.is_action_pressed("paint"):
		brush_key = Vector2i(-1, -1)


func _update_view(delta: float) -> void:
	_sway = _sway.lerp(Vector2.ZERO, delta * 8.0)
	var target := Vector3(0.32, -0.3, -0.55)
	if painting:
		target = Vector3(0.12 + sin(_stroke) * 0.03, -0.18 + cos(_stroke * 0.5) * 0.04, -0.6)
	target.x -= _sway.x
	target.y += _sway.y + sin(_bob * 2.0) * 0.012
	view.position = view.position.lerp(target, clampf(delta * 10.0, 0.0, 1.0))
	var pot_target := Vector3(-0.33 - _sway.x * 0.5, -0.39 + _sway.y * 0.5 + sin(_bob * 2.0 + 0.8) * 0.014 - (0.05 if painting else 0.0), -0.6)
	pot_view.position = pot_view.position.lerp(pot_target, clampf(delta * 8.0, 0.0, 1.0))
	view.rotation = view.rotation.lerp(Vector3(0.15 if painting else 0.0, 0.0, sin(_stroke) * 0.1 if painting else 0.0), clampf(delta * 8.0, 0.0, 1.0))
	cam.fov = lerpf(cam.fov, float(Game.settings.fov) + (6.0 if Input.is_action_pressed("sprint") and velocity.length() > 5.0 else 0.0), delta * 6.0)
