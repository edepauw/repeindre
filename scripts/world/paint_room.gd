class_name PaintRoom
extends Node3D

const DIRTY_TINTS := [Color(0.74, 0.69, 0.55), Color(0.66, 0.68, 0.58), Color(0.72, 0.64, 0.6), Color(0.62, 0.62, 0.66), Color(0.78, 0.72, 0.6)]

var id := 0
var def: Dictionary
var walls_def: Array
var wall_mats: Array[ShaderMaterial] = []
var wall_tex: Array = []
var dirty: Array[bool] = []
var wet: Array[float] = []
var light: OmniLight3D
var bulb: MeshInstance3D
var door_pivot: Node3D
var door_basis: Basis
var door_angle := 0.0
var door_label: Label3D
var center := Vector3.ZERO
var is_dark := false
var apprentice: Node3D
var _apprentice_check := 0.0
var _black_tex: ImageTexture
var accent_sticker: Node3D


func setup(room_id: int) -> void:
	id = room_id
	def = BuildingLayout.room(id)
	walls_def = BuildingLayout.walls(id)
	center = Vector3((def.x0 + def.x1) * 0.5, BuildingLayout.floor_y(def.floor), (def.z0 + def.z1) * 0.5)
	var img := Image.create(1, 1, false, Image.FORMAT_L8)
	_black_tex = ImageTexture.create_from_image(img)
	_build_walls()
	_build_window()
	_build_door()
	_build_order()
	_build_light()
	_build_trigger()
	_build_furniture()
	_build_surprise()
	_refresh_all()
	Game.mask_dirty.connect(_on_mask_dirty)
	Game.wall_completed.connect(_on_wall_completed)
	Game.room_completed.connect(_on_room_completed)
	Game.room_state_changed.connect(_on_state_changed)


func _build_walls() -> void:
	var tint: Color = DIRTY_TINTS[int(BuildingLayout.hash01(id, 7) * DIRTY_TINTS.size()) % DIRTY_TINTS.size()]
	for i in walls_def.size():
		var wd: Dictionary = walls_def[i]
		var m := ShaderMaterial.new()
		m.shader = Geo.shader("res://shaders/wall.gdshader")
		m.set_shader_parameter("noise_tex", Geo.noise())
		m.set_shader_parameter("dirty_color", tint)
		m.set_shader_parameter("seed", BuildingLayout.hash01(id, i + 11) * 10.0)
		m.set_shader_parameter("wall_size", Vector2(wd.w, wd.h))
		m.set_shader_parameter("mask", _black_tex)
		m.set_shader_parameter("palette", Game.palette_texture)
		var holes := []
		var hole: Rect2 = wd.hole
		if hole.size.x > 0.0:
			holes.append(hole)
		Geo.add_face(self, wd.origin, wd.u, wd.normal, wd.w, wd.h, holes, m, true, 0.12, {"room": id, "wall": i})
		wall_mats.append(m)
		wall_tex.append(null)
		dirty.append(false)
		wet.append(0.0)
	var y := BuildingLayout.floor_y(def.floor)
	var ceil_mat := Geo.surface_mat(7, Color(1, 1, 1), Color(1, 1, 1), 1.0)
	Geo.hquad(self, def.x0, def.x1, def.z0, def.z1, y + def.h, ceil_mat, false)
	Geo.hquad(self, def.x0, def.x1, def.z0, def.z1, y + 0.002, Geo.surface_mat(0, Color(0.52, 0.36, 0.22), Color(0.36, 0.24, 0.14), 1.0), true)
	var skirting := Geo.std(Color(0.55, 0.5, 0.42), 0.6)
	for wd in walls_def:
		var hole: Rect2 = wd.hole
		var n: Vector3 = wd.normal
		var u: Vector3 = wd.u
		var basis := Basis(u, Vector3.UP, n)
		var pieces := []
		if wd.kind == "corridor":
			pieces.append(Vector2(0.0, hole.position.x))
			pieces.append(Vector2(hole.end.x, wd.w))
		else:
			pieces.append(Vector2(0.0, wd.w))
		for pc: Vector2 in pieces:
			if pc.y - pc.x < 0.05:
				continue
			var mi := Geo.box(self, Vector3(pc.y - pc.x, 0.09, 0.025), Vector3.ZERO, skirting)
			mi.transform = Transform3D(basis, wd.origin + u * (pc.x + pc.y) * 0.5 + Vector3.UP * 0.045 + n * 0.0125)


func _build_window() -> void:
	for wd in walls_def:
		if not wd.get("window", false):
			continue
		var hole: Rect2 = wd.hole
		var u: Vector3 = wd.u
		var n: Vector3 = wd.normal
		var o: Vector3 = wd.origin
		var pm := ShaderMaterial.new()
		pm.shader = Geo.shader("res://shaders/window_view.gdshader")
		pm.set_shader_parameter("height01", clampf(def.floor / 100.0, 0.0, 1.0))
		pm.set_shader_parameter("t_off", BuildingLayout.hash01(id, 3) * 20.0)
		var po := o + u * hole.position.x + Vector3.UP * hole.position.y - n * 0.11
		var mi := MeshInstance3D.new()
		mi.mesh = Geo.face_mesh(po, u, n, hole.size.x, hole.size.y, [Rect2(0, 0, hole.size.x, hole.size.y)])
		mi.material_override = pm
		add_child(mi)
		var frame := Geo.std(Color(0.88, 0.86, 0.8), 0.55)
		var basis := Basis(u, Vector3.UP, n)
		var c := o + u * (hole.position.x + hole.size.x * 0.5) + Vector3.UP * (hole.position.y + hole.size.y * 0.5) - n * 0.05
		var parts := [
			[Vector3(hole.size.x + 0.12, 0.06, 0.14), Vector3(0, hole.size.y * 0.5 + 0.03, 0)],
			[Vector3(hole.size.x + 0.2, 0.05, 0.24), Vector3(0, -hole.size.y * 0.5 - 0.025, 0.05)],
			[Vector3(0.06, hole.size.y, 0.14), Vector3(-hole.size.x * 0.5 - 0.03, 0, 0)],
			[Vector3(0.06, hole.size.y, 0.14), Vector3(hole.size.x * 0.5 + 0.03, 0, 0)],
			[Vector3(0.04, hole.size.y, 0.05), Vector3(0, 0, -0.04)],
		]
		for p in parts:
			var b := Geo.box(self, p[0], Vector3.ZERO, frame)
			b.transform = Transform3D(basis, c + basis * p[1])


func _build_door() -> void:
	var ci := BuildingLayout.wall_index(id, "corridor")
	var wd: Dictionary = walls_def[ci]
	var hole: Rect2 = wd.hole
	var u: Vector3 = wd.u
	var n: Vector3 = wd.normal
	var o: Vector3 = wd.origin
	var basis := Basis(u, Vector3.UP, n)
	var mid := -n * BuildingLayout.WALL_GAP * 0.5
	var frame := Geo.std(Color(0.36, 0.25, 0.16), 0.6)
	var jd := BuildingLayout.WALL_GAP + 0.14
	var jambs := [
		[Vector3(0.07, hole.size.y + 0.07, jd), o + u * (hole.position.x - 0.035) + Vector3.UP * (hole.size.y + 0.07) * 0.5 + mid],
		[Vector3(0.07, hole.size.y + 0.07, jd), o + u * (hole.end.x + 0.035) + Vector3.UP * (hole.size.y + 0.07) * 0.5 + mid],
		[Vector3(hole.size.x + 0.14, 0.07, jd), o + u * (hole.position.x + hole.size.x * 0.5) + Vector3.UP * (hole.size.y + 0.035) + mid],
	]
	for j in jambs:
		var b := Geo.box(self, j[0], Vector3.ZERO, frame)
		b.transform = Transform3D(basis, j[1])
	door_pivot = Node3D.new()
	add_child(door_pivot)
	door_basis = basis
	door_pivot.transform = Transform3D(basis, o + u * hole.position.x + mid)
	var panel_mat := Geo.std(Color(0.42, 0.29, 0.19), 0.55)
	var panel := Geo.box(door_pivot, Vector3(hole.size.x - 0.02, hole.size.y - 0.02, 0.05), Vector3(hole.size.x * 0.5, hole.size.y * 0.5, 0), panel_mat, true)
	for k in 2:
		Geo.box(panel, Vector3(hole.size.x * 0.65, hole.size.y * 0.32, 0.07), Vector3(0, 0.45 - k * 0.85, 0), Geo.std(Color(0.38, 0.26, 0.17), 0.6))
	Geo.sphere(panel, 0.035, Vector3(hole.size.x * 0.38, -0.05, -0.05), Geo.std(Color(0.85, 0.7, 0.35), 0.3, 0.9))
	Geo.sphere(panel, 0.035, Vector3(hole.size.x * 0.38, -0.05, 0.05), Geo.std(Color(0.85, 0.7, 0.35), 0.3, 0.9))
	Interactable.make(door_pivot, Vector3(hole.size.x, hole.size.y, 0.4), Vector3(hole.size.x * 0.5, hole.size.y * 0.5, 0), _door_prompt, _door_use)
	var lb := Basis(-u, Vector3.UP, -n)
	door_label = Geo.label(self, "", Vector3.ZERO, 40)
	door_label.transform = Transform3D(lb, o + u * (hole.position.x + hole.size.x * 0.5) + Vector3.UP * (hole.size.y + 0.32) - n * (BuildingLayout.WALL_GAP + 0.02))
	door_label.pixel_size = 0.0035
	_set_door_angle(0.0)


func _set_door_angle(a: float) -> void:
	door_angle = a
	var o := door_pivot.position
	door_pivot.transform = Transform3D(door_basis * Basis(Vector3.UP, a), o)


func _door_prompt() -> String:
	var st := Game.room_state(id)
	if st == 0:
		if Game.keys > 0:
			return "Ouvrir avec une clé (%d)" % Game.keys
		return "Fermé à clé : le concierge vend les clés"
	return ""


func _door_use() -> void:
	if Game.room_state(id) == 0 and Game.open_room(id):
		Sfx.play("door")
		_animate_door()


func _animate_door() -> void:
	var tw := create_tween()
	tw.tween_method(_set_door_angle, door_angle, -1.85, 1.0).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _build_light() -> void:
	var y := BuildingLayout.floor_y(def.floor)
	var lp := Vector3(center.x, y + def.h - 0.45, center.z)
	var span := maxf(def.x1 - def.x0, def.z1 - def.z0)
	light = Geo.omni(self, lp, Color(1.0, 0.82, 0.6), 1.6, span * 0.85 + 2.5, true)
	light.shadow_bias = 0.08
	Geo.cyl(self, 0.006, 0.4, lp + Vector3(0, 0.25, 0), Geo.std(Color(0.1, 0.1, 0.1)))
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1, 0.9, 0.7)
	bm.emission_enabled = true
	bm.emission = Color(1.0, 0.8, 0.55)
	bm.emission_energy_multiplier = 6.0
	bulb = Geo.sphere(self, 0.06, lp, bm)


func _build_trigger() -> void:
	var a := Area3D.new()
	a.collision_layer = 0
	a.collision_mask = 8
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(def.x1 - def.x0 - 0.1, def.h, def.z1 - def.z0 - 0.1)
	cs.shape = shape
	a.add_child(cs)
	a.position = center + Vector3(0, def.h * 0.5, 0)
	add_child(a)
	a.body_entered.connect(_on_body_entered)
	a.body_exited.connect(_on_body_exited)


func _on_body_entered(_b: Node) -> void:
	Game.current_room_id = id
	Game.stats_changed.emit()


func _on_body_exited(_b: Node) -> void:
	if Game.current_room_id == id:
		Game.current_room_id = -1
		Game.stats_changed.emit()


func _build_furniture() -> void:
	var w: float = def.x1 - def.x0
	var d: float = def.z1 - def.z0
	if w < 3.0 or d < 2.6:
		return
	var sheet := Geo.std(Color(0.88, 0.87, 0.84), 0.95)
	var count := 1 + int(BuildingLayout.hash01(id, 90) * 2.0)
	for k in count:
		var px := lerpf(def.x0 + 1.2, def.x1 - 1.2, BuildingLayout.hash01(id, 91 + k))
		var pz := lerpf(def.z0 + 1.1, def.z1 - 1.1, BuildingLayout.hash01(id, 95 + k))
		if not BuildingLayout.point_free(id, Vector2(px, pz), 1.0):
			continue
		var s := Vector3(lerpf(0.7, 1.4, BuildingLayout.hash01(id, 99 + k)), lerpf(0.45, 0.85, BuildingLayout.hash01(id, 103 + k)), lerpf(0.6, 1.0, BuildingLayout.hash01(id, 107 + k)))
		var mi := Geo.sphere(self, 0.5, Vector3(px, center.y + s.y * 0.5, pz), sheet, s * Vector3(1.0, 1.0, 1.0))
		mi.rotation.y = BuildingLayout.hash01(id, 111 + k) * PI
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = Vector3(s.x * 0.85, s.y, s.z * 0.85)
		cs.shape = shape
		body.add_child(cs)
		body.position = Vector3(px, center.y + s.y * 0.5, pz)
		body.rotation.y = mi.rotation.y
		add_child(body)


func _flags() -> Dictionary:
	return Game.room_data(id).flags


func _build_surprise() -> void:
	match String(def.surprise):
		"chat":
			var cat := preload("res://scripts/world/cat.gd").new()
			add_child(cat)
			cat.setup(self)
		"piano":
			_build_piano()
		"coffre":
			_build_safe()
		"tableau":
			_build_painting()
		"noir":
			is_dark = true
		"pigeons":
			if not _flags().get("pigeons_gone", false):
				var pg := preload("res://scripts/world/pigeons.gd").new()
				add_child(pg)
				pg.setup(self)


func wall_point(wi: int, u: float, v: float, off := 0.0) -> Vector3:
	var wd: Dictionary = walls_def[wi]
	return wd.origin + wd.u * u + Vector3.UP * v + wd.normal * off


func wall_basis(wi: int) -> Basis:
	var wd: Dictionary = walls_def[wi]
	return Basis(wd.u, Vector3.UP, wd.normal)


func _build_piano() -> void:
	var sides := BuildingLayout.side_walls_by_length(id)
	if sides.is_empty() or walls_def[sides[0]].w < 2.0:
		return
	var wi: int = sides[0]
	var wd: Dictionary = walls_def[wi]
	var piano := StaticBody3D.new()
	add_child(piano)
	var body_mat := Geo.std(Color(0.06, 0.05, 0.05), 0.25, 0.1)
	var root := Node3D.new()
	piano.add_child(root)
	Geo.box(root, Vector3(1.3, 1.2, 0.55), Vector3(0, 0.6, 0), body_mat)
	Geo.box(root, Vector3(1.24, 0.06, 0.25), Vector3(0, 0.74, 0.38), Geo.std(Color(0.95, 0.94, 0.9), 0.4))
	for k in 18:
		Geo.box(root, Vector3(0.035, 0.03, 0.14), Vector3(-0.58 + k * 0.068, 0.775, 0.42), body_mat)
	Geo.box(root, Vector3(0.08, 0.7, 0.08), Vector3(-0.58, 0.35, 0.4), body_mat)
	Geo.box(root, Vector3(0.08, 0.7, 0.08), Vector3(0.58, 0.35, 0.4), body_mat)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(1.3, 1.2, 0.8)
	cs.shape = shape
	cs.position = Vector3(0, 0.6, 0.12)
	piano.add_child(cs)
	var positions := [0.8, maxf(0.8, wd.w - 0.8)]
	var state := int(_flags().get("piano_pos", 0))
	piano.transform = Transform3D(wall_basis(wi), wall_point(wi, positions[state], 0.0, 0.32))
	var prompt := func() -> String:
		return "Pousser le piano"
	var use := func() -> void:
		var s2 := 1 - int(_flags().get("piano_pos", 0))
		_flags()["piano_pos"] = s2
		Sfx.play("slide")
		var tw := create_tween()
		tw.tween_property(piano, "position", wall_point(wi, positions[s2], 0.0, 0.32), 0.9).set_trans(Tween.TRANS_SINE)
	Interactable.make(piano, Vector3(1.4, 1.3, 1.0), Vector3(0, 0.65, 0.2), prompt, use)


func _build_safe() -> void:
	var sides := BuildingLayout.side_walls_by_length(id)
	if sides.is_empty():
		return
	var wi: int = sides[mini(1, sides.size() - 1)]
	var wd: Dictionary = walls_def[wi]
	var safe := Node3D.new()
	add_child(safe)
	safe.transform = Transform3D(wall_basis(wi), wall_point(wi, minf(0.55, wd.w * 0.3), 0.0, 0.4))
	Geo.box(safe, Vector3(0.6, 0.62, 0.55), Vector3(0, 0.31, 0), Geo.std(Color(0.18, 0.28, 0.22), 0.4, 0.6), true)
	var door := Node3D.new()
	door.position = Vector3(-0.27, 0.31, 0.28)
	safe.add_child(door)
	Geo.box(door, Vector3(0.52, 0.52, 0.04), Vector3(0.26, 0, 0), Geo.std(Color(0.22, 0.33, 0.26), 0.35, 0.7))
	Geo.cyl(door, 0.07, 0.04, Vector3(0.26, 0.05, 0.03), Geo.std(Color(0.8, 0.75, 0.6), 0.3, 0.9), Vector3(PI * 0.5, 0, 0))
	if _flags().get("safe_open", false):
		door.rotation.y = -1.9
	var prompt := func() -> String:
		return "" if _flags().get("safe_open", false) else "Ouvrir le coffre-fort"
	var use := func() -> void:
		if _flags().get("safe_open", false):
			return
		_flags()["safe_open"] = true
		Sfx.play("unlock")
		var tw := create_tween()
		tw.tween_property(door, "rotation:y", -1.9, 0.8).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		if BuildingLayout.hash01(id, 333) < 0.5:
			Game.keys += 2
			Game.stats_changed.emit()
			Game.toast.emit("Le coffre contenait 2 clés !", "big")
		else:
			var v := Game.room_value(id) * 0.4 + 60.0
			Game.earn(v)
			Game.toast.emit("Le coffre contenait %s !" % Game.fmt_money(v), "big")
		Sfx.play("cash")
	Interactable.make(safe, Vector3(0.7, 0.7, 0.8), Vector3(0, 0.31, 0.1), prompt, use)


func _build_painting() -> void:
	if _flags().get("painting_taken", false):
		return
	var sides := BuildingLayout.side_walls_by_length(id)
	if sides.is_empty():
		return
	var wi: int = sides[0]
	var wd: Dictionary = walls_def[wi]
	var p := StaticBody3D.new()
	add_child(p)
	p.transform = Transform3D(wall_basis(wi), wall_point(wi, wd.w * 0.5, 1.55, 0.03))
	Geo.box(p, Vector3(0.9, 0.7, 0.05), Vector3.ZERO, Geo.std(Color(0.6, 0.45, 0.2), 0.4, 0.5))
	var art := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.76, 0.56)
	art.mesh = qm
	art.position = Vector3(0, 0, 0.03)
	var am := ShaderMaterial.new()
	am.shader = Geo.shader("res://shaders/canvas_art.gdshader")
	am.set_shader_parameter("seed", float(id))
	am.set_shader_parameter("c1", Color.from_hsv(BuildingLayout.hash01(id, 1), 0.7, 0.8))
	am.set_shader_parameter("c2", Color.from_hsv(BuildingLayout.hash01(id, 2), 0.6, 0.6))
	am.set_shader_parameter("c3", Color.from_hsv(BuildingLayout.hash01(id, 3), 0.3, 0.9))
	art.material_override = am
	p.add_child(art)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.9, 0.7, 0.06)
	cs.shape = shape
	p.add_child(cs)
	var prompt := func() -> String:
		return "Décrocher le tableau"
	var use := func() -> void:
		_flags()["painting_taken"] = true
		Game.paintings += 1
		Game.stats_changed.emit()
		Sfx.play("paper")
		Game.toast.emit("Tableau décroché. Le concierge rachète ce genre de croûte.", "good")
		var tw := create_tween()
		tw.tween_property(p, "scale", Vector3(0.01, 0.01, 0.01), 0.25)
		tw.tween_callback(p.queue_free)
	Interactable.make(p, Vector3(1.0, 0.8, 0.3), Vector3.ZERO, prompt, use)


func _refresh_all() -> void:
	var st := Game.room_state(id)
	var colors := Game.room_colors(id)
	for i in wall_mats.size():
		var m := wall_mats[i]
		var ci: int = colors[i] if i < colors.size() else -1
		m.set_shader_parameter("paint_color", Game.color(ci if ci >= 0 else Game.current_color))
		if st == 2:
			m.set_shader_parameter("full", 1.0)
			m.set_shader_parameter("mask", _black_tex)
		elif st == 1:
			var w: Dictionary = Game.rooms[id].walls[i]
			m.set_shader_parameter("full", 1.0 if w.done else 0.0)
			_upload(i)
		else:
			m.set_shader_parameter("full", 0.0)
			m.set_shader_parameter("mask", _black_tex)
	if st > 0:
		_set_door_angle(-1.85)
	_update_label()
	_update_light()


func _update_label() -> void:
	var st := Game.room_state(id)
	var statuses := ["FERMÉ À CLÉ", "EN COURS · %d %%" % int(Game.room_painted_ratio(id) * 100.0), "TERMINÉE"]
	var status: String = statuses[st]
	var o := Orders.get_order(id)
	if not o.is_empty():
		status = "VENDU à %s · %s" % [o.buyer, status]
	door_label.text = "%s · %s\n%s" % [def.label, def.name, status]
	door_label.modulate = [Color(1.0, 0.55, 0.45), Color(1.0, 0.85, 0.5), Color(0.6, 1.0, 0.65)][st]


func _update_light() -> void:
	var st := Game.room_state(id)
	var on := not is_dark or st == 2
	light.visible = on
	light.light_energy = 2.0 if st == 2 else 1.5
	(bulb.material_override as StandardMaterial3D).emission_energy_multiplier = 6.0 if on else 0.0


func _upload(i: int) -> void:
	if Game.room_state(id) != 1:
		return
	var wd: Dictionary = walls_def[i]
	var data: PackedByteArray = Game.rooms[id].walls[i].data
	if data.size() != wd.pw * wd.ph:
		return
	var img := Image.create_from_data(wd.pw, wd.ph, false, Image.FORMAT_L8, data)
	if wall_tex[i] == null:
		wall_tex[i] = ImageTexture.create_from_image(img)
	else:
		(wall_tex[i] as ImageTexture).update(img)
	wall_mats[i].set_shader_parameter("mask", wall_tex[i])


func paint_disc(wi: int, u: float, v: float, radius: float, max_px: int, soft: bool) -> int:
	if Game.room_state(id) != 1 or max_px <= 0:
		return 0
	var w: Dictionary = Game.rooms[id].walls[wi]
	var col := Game.current_color
	if w.done and int(w.color) == col:
		return 0
	var val := col + 1
	var wd: Dictionary = walls_def[wi]
	var pw: int = wd.pw
	var ph: int = wd.ph
	var data: PackedByteArray = w.data
	var s := 100.0 / Balance.PX_CM
	var res := _stamp(data, pw, ph, u * s - 0.5, v * s - 0.5, radius * s, max_px, val)
	if soft:
		for k in 5:
			var a := randf() * TAU
			var dd := randf_range(0.8, 1.35) * radius * s
			res += _stamp(data, pw, ph, u * s - 0.5 + cos(a) * dd, v * s - 0.5 + sin(a) * dd, radius * s * randf_range(0.1, 0.25), max_px - res.x - res.y, val)
	var count := res.x + res.y
	if count > 0:
		w.data = data
		if w.done:
			wall_mats[wi].set_shader_parameter("full", 0.0)
		wall_mats[wi].set_shader_parameter("paint_color", Game.color(col))
		dirty[wi] = true
		wet[wi] = 1.0
		Game.register_paint(id, wi, res.x, res.y, true, col)
	return count


func _stamp(data: PackedByteArray, pw: int, ph: int, cx: float, cy: float, r: float, max_px: int, val: int) -> Vector2i:
	var res := Vector2i.ZERO
	if max_px <= 0:
		return res
	r = maxf(r, 0.75)
	var y0 := maxi(0, int(floor(cy - r)))
	var y1 := mini(ph - 1, int(ceil(cy + r)))
	var r2 := r * r
	for y in range(y0, y1 + 1):
		var dy := float(y) - cy
		var rem := r2 - dy * dy
		if rem < 0.0:
			continue
		var half := sqrt(rem)
		var xa := maxi(0, int(ceil(cx - half)))
		var xb := mini(pw - 1, int(floor(cx + half)))
		var row := y * pw
		for x in range(xa, xb + 1):
			var cur := data[row + x]
			if cur != val and cur != 255:
				data[row + x] = val
				if cur == 0:
					res.x += 1
				else:
					res.y += 1
				if res.x + res.y >= max_px:
					return res
	return res


func wall_color(wi: int) -> Color:
	var want := Orders.wanted(id, wi)
	if want >= 0:
		return Game.color(want)
	var colors := Game.room_colors(id)
	var ci: int = colors[wi] if wi < colors.size() else -1
	return Game.color(ci if ci >= 0 else Game.current_color)


func _process(delta: float) -> void:
	for i in dirty.size():
		if dirty[i]:
			dirty[i] = false
			_upload(i)
		if wet[i] > 0.0:
			wet[i] = maxf(0.0, wet[i] - delta * 0.12)
			wall_mats[i].set_shader_parameter("wet", wet[i])
	_apprentice_check -= delta
	if _apprentice_check <= 0.0:
		_apprentice_check = 0.7
		_update_apprentice()
		if Game.room_state(id) == 1:
			_update_label()
	if apprentice:
		var arm := apprentice.get_node_or_null("Body/ArmR")
		if arm:
			arm.rotation.x = -1.2 + sin(Time.get_ticks_msec() * 0.006) * 0.6


func _update_apprentice() -> void:
	var here := Game.apprentice_room() == id
	if here and apprentice == null:
		apprentice = Geo.figure(self, Color(0.93, 0.93, 0.9), Color(0.92, 0.75, 0.62), Color(0.95, 0.95, 0.95))
		var sides := BuildingLayout.side_walls_by_length(id)
		var wi: int = sides[0] if not sides.is_empty() else 0
		apprentice.transform = Transform3D(wall_basis(wi) * Basis(Vector3.UP, PI), wall_point(wi, walls_def[wi].w * 0.5, 0.0, 0.7))
		Geo.label(apprentice, "Apprenti", Vector3(0, 2.05, 0), 36, Color(1, 1, 1)).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	elif not here and apprentice:
		apprentice.queue_free()
		apprentice = null


func _on_mask_dirty(rid: int, wi: int) -> void:
	if rid == id and wi < dirty.size():
		dirty[wi] = true
		wet[wi] = maxf(wet[wi], 0.6)
		if Game.room_state(id) == 1:
			var w: Dictionary = Game.rooms[id].walls[wi]
			if not w.done:
				wall_mats[wi].set_shader_parameter("full", 0.0)
			if int(w.color) >= 0:
				wall_mats[wi].set_shader_parameter("paint_color", Game.color(int(w.color)))


func _on_wall_completed(rid: int, wi: int) -> void:
	if rid != id:
		return
	var m := wall_mats[wi]
	var colors := Game.room_colors(id)
	if wi < colors.size() and colors[wi] >= 0:
		m.set_shader_parameter("paint_color", Game.color(colors[wi]))
	var tw := create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter("full", v), 0.0, 1.0, 0.6)
	wet[wi] = 1.0
	if Game.room_state(id) == 2 or Orders.accepts(id, wi, int(Game.room_colors(id)[wi])):
		Sfx.play("sparkle", 1.0, -4.0)
	_update_sticker()


func _on_room_completed(rid: int) -> void:
	if rid != id:
		return
	_update_label()
	_update_light()
	var colors := Game.room_colors(id)
	var p := CPUParticles3D.new()
	p.amount = 160
	p.one_shot = true
	p.explosiveness = 0.9
	p.lifetime = 2.4
	p.direction = Vector3.UP
	p.spread = 60.0
	p.initial_velocity_min = 3.0
	p.initial_velocity_max = 6.5
	p.gravity = Vector3(0, -6.0, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var qm := BoxMesh.new()
	qm.size = Vector3(0.05, 0.05, 0.01)
	p.mesh = qm
	var cm := StandardMaterial3D.new()
	cm.vertex_color_use_as_albedo = true
	cm.emission_enabled = true
	cm.emission_energy_multiplier = 0.4
	qm.material = cm
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cols := PackedColorArray()
	var ncol := 0
	for c in colors:
		if c >= 0:
			offs.append(float(ncol) / 4.0)
			cols.append(Game.color(c))
			ncol += 1
	offs.append(1.0)
	cols.append(Color(1, 1, 1))
	g.offsets = offs
	g.colors = cols
	p.color_initial_ramp = g
	p.angular_velocity_min = -400
	p.angular_velocity_max = 400
	p.position = center + Vector3(0, 0.3, 0)
	add_child(p)
	p.emitting = true
	get_tree().create_timer(3.0).timeout.connect(p.queue_free)


func _on_state_changed(rid: int) -> void:
	if rid != id:
		return
	if Game.room_state(id) == 1:
		for i in wall_mats.size():
			_upload(i)
	_update_label()
	_update_light()


func bomb_fill() -> void:
	var tw := create_tween().set_parallel(true)
	for i in wall_mats.size():
		var m := wall_mats[i]
		m.set_shader_parameter("paint_color", wall_color(i))
		tw.tween_method(func(v: float) -> void: m.set_shader_parameter("full", v), 0.0, 1.0, 0.9).set_delay(i * 0.08)
	tw.chain().tween_callback(func() -> void: Game.force_complete_room(id, Game.current_color))


func _build_order() -> void:
	var o := Orders.get_order(id)
	if o.is_empty():
		return
	var ci := BuildingLayout.wall_index(id, "corridor")
	var wd: Dictionary = walls_def[ci]
	var hole: Rect2 = wd.hole
	var u: Vector3 = wd.u
	var n: Vector3 = wd.normal
	var uf: float = hole.end.x + 0.34 if hole.end.x + 0.6 < float(wd.w) else hole.position.x - 0.34
	var base: Vector3 = wd.origin + u * uf + Vector3.UP * 1.4
	var outside := Node3D.new()
	add_child(outside)
	outside.transform = Transform3D(Basis(-u, Vector3.UP, -n), base - n * (BuildingLayout.WALL_GAP + 0.006))
	_build_sheet(outside, o)
	var inside := Node3D.new()
	add_child(inside)
	inside.transform = Transform3D(Basis(u, Vector3.UP, n), base + n * 0.006)
	_build_sheet(inside, o)
	var aw := int(o.accent_wall)
	if aw >= 0:
		var awd: Dictionary = walls_def[aw]
		accent_sticker = Node3D.new()
		add_child(accent_sticker)
		accent_sticker.transform = Transform3D(wall_basis(aw), wall_point(aw, float(awd.w) * 0.5, 1.5, 0.006))
		var tape := Geo.std(Color(0.93, 0.86, 0.55), 0.9)
		Geo.box(accent_sticker, Vector3(0.22, 0.035, 0.002), Vector3.ZERO, tape, false, Vector3(0, 0, 0.7))
		Geo.box(accent_sticker, Vector3(0.22, 0.035, 0.002), Vector3.ZERO, tape, false, Vector3(0, 0, -0.7))
		_swatch(accent_sticker, int(o.accent), Vector3(0, 0, 0.004), 0.09)
		var lb := Geo.label(accent_sticker, "accent", Vector3(0, -0.11, 0.004), 22, Color(0.2, 0.17, 0.12), 0.0, 0)
		lb.pixel_size = 0.0016
	if int(o.main) == Balance.ANSELME:
		_build_blue_puddle()
	_update_sticker()


func _build_sheet(node: Node3D, o: Dictionary) -> void:
	var paper := Geo.std(Color(0.97, 0.96, 0.92), 0.95)
	Geo.box(node, Vector3(0.25, 0.33, 0.003), Vector3.ZERO, paper)
	Geo.box(node, Vector3(0.09, 0.03, 0.002), Vector3(0, 0.16, 0.003), Geo.std(Color(0.93, 0.86, 0.55), 0.9), false, Vector3(0, 0, 0.12))
	var ink := Color(0.16, 0.14, 0.12)
	var title := Geo.label(node, "VENDU", Vector3(0, 0.132, 0.004), 30, Color(0.7, 0.16, 0.12), 0.0, 0)
	title.pixel_size = 0.0014
	var who := Geo.label(node, String(o.buyer), Vector3(0, 0.092, 0.004), 22, ink, 0.0, 0)
	who.pixel_size = 0.0012
	var rows := [["Murs", int(o.main)]]
	if int(o.accent) >= 0:
		rows.append(["Pan d'accent", int(o.accent)])
	for k in rows.size():
		var y := 0.03 - k * 0.095
		var cidx: int = rows[k][1]
		var t := Geo.label(node, "%s\n%s" % [rows[k][0], Balance.palette_name(cidx)], Vector3(0.04, y, 0.004), 20, ink, 0.0, 0)
		t.pixel_size = 0.0012
		if cidx == Balance.ANSELME:
			var q := Geo.label(node, "?", Vector3(-0.07, y, 0.005), 60, Balance.OLD_PAINTER_BLUE, 0.0, 0)
			q.pixel_size = 0.0016
			var note := Geo.label(node, "« Le même bleu que\nles traces de pas. »", Vector3(0, -0.13, 0.004), 20, ink, 0.0, 0)
			note.pixel_size = 0.0012
		else:
			Geo.box(node, Vector3(0.066, 0.066, 0.003), Vector3(-0.07, y, 0.003), Geo.std(Color(0.25, 0.22, 0.2), 0.8))
			_swatch(node, cidx, Vector3(-0.07, y, 0.004), 0.058)
	var foot := Geo.label(node, "Une couche suffit. Merci !", Vector3(0, -0.15, 0.004), 18, Color(0.4, 0.37, 0.33), 0.0, 0)
	foot.pixel_size = 0.0011
	if int(o.main) == Balance.ANSELME:
		foot.visible = false


func _swatch(node: Node3D, cidx: int, pos: Vector3, size: float) -> void:
	var m := Geo.std(Game.color(cidx), 0.35)
	Geo.box(node, Vector3(size, size, 0.004), pos, m)
	var prompt := func() -> String:
		if Game.current_color == cidx:
			return "Ton pot est déjà en %s" % Balance.palette_name(cidx).to_lower()
		return "Tremper ton outil dans la pastille : %s" % Balance.palette_name(cidx)
	var use := func() -> void:
		Game.set_color(cidx)
	Interactable.make(node, Vector3(size + 0.04, size + 0.04, 0.08), pos, prompt, use)


func _build_blue_puddle() -> void:
	var sides := BuildingLayout.side_walls_by_length(id)
	var wi: int = sides[sides.size() - 1] if not sides.is_empty() else 0
	var wd: Dictionary = walls_def[wi]
	var spot := wall_point(wi, float(wd.w) * 0.5, 0.0, 0.45)
	var blue := Geo.std(Balance.OLD_PAINTER_BLUE, 0.15, 0.0, Balance.OLD_PAINTER_BLUE, 0.25)
	var puddle := Geo.cyl(self, 0.2, 0.006, spot + Vector3(0, 0.004, 0), blue)
	puddle.scale = Vector3(1.3, 1.0, 0.8)
	Geo.cyl(self, 0.06, 0.006, spot + wd.u * 0.28 + Vector3(0, 0.004, 0.05), blue)
	var door_wd: Dictionary = walls_def[BuildingLayout.wall_index(id, "corridor")]
	var door_pt: Vector3 = door_wd.origin + door_wd.u * (door_wd.hole.position.x + door_wd.hole.size.x * 0.5) + door_wd.normal * 0.5
	var steps := int(spot.distance_to(door_pt) / 0.42)
	var dir := (spot - door_pt).normalized()
	dir.y = 0.0
	for k in steps:
		var p := door_pt + dir * (k * 0.42) + Vector3(-dir.z, 0, dir.x) * (0.08 if k % 2 == 0 else -0.08)
		var fp := Geo.box(self, Vector3(0.09, 0.003, 0.24), Vector3(p.x, center.y + 0.004, p.z), blue)
		fp.rotation.y = atan2(dir.x, dir.z)
	var prompt := func() -> String:
		if Game.current_color == Balance.ANSELME:
			return ""
		return "Tremper ton outil dans le bleu"
	var use := func() -> void:
		Game.set_color(Balance.ANSELME)
		if not Game.events.get("anselme_blue", false):
			Game.events["anselme_blue"] = true
			Game.say.emit("Toi", "Ce bleu… c'est le même que les traces. Quelqu'un l'a renversé exprès.")
	Interactable.make(self, Vector3(0.6, 0.3, 0.6), spot + Vector3(0, 0.1, 0), prompt, use)


func _update_sticker() -> void:
	if accent_sticker == null:
		return
	var aw := int(Orders.get_order(id).accent_wall)
	accent_sticker.visible = not Game.wall_ok(id, aw)
