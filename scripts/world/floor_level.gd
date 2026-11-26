class_name FloorLevel
extends Node3D

const ELEV_W := 1.2
const ELEV_H := 2.2

var f := 1
var rooms_nodes := {}
var elevator_doors: Array[Node3D] = []
var flicker: OmniLight3D
var _t := 0.0


func build(floor_index: int, on_elevator: Callable, on_order: Callable) -> void:
	f = floor_index
	name = "Floor%d" % f
	var y := BuildingLayout.floor_y(f)
	var h := BuildingLayout.ceiling_height(f)
	var z0 := BuildingLayout.CORRIDOR_Z0
	var z1 := BuildingLayout.CORRIDOR_Z1
	var xm := BuildingLayout.X_MIN
	var xx := BuildingLayout.X_MAX
	Geo.hquad(self, -10.2, 10.2, -12.2, 0.2, y, Geo.surface_mat(0, Color(0.42, 0.3, 0.2), Geo_dark(), 1.0), true, true)
	Geo.hquad(self, xm, xx, -6.65, -5.35, y + 0.006, Geo.surface_mat(5, Color(0.48, 0.12, 0.12), Color(0.75, 0.6, 0.3), 1.0))
	Geo.hquad(self, xm, xx, z0, z1, y + h, Geo.surface_mat(2, Color(0.82, 0.8, 0.74), Color(0.8, 0.78, 0.7)), false)
	var paper := Geo.surface_mat(4, Color(0.62, 0.66, 0.52), Color(0.7, 0.71, 0.58), 1.0)
	var front_holes := []
	var back_holes := []
	for r in BuildingLayout.rooms(f):
		if r.front:
			front_holes.append(Rect2(xx - r.door_x - BuildingLayout.DOOR_W * 0.5, 0.0, BuildingLayout.DOOR_W, BuildingLayout.DOOR_H))
		else:
			back_holes.append(Rect2(r.door_x - xm - BuildingLayout.DOOR_W * 0.5, 0.0, BuildingLayout.DOOR_W, BuildingLayout.DOOR_H))
	Geo.add_face(self, Vector3(xx, y, z1), Vector3(-1, 0, 0), Vector3(0, 0, -1), xx - xm, h, front_holes, paper)
	Geo.add_face(self, Vector3(xm, y, z0), Vector3(1, 0, 0), Vector3(0, 0, 1), xx - xm, h, back_holes, paper)
	Geo.add_face(self, Vector3(xx, y, z0), Vector3(0, 0, 1), Vector3(-1, 0, 0), z1 - z0, h, [], paper)
	var elev_hole := Rect2((z1 - z0) * 0.5 - ELEV_W * 0.5, 0.0, ELEV_W, ELEV_H)
	Geo.add_face(self, Vector3(xm, y, z1), Vector3(0, 0, -1), Vector3(1, 0, 0), z1 - z0, h, [elev_hole], paper)
	var dado := Geo.std(Color(0.34, 0.24, 0.16), 0.6)
	Geo.box(self, Vector3(xx - xm, 0.9, 0.02), Vector3(0, y + 0.45, z1 - 0.01), dado)
	Geo.box(self, Vector3(xx - xm, 0.9, 0.02), Vector3(0, y + 0.45, z0 + 0.01), dado)
	for r in BuildingLayout.rooms(f):
		var pr := PaintRoom.new()
		add_child(pr)
		pr.setup(r.id)
		rooms_nodes[r.id] = pr
	for k in 3:
		var lx := lerpf(xm + 3.0, xx - 3.0, k / 2.0)
		var lamp := Geo.omni(self, Vector3(lx, y + h - 0.3, -6.0), Color(1.0, 0.78, 0.5), 1.0, 6.5)
		Geo.cyl(self, 0.18, 0.08, Vector3(lx, y + h - 0.05, -6.0), Geo.std(Color(0.9, 0.85, 0.7), 0.4, 0.0, Color(1, 0.85, 0.6), 2.5), Vector3.ZERO, 0.12)
		if k == 1 and BuildingLayout.hash01(f, 5) < 0.5:
			flicker = lamp
	elevator_doors = build_elevator(self, y, on_elevator)
	var floor_sign := Geo.label(self, "ÉTAGE %d" % f, Vector3(xm + 0.03, y + ELEV_H + 0.3, -6.0), 64, Color(0.95, 0.88, 0.7), PI * 0.5, 0)
	floor_sign.pixel_size = 0.004
	if Game.level("monte_charge") > 0:
		_build_order_terminal(y, on_order)


static func Geo_dark() -> Color:
	return Color(0.3, 0.2, 0.13)


static func build_elevator(parent: Node3D, y: float, on_use: Callable) -> Array[Node3D]:
	var xm := BuildingLayout.X_MIN
	var zc := BuildingLayout.ELEVATOR_Z
	var brass := Geo.std(Color(0.78, 0.62, 0.32), 0.35, 0.85)
	var dark := Geo.std(Color(0.22, 0.18, 0.15), 0.7)
	var cabin := Geo.surface_mat(6, Color(0.42, 0.28, 0.18), Color(0.36, 0.23, 0.15), 6.0)
	var cx0 := xm - 1.3
	Geo.add_face(parent, Vector3(cx0, y, zc + 0.65), Vector3(0, 0, -1), Vector3(1, 0, 0), 1.3, 2.5, [], cabin, true)
	Geo.add_face(parent, Vector3(xm, y, zc + 0.65), Vector3(-1, 0, 0), Vector3(0, 0, -1), 1.3, 2.5, [], cabin, true)
	Geo.add_face(parent, Vector3(cx0, y, zc - 0.65), Vector3(1, 0, 0), Vector3(0, 0, 1), 1.3, 2.5, [], cabin, true)
	Geo.hquad(parent, cx0, xm, zc - 0.65, zc + 0.65, y + 0.003, Geo.std(Color(0.25, 0.2, 0.16), 0.5), true)
	Geo.hquad(parent, cx0, xm, zc - 0.65, zc + 0.65, y + 2.5, Geo.std(Color(0.95, 0.9, 0.75), 0.4, 0.0, Color(1, 0.9, 0.7), 1.2), false)
	Geo.omni(parent, Vector3(xm - 0.65, y + 2.3, zc), Color(1, 0.9, 0.7), 0.8, 3.0)
	var frame := [
		[Vector3(0.12, ELEV_H + 0.12, 0.08), Vector3(xm + 0.04, y + (ELEV_H + 0.12) * 0.5, zc + ELEV_W * 0.5 + 0.06)],
		[Vector3(0.12, ELEV_H + 0.12, 0.08), Vector3(xm + 0.04, y + (ELEV_H + 0.12) * 0.5, zc - ELEV_W * 0.5 - 0.06)],
		[Vector3(0.12, 0.12, ELEV_W + 0.24), Vector3(xm + 0.04, y + ELEV_H + 0.06, zc)],
	]
	for fr in frame:
		Geo.box(parent, fr[0], fr[1], brass)
	var doors: Array[Node3D] = []
	for side in [-1, 1]:
		var d := Node3D.new()
		parent.add_child(d)
		d.position = Vector3(xm - 0.04, y + ELEV_H * 0.5, zc + side * ELEV_W * 0.25)
		d.set_meta("closed_z", d.position.z)
		d.set_meta("open_z", zc + side * (ELEV_W * 0.75 + 0.02))
		Geo.box(d, Vector3(0.04, ELEV_H, ELEV_W * 0.5), Vector3.ZERO, brass)
		for k in 3:
			Geo.box(d, Vector3(0.05, 0.02, ELEV_W * 0.45), Vector3(0, -0.6 + k * 0.6, 0), dark)
		d.position.z = d.get_meta("open_z")
		doors.append(d)
	var panel := Geo.box(parent, Vector3(0.04, 0.32, 0.16), Vector3(xm + 0.03, y + 1.25, zc + ELEV_W * 0.5 + 0.35), brass)
	Geo.sphere(panel, 0.03, Vector3(0.02, 0.06, 0), Geo.std(Color(1, 0.6, 0.3), 0.3, 0.0, Color(1, 0.5, 0.2), 3.0))
	Geo.sphere(panel, 0.03, Vector3(0.02, -0.06, 0), Geo.std(Color(1, 0.6, 0.3), 0.3, 0.0, Color(1, 0.5, 0.2), 3.0))
	var prompt := func() -> String:
		return "Prendre l'ascenseur"
	Interactable.make(parent, Vector3(0.6, 2.2, 1.8), Vector3(xm + 0.2, y + 1.1, zc + 0.2), prompt, on_use)
	return doors


func _build_order_terminal(y: float, on_order: Callable) -> void:
	var xm := BuildingLayout.X_MIN
	var pos := Vector3(xm + 0.35, y, BuildingLayout.CORRIDOR_Z0 + 0.35)
	var mat := Geo.std(Color(0.3, 0.36, 0.42), 0.5, 0.6)
	Geo.box(self, Vector3(0.6, 1.0, 0.5), pos + Vector3(0, 0.5, 0), mat, true)
	Geo.box(self, Vector3(0.5, 0.06, 0.4), pos + Vector3(0, 1.03, 0), Geo.std(Color(0.2, 0.2, 0.22), 0.6))
	Geo.label(self, "MONTE-CHARGE", pos + Vector3(0, 1.35, 0.0), 30, Color(1, 0.85, 0.5), 0.0, 6).billboard = BaseMaterial3D.BILLBOARD_ENABLED
	var prompt := func() -> String:
		if Game.order_timer > 0.0:
			return "Livraison en cours… %d s" % int(Game.order_timer)
		var liters := Game.capacity() - Game.paint
		return "Commander %s L de peinture (%s)" % [Game.fmt_num(liters, 1), Game.fmt_money(liters * Game.paint_price() * (1.0 + Balance.ORDER_FEE))]
	Interactable.make(self, Vector3(0.8, 1.4, 0.8), pos + Vector3(0, 0.7, 0), prompt, on_order)


func set_elevator_doors(open: bool, duration := 0.6) -> void:
	for d in elevator_doors:
		var tw := create_tween()
		tw.tween_property(d, "position:z", d.get_meta("open_z") if open else d.get_meta("closed_z"), duration).set_trans(Tween.TRANS_SINE)


func _process(delta: float) -> void:
	_t += delta
	if flicker:
		var on := fmod(_t, 7.0) > 0.35 or sin(_t * 60.0) > 0.0
		flicker.light_energy = 1.0 if on else 0.15
