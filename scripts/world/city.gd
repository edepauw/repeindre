class_name City
extends Node3D

const TOWER_H := 101.0 * 4.0

var facade_mats: Array[ShaderMaterial] = []
var concierge: Node3D
var lobby_doors: Array[Node3D] = []
var price_board: Label3D
var beacon: OmniLight3D
var beacon_mesh: MeshInstance3D
var penthouse_light: OmniLight3D
var penthouse_mat: StandardMaterial3D
var _t := 0.0


func build(on_shop: Callable, on_concierge: Callable, on_elevator: Callable) -> void:
	_build_ground()
	_build_tower()
	_build_lobby(on_concierge, on_elevator)
	_build_shop(on_shop)
	_build_neighbors()
	_build_props()


func _facade_mat(width: float, use_progress: bool, stone: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = Geo.shader("res://shaders/facade.gdshader")
	m.set_shader_parameter("noise_tex", Geo.noise())
	m.set_shader_parameter("progress", Game.progress_texture)
	m.set_shader_parameter("face_width", width)
	m.set_shader_parameter("use_progress", use_progress)
	m.set_shader_parameter("stone", stone)
	m.set_shader_parameter("floors", 100.0)
	facade_mats.append(m)
	return m


func _build_ground() -> void:
	var ground := Geo.surface_mat(2, Color(0.2, 0.2, 0.22), Color(0.2, 0.2, 0.22), 1.0)
	Geo.hquad(self, -160.0, 160.0, -80.0, 120.0, 0.0, ground, true, true)
	var walk := Geo.surface_mat(1, Color(0.55, 0.53, 0.5), Color(0.5, 0.48, 0.46), 0.5)
	Geo.hquad(self, -160.0, 160.0, 0.2, 4.6, 0.012, walk)
	Geo.hquad(self, -160.0, 160.0, 11.4, 16.0, 0.012, walk)
	var curb := Geo.std(Color(0.6, 0.58, 0.55), 0.8)
	Geo.box(self, Vector3(320.0, 0.12, 0.2), Vector3(0, 0.06, 4.6), curb)
	Geo.box(self, Vector3(320.0, 0.12, 0.2), Vector3(0, 0.06, 11.4), curb)
	var line := Geo.std(Color(0.9, 0.88, 0.8), 0.7)
	for i in 40:
		Geo.box(self, Vector3(2.0, 0.01, 0.15), Vector3(-160.0 + i * 8.0, 0.006, 8.0), line)
	for k in 6:
		Geo.box(self, Vector3(0.5, 0.01, 3.0), Vector3(-1.6 + k * 0.7, 0.007, 8.0), line)


func _build_tower() -> void:
	var stone := Color(0.72, 0.65, 0.55)
	var front := _facade_mat(20.4, true, stone)
	var side := _facade_mat(12.4, true, stone.darkened(0.08))
	Geo.add_face(self, Vector3(-10.2, 4.0, 0.2), Vector3(1, 0, 0), Vector3(0, 0, 1), 20.4, TOWER_H - 4.0, [], front, false)
	Geo.add_face(self, Vector3(10.2, 0.0, -12.2), Vector3(-1, 0, 0), Vector3(0, 0, -1), 20.4, TOWER_H, [], front, false)
	Geo.add_face(self, Vector3(10.2, 0.0, 0.2), Vector3(0, 0, -1), Vector3(1, 0, 0), 12.4, TOWER_H, [], side, false)
	Geo.add_face(self, Vector3(-10.2, 0.0, -12.2), Vector3(0, 0, 1), Vector3(-1, 0, 0), 12.4, TOWER_H, [], side, false)
	var base_stone := Geo.surface_mat(2, Color(0.5, 0.45, 0.4), Color(0.5, 0.45, 0.4), 1.0)
	Geo.add_face(self, Vector3(-10.2, 0.0, 0.2), Vector3(1, 0, 0), Vector3(0, 0, 1), 20.4, 4.0, [Rect2(8.9, 0.0, 2.6, 3.0), Rect2(2.5, 1.0, 3.5, 2.2), Rect2(14.4, 1.0, 3.5, 2.2)], base_stone, true, 0.3)
	var glow := Geo.std(Color(0.55, 0.42, 0.3, 0.35), 0.1, 0.4, Color(1.0, 0.72, 0.42), 0.35)
	glow = glow.duplicate() as StandardMaterial3D
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	Geo.box(self, Vector3(3.5, 2.2, 0.03), Vector3(-5.95, 2.1, 0.1), glow)
	Geo.box(self, Vector3(3.5, 2.2, 0.03), Vector3(5.95, 2.1, 0.1), glow)
	var brass := Geo.std(Color(0.75, 0.6, 0.32), 0.35, 0.8)
	Geo.box(self, Vector3(0.15, 3.1, 0.5), Vector3(-1.35, 1.55, 0.05), brass)
	Geo.box(self, Vector3(0.15, 3.1, 0.5), Vector3(1.35, 1.55, 0.05), brass)
	Geo.box(self, Vector3(2.85, 0.15, 0.5), Vector3(0, 3.05, 0.05), brass)
	var canopy := Geo.std(Color(0.12, 0.22, 0.2), 0.6)
	Geo.box(self, Vector3(4.0, 0.12, 2.0), Vector3(0, 3.5, 1.1), canopy)
	var sign := Geo.label(self, "RÉSIDENCE DU BELVÉDÈRE", Vector3(0, 4.45, 0.25), 90, Color(0.95, 0.85, 0.55))
	sign.pixel_size = 0.004
	var roof := Geo.std(Color(0.35, 0.33, 0.32), 0.9)
	Geo.hquad(self, -10.2, 10.2, -12.2, 0.2, TOWER_H, roof, true)
	var parapet := Geo.std(Color(0.6, 0.55, 0.48), 0.85)
	Geo.box(self, Vector3(20.6, 1.0, 0.3), Vector3(0, TOWER_H + 0.5, 0.15), parapet)
	Geo.box(self, Vector3(20.6, 1.0, 0.3), Vector3(0, TOWER_H + 0.5, -12.15), parapet)
	Geo.box(self, Vector3(0.3, 1.0, 12.6), Vector3(-10.15, TOWER_H + 0.5, -6.0), parapet)
	Geo.box(self, Vector3(0.3, 1.0, 12.6), Vector3(10.15, TOWER_H + 0.5, -6.0), parapet)
	Geo.box(self, Vector3(8.85, 4.0, 7.0), Vector3(-5.43, TOWER_H + 2.0, -6.0), Geo.std(Color(0.55, 0.5, 0.45), 0.85))
	penthouse_mat = StandardMaterial3D.new()
	penthouse_mat.albedo_color = Color(0.1, 0.2, 0.4)
	penthouse_mat.emission_enabled = true
	penthouse_mat.emission = Balance.OLD_PAINTER_BLUE.lightened(0.3)
	penthouse_mat.emission_energy_multiplier = 1.5
	for xk in [-3.2, -5.9, -8.3]:
		Geo.box(self, Vector3(1.4, 1.8, 0.05), Vector3(xk, TOWER_H + 1.7, -2.47), penthouse_mat)
	penthouse_light = Geo.omni(self, Vector3(-5.4, TOWER_H + 2.0, -1.5), Balance.OLD_PAINTER_BLUE.lightened(0.4), 3.0, 12.0)
	Geo.cyl(self, 0.08, 14.0, Vector3(3.0, TOWER_H + 11.0, -8.0), Geo.std(Color(0.3, 0.3, 0.3), 0.5, 0.8), Vector3.ZERO, 0.03)
	var bm := StandardMaterial3D.new()
	bm.albedo_color = Color(1, 0.2, 0.15)
	bm.emission_enabled = true
	bm.emission = Color(1, 0.15, 0.1)
	bm.emission_energy_multiplier = 8.0
	beacon_mesh = Geo.sphere(self, 0.25, Vector3(3.0, TOWER_H + 18.2, -8.0), bm)
	beacon = Geo.omni(self, Vector3(3.0, TOWER_H + 18.2, -8.0), Color(1, 0.2, 0.15), 4.0, 25.0)
	var number := Geo.label(self, "101", Vector3(-5.4, TOWER_H + 3.4, -2.45), 160, Balance.OLD_PAINTER_BLUE.lightened(0.5))
	number.pixel_size = 0.006


func _build_lobby(on_concierge: Callable, on_elevator: Callable) -> void:
	var xm := BuildingLayout.X_MIN
	var xx := BuildingLayout.X_MAX
	var h := 3.6
	Geo.hquad(self, xm, xx, -11.85, -0.15, 0.015, Geo.surface_mat(1, Color(0.82, 0.78, 0.68), Color(0.2, 0.3, 0.26), 1.0))
	Geo.hquad(self, xm, xx, -11.85, -0.15, h, Geo.surface_mat(2, Color(0.85, 0.82, 0.75), Color(0.85, 0.82, 0.75)), false)
	var paper := Geo.surface_mat(4, Color(0.55, 0.15, 0.18), Color(0.48, 0.12, 0.15), 1.0)
	var zc := BuildingLayout.ELEVATOR_Z
	Geo.add_face(self, Vector3(xx, 0.0, -0.15), Vector3(-1, 0, 0), Vector3(0, 0, -1), xx - xm, h, [Rect2(xx - 1.3, 0.0, 2.6, 3.0), Rect2(xx - 7.7, 1.0, 3.5, 2.2), Rect2(xx + 4.2, 1.0, 3.5, 2.2)], paper)
	Geo.add_face(self, Vector3(xm, 0.0, -11.85), Vector3(1, 0, 0), Vector3(0, 0, 1), xx - xm, h, [], paper)
	Geo.add_face(self, Vector3(xx, 0.0, -11.85), Vector3(0, 0, 1), Vector3(-1, 0, 0), 11.7, h, [], paper)
	Geo.add_face(self, Vector3(xm, 0.0, -0.15), Vector3(0, 0, -1), Vector3(1, 0, 0), 11.7, h, [Rect2(-0.15 - zc - FloorLevel.ELEV_W * 0.5, 0.0, FloorLevel.ELEV_W, FloorLevel.ELEV_H)], paper)
	var dado := Geo.std(Color(0.3, 0.2, 0.13), 0.55)
	Geo.box(self, Vector3(xx - xm, 1.1, 0.03), Vector3(0, 0.55, -11.83), dado)
	Geo.box(self, Vector3(0.03, 1.1, 11.7), Vector3(xx - 0.02, 0.55, -6.0), dado)
	lobby_doors = FloorLevel.build_elevator(self, 0.0, on_elevator)
	var lamp_mat := Geo.std(Color(1, 0.9, 0.7), 0.3, 0.0, Color(1, 0.85, 0.6), 4.0)
	for p in [Vector3(-4.5, h - 0.6, -6.0), Vector3(3.0, h - 0.6, -6.0), Vector3(0.0, h - 0.6, -2.5)]:
		Geo.omni(self, p, Color(1.0, 0.8, 0.55), 1.6, 9.0, p.x == 0.0)
		Geo.sphere(self, 0.22, p, lamp_mat, Vector3(1.0, 0.6, 1.0))
		Geo.cyl(self, 0.01, 0.6, p + Vector3(0, 0.3, 0), Geo.std(Color(0.1, 0.1, 0.1)))
	var wood := Geo.std(Color(0.4, 0.27, 0.17), 0.45)
	Geo.box(self, Vector3(0.6, 1.1, 3.6), Vector3(6.2, 0.55, -3.6), wood, true)
	Geo.box(self, Vector3(0.8, 0.06, 3.8), Vector3(6.2, 1.13, -3.6), Geo.std(Color(0.25, 0.17, 0.11), 0.3))
	Geo.box(self, Vector3(3.6, 1.1, 0.6), Vector3(8.0, 0.55, -1.5), wood, true)
	Geo.box(self, Vector3(3.6, 1.1, 0.6), Vector3(8.0, 0.55, -5.7), wood, true)
	var glass_mat := StandardMaterial3D.new()
	glass_mat.albedo_color = Color(0.7, 0.85, 0.9, 0.12)
	glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_mat.roughness = 0.05
	glass_mat.metallic = 0.3
	Geo.box(self, Vector3(0.03, 1.0, 3.6), Vector3(6.2, 1.66, -3.6), glass_mat)
	var cl := Geo.label(self, "CONCIERGE", Vector3(6.15, 2.5, -3.6), 90, Color(0.95, 0.82, 0.5), -PI * 0.5)
	cl.pixel_size = 0.004
	var board := Geo.box(self, Vector3(0.04, 0.9, 1.6), Vector3(xx - 0.03, 1.8, -3.6), wood)
	for i in 4:
		for j in 6:
			Geo.box(board, Vector3(0.03, 0.05, 0.03), Vector3(-0.03, 0.3 - i * 0.2, -0.65 + j * 0.26), Geo.std(Color(0.85, 0.7, 0.3), 0.3, 0.9))
	var npc := Node3D.new()
	npc.set_script(preload("res://scripts/world/npc.gd"))
	add_child(npc)
	npc.position = Vector3(7.6, 0.0, -3.6)
	npc.rotation.y = PI * 0.5
	var fig := Geo.figure(npc, Color(0.16, 0.2, 0.36), Color(0.9, 0.72, 0.6), Color(0.12, 0.15, 0.28))
	npc.call("attach", fig)
	concierge = npc
	var prompt := func() -> String:
		return "Parler au concierge"
	Interactable.make(self, Vector3(1.4, 2.0, 3.8), Vector3(5.9, 1.0, -3.6), prompt, on_concierge)
	var mail := Geo.std(Color(0.62, 0.5, 0.28), 0.35, 0.8)
	for i in 5:
		for j in 10:
			Geo.box(self, Vector3(0.36, 0.26, 0.05), Vector3(-4.5 + j * 0.4, 1.0 + i * 0.3, -11.8), mail)
	var notice := Geo.box(self, Vector3(1.4, 1.0, 0.04), Vector3(-7.4, 1.6, -11.82), Geo.std(Color(0.55, 0.42, 0.28), 0.8))
	var nl := Geo.label(notice, "AVIS AUX RÉSIDENTS\n\nL'escalier est condamné.\nMerci d'utiliser l'ascenseur.\n\nLe 101e étage n'existe pas.\n— La direction", Vector3(0, 0, 0.03), 26, Color(0.15, 0.12, 0.1), 0.0, 0)
	nl.pixel_size = 0.0028
	var paper_mat := Geo.std(Color(0.93, 0.9, 0.8), 0.9)
	Geo.box(notice, Vector3(1.2, 0.85, 0.01), Vector3(0, 0, 0.022), paper_mat)
	var stairs := Geo.box(self, Vector3(2.0, 2.4, 0.05), Vector3(7.0, 1.2, -11.8), Geo.std(Color(0.25, 0.22, 0.2), 0.8))
	Geo.label(stairs, "ESCALIER\nCONDAMNÉ", Vector3(0, 0.2, 0.04), 60, Color(0.9, 0.3, 0.25), 0.0, 6)
	Geo.box(stairs, Vector3(2.4, 0.12, 0.08), Vector3(0, 0.3, 0.06), Geo.std(Color(0.9, 0.75, 0.2), 0.6), false, Vector3(0, 0, 0.5))
	Geo.box(stairs, Vector3(2.4, 0.12, 0.08), Vector3(0, -0.3, 0.06), Geo.std(Color(0.9, 0.75, 0.2), 0.6), false, Vector3(0, 0, -0.5))
	var pot := Geo.cyl(self, 0.3, 0.6, Vector3(-1.9, 0.3, -1.0), Geo.std(Color(0.55, 0.3, 0.2), 0.7), Vector3.ZERO, 0.36)
	Geo.sphere(pot, 0.5, Vector3(0, 0.75, 0), Geo.std(Color(0.2, 0.42, 0.2), 0.9), Vector3(1.0, 1.3, 1.0))
	Geo.box(self, Vector3(0.12, 0.5, 2.6), Vector3(xm + 0.2, 0.25, -9.5), wood, true)
	Geo.box(self, Vector3(0.6, 0.08, 2.6), Vector3(xm + 0.45, 0.48, -9.5), wood)


func _build_shop(on_shop: Callable) -> void:
	var z := 16.0
	var w := 14.0
	var stone := Color(0.62, 0.52, 0.48)
	var m := _facade_mat(w, false, stone)
	Geo.add_face(self, Vector3(-w * 0.5, 4.0, z), Vector3(1, 0, 0), Vector3(0, 0, -1), w, 14.0, [], m, false)
	var base := Geo.std(Color(0.16, 0.3, 0.26), 0.5)
	Geo.add_face(self, Vector3(w * 0.5, 0.0, z), Vector3(-1, 0, 0), Vector3(0, 0, -1), w, 4.0, [Rect2(1.5, 0.6, 5.0, 2.6), Rect2(7.6, 0.0, 1.6, 3.0), Rect2(10.0, 0.6, 2.6, 2.6)], base, true, 0.3)
	var inside := Geo.std(Color(0.95, 0.8, 0.55), 0.6, 0.0, Color(1.0, 0.78, 0.5), 1.2)
	Geo.box(self, Vector3(w - 0.4, 4.0, 0.1), Vector3(0, 2.0, z + 2.5), inside)
	var shelf := Geo.std(Color(0.4, 0.3, 0.2), 0.6)
	for row in 3:
		Geo.box(self, Vector3(w - 1.0, 0.06, 0.5), Vector3(0, 0.9 + row * 0.7, z + 2.2), shelf)
		for k in 14:
			var c: Color = Balance.COLORS[(k + row * 3) % Balance.COLORS.size()].color
			Geo.cyl(self, 0.16, 0.3, Vector3(-6.0 + k * 0.9, 1.08 + row * 0.7, z + 2.2), Geo.std(c, 0.5))
	Geo.omni(self, Vector3(0, 3.0, z + 1.2), Color(1.0, 0.8, 0.55), 2.5, 9.0)
	Geo.hquad(self, -w * 0.5, w * 0.5, z, z + 2.6, 0.015, Geo.surface_mat(0, Color(0.5, 0.35, 0.22), Color(0.4, 0.27, 0.16), 1.0))
	Geo.hquad(self, -w * 0.5, w * 0.5, z, z + 2.6, 4.0, Geo.std(Color(0.8, 0.75, 0.65), 0.9), false)
	var awning := Geo.surface_mat(4, Color(0.85, 0.22, 0.2), Color(0.96, 0.94, 0.88), 1.6)
	var aw := MeshInstance3D.new()
	aw.mesh = Geo.face_mesh(Vector3(-w * 0.5, 3.4, z - 1.6), Vector3(1, 0, 0), Vector3(0, 0.8, -0.6).normalized(), w, 1.0, [Rect2(0, 0, w, 1.0)])
	aw.material_override = awning
	add_child(aw)
	var awm := aw.mesh as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var p := [Vector3(-w * 0.5, 3.3, z - 1.6), Vector3(-w * 0.5, 4.3, z), Vector3(w * 0.5, 4.3, z), Vector3(w * 0.5, 3.3, z - 1.6)]
	var t := [Vector2(0, 0), Vector2(0, 1), Vector2(1, 1), Vector2(1, 0)]
	for k in [0, 1, 2, 0, 2, 3]:
		st.set_normal(Vector3(0, 0.85, -0.53))
		st.set_uv(t[k])
		st.add_vertex(p[k])
	aw.mesh = st.commit()
	awm = null
	var sign := Geo.label(self, "DROGUERIE · PEINTURES", Vector3(0, 4.9, z - 0.05), 110, Color(1.0, 0.92, 0.7), PI, 10)
	sign.pixel_size = 0.004
	var board := Geo.box(self, Vector3(0.7, 1.0, 0.06), Vector3(4.2, 0.6, z - 2.2), Geo.std(Color(0.12, 0.14, 0.13), 0.9), false, Vector3(0.2, PI, 0))
	price_board = Geo.label(board, "", Vector3(0, 0.05, 0.04), 30, Color(0.95, 0.95, 0.9), 0.0, 0)
	price_board.pixel_size = 0.0035
	for k in 6:
		var c: Color = Balance.COLORS[k % Balance.COLORS.size()].color
		Geo.cyl(self, 0.17, 0.34, Vector3(-5.0 + (k % 3) * 0.38, 0.17 + (k / 3) * 0.34, z - 0.6), Geo.std(c, 0.45))
	var prompt := func() -> String:
		return "Entrer à la droguerie"
	Interactable.make(self, Vector3(3.0, 3.0, 2.0), Vector3(-1.4, 1.5, z - 0.6), prompt, on_shop)
	var shop_side := _facade_mat(10.0, false, stone)
	Geo.add_face(self, Vector3(-w * 0.5, 0.0, z + 10.0), Vector3(0, 0, -1), Vector3(-1, 0, 0), 10.0, 18.0, [], shop_side, false)
	Geo.add_face(self, Vector3(w * 0.5, 0.0, z), Vector3(0, 0, 1), Vector3(1, 0, 0), 10.0, 18.0, [], shop_side, false)
	Geo.hquad(self, -w * 0.5, w * 0.5, z, z + 10.0, 18.0, Geo.std(Color(0.3, 0.28, 0.27)), true)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, 18.0, 7.0)
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3(0, 9.0, z + 6.6)
	add_child(body)


func _neighbor(x0: float, x1: float, z_front: float, depth: float, h: float, facing: int, stone: Color) -> void:
	var w := x1 - x0
	var m := _facade_mat(w, false, stone)
	var ms := _facade_mat(depth, false, stone.darkened(0.1))
	if facing > 0:
		Geo.add_face(self, Vector3(x0, 0.0, z_front), Vector3(1, 0, 0), Vector3(0, 0, 1), w, h, [], m, false)
		Geo.add_face(self, Vector3(x1, 0.0, z_front), Vector3(0, 0, -1), Vector3(1, 0, 0), depth, h, [], ms, false)
		Geo.add_face(self, Vector3(x0, 0.0, z_front - depth), Vector3(0, 0, 1), Vector3(-1, 0, 0), depth, h, [], ms, false)
		Geo.hquad(self, x0, x1, z_front - depth, z_front, h, Geo.std(Color(0.3, 0.28, 0.27)), true)
	else:
		Geo.add_face(self, Vector3(x1, 0.0, z_front), Vector3(-1, 0, 0), Vector3(0, 0, -1), w, h, [], m, false)
		Geo.add_face(self, Vector3(x0, 0.0, z_front), Vector3(0, 0, 1), Vector3(-1, 0, 0), depth, h, [], ms, false)
		Geo.add_face(self, Vector3(x1, 0.0, z_front + depth), Vector3(0, 0, -1), Vector3(1, 0, 0), depth, h, [], ms, false)
		Geo.hquad(self, x0, x1, z_front, z_front + depth, h, Geo.std(Color(0.3, 0.28, 0.27)), true)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(w, h, depth)
	cs.shape = shape
	body.add_child(cs)
	body.position = Vector3((x0 + x1) * 0.5, h * 0.5, z_front - depth * 0.5 * facing)
	add_child(body)


func _build_neighbors() -> void:
	var stones := [Color(0.7, 0.6, 0.52), Color(0.62, 0.6, 0.56), Color(0.75, 0.66, 0.5), Color(0.55, 0.5, 0.5), Color(0.68, 0.55, 0.48)]
	var x := -10.6
	var i := 0
	while x > -120.0:
		var w := 9.0 + BuildingLayout.hash01(i, 1) * 9.0
		_neighbor(x - w, x - 0.3, 0.2, 14.0, 16.0 + BuildingLayout.hash01(i, 2) * 24.0, 1, stones[i % stones.size()])
		x -= w
		i += 1
	x = 10.6
	while x < 120.0:
		var w := 9.0 + BuildingLayout.hash01(i, 1) * 9.0
		_neighbor(x + 0.3, x + w, 0.2, 14.0, 16.0 + BuildingLayout.hash01(i, 2) * 24.0, 1, stones[i % stones.size()])
		x += w
		i += 1
	x = -7.4
	while x > -120.0:
		var w := 9.0 + BuildingLayout.hash01(i, 1) * 9.0
		_neighbor(x - w, x - 0.3, 16.0, 14.0, 14.0 + BuildingLayout.hash01(i, 2) * 26.0, -1, stones[i % stones.size()])
		x -= w
		i += 1
	x = 7.4
	while x < 120.0:
		var w := 9.0 + BuildingLayout.hash01(i, 1) * 9.0
		_neighbor(x + 0.3, x + w, 16.0, 14.0, 14.0 + BuildingLayout.hash01(i, 2) * 26.0, -1, stones[i % stones.size()])
		x += w
		i += 1
	for k in 40:
		var a := float(k) / 40.0 * TAU
		var r := 260.0 + BuildingLayout.hash01(k, 9) * 80.0
		var h := 30.0 + BuildingLayout.hash01(k, 10) * 120.0
		var c := Vector3(cos(a) * r, h * 0.5, sin(a) * r)
		var b := Geo.box(self, Vector3(30.0, h, 30.0), c, Geo.std(Color(0.22, 0.2, 0.26), 0.9))
		b.rotation.y = -a


func _build_props() -> void:
	var pole := Geo.std(Color(0.15, 0.17, 0.16), 0.5, 0.6)
	var lamp := Geo.std(Color(1, 0.9, 0.7), 0.3, 0.0, Color(1.0, 0.8, 0.5), 5.0)
	for k in 12:
		var x := -66.0 + k * 12.0
		for z in [4.2, 11.8]:
			Geo.cyl(self, 0.07, 4.5, Vector3(x, 2.25, z), pole)
			Geo.sphere(self, 0.22, Vector3(x, 4.6, z), lamp)
			if absf(x) < 40.0:
				Geo.omni(self, Vector3(x, 4.4, z), Color(1.0, 0.75, 0.45), 1.6, 11.0)
	var cars := [[-14.0, 6.0, Color(0.75, 0.2, 0.18)], [9.0, 6.0, Color(0.2, 0.35, 0.6)], [24.0, 10.0, Color(0.92, 0.85, 0.6)], [-28.0, 10.0, Color(0.25, 0.45, 0.32)]]
	for c in cars:
		var car := Node3D.new()
		car.position = Vector3(c[0], 0.0, c[1])
		add_child(car)
		var paint := Geo.std(c[2], 0.3, 0.4)
		Geo.box(car, Vector3(3.8, 0.7, 1.7), Vector3(0, 0.6, 0), paint, true)
		Geo.box(car, Vector3(2.0, 0.6, 1.5), Vector3(-0.2, 1.2, 0), Geo.std(Color(0.15, 0.18, 0.22), 0.1, 0.5))
		for wx in [-1.2, 1.2]:
			for wz in [-0.85, 0.85]:
				Geo.cyl(car, 0.33, 0.25, Vector3(wx, 0.33, wz), Geo.std(Color(0.08, 0.08, 0.08), 0.8), Vector3(PI * 0.5, 0, 0))
	var trunk := Geo.std(Color(0.3, 0.22, 0.15), 0.9)
	var leaf := Geo.std(Color(0.28, 0.45, 0.22), 0.9)
	for k in 8:
		var x := -40.0 + k * 11.0 + 5.5
		if absf(x) < 12.0:
			continue
		Geo.cyl(self, 0.15, 3.0, Vector3(x, 1.5, 3.2), trunk)
		Geo.sphere(self, 1.4, Vector3(x, 3.8, 3.2), leaf, Vector3(1.0, 1.2, 1.0))


func update_price_board() -> void:
	if price_board:
		price_board.text = "PEINTURE\n%s le litre\n\nOUTILS\nCOULEURS\nCHARIOTS" % Game.fmt_money(Game.paint_price())


func _process(delta: float) -> void:
	_t += delta
	for m in facade_mats:
		m.set_shader_parameter("time_glow", _t)
	var blink := fmod(_t, 1.6) < 0.25
	beacon.light_energy = 4.0 if blink else 0.0
	(beacon_mesh.material_override as StandardMaterial3D).emission_energy_multiplier = 8.0 if blink else 0.3
	var glow := clampf(float(Game.floors_done) / 100.0, 0.0, 1.0)
	penthouse_light.light_energy = 0.6 + 2.5 * glow + 0.4 * sin(_t * 2.3) * glow
	penthouse_mat.emission_energy_multiplier = 0.4 + 2.5 * glow
