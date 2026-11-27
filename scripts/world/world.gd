class_name World
extends Node3D

const CONCIERGE_GREETINGS := [
	"Encore vous ? Les clés, c'est ici.",
	"Vous avez de la peinture sur le nez. Non, l'autre côté.",
	"L'ascenseur grince ? Ça se graisse. Moyennant finance.",
	"Un immeuble vide, c'est reposant. Enfin, c'était.",
	"Vous peignez vite. Pour un débutant.",
	"Ne touchez pas à ma loge. Elle est très bien en marron.",
]
const NOTES := [
	"Pas mal, le petit. Mais tu oublies les plinthes. — A.",
	"Le bleu, c'est mieux. Tu verras. — A.",
	"Continue. Monte. — A.",
	"Je t'observe depuis là-haut. — A.",
	"Ton rouleau bave. Essore-le. — A.",
	"Le 101 existe. Le concierge le sait. — A.",
]
const FOOT_LINES := [
	"Encore ces traces. Elles vont vers l'ascenseur.",
	"Quelqu'un est passé ici cette nuit.",
	"Ces pas sont trop grands pour être les miens.",
]

var hud: Hud
var shop_ui: ShopUi
var elev_ui: ElevatorUi
var menus: Menus
var env: Environment
var sun: DirectionalLight3D
var city: City
var player: Player
var level: Node3D
var menu_cam: Camera3D
var traveling := false
var _menu_t := 0.0
var _shake := 0.0
var _splat: ColorRect


func _ready() -> void:
	_setup_env()
	city = City.new()
	add_child(city)
	city.build(open_paint_shop, open_concierge, open_elevator)
	player = Player.new()
	player.world = self
	add_child(player)
	player.teleport(Vector3(0, 0.05, 7.0), 0.0, 30.0)
	menu_cam = Camera3D.new()
	menu_cam.fov = 60.0
	menu_cam.far = 2000.0
	add_child(menu_cam)
	Game.room_completed.connect(_on_room_completed)
	Game.floor_completed.connect(_on_floor_completed)
	Game.money_changed.connect(city.update_price_board)
	Game.stats_changed.connect(city.update_price_board)
	Game.game_reset.connect(_on_game_reset)
	city.update_price_board()


func attach_ui(h: Hud, s: ShopUi, e: ElevatorUi, m: Menus) -> void:
	hud = h
	shop_ui = s
	elev_ui = e
	menus = m
	hud.player = player
	hud.world = self
	player.paint_hint.connect(hud.show_hint)
	elev_ui.chosen.connect(travel_to)
	_splat = ColorRect.new()
	_splat.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_splat.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_splat.color = Color(1, 1, 1, 0)
	hud.add_child(_splat)


func _setup_env() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color(0.16, 0.22, 0.45)
	psm.sky_horizon_color = Color(0.98, 0.62, 0.42)
	psm.sky_curve = 0.14
	psm.ground_horizon_color = Color(0.55, 0.38, 0.32)
	psm.ground_bottom_color = Color(0.1, 0.08, 0.1)
	psm.sun_angle_max = 25.0
	psm.sun_curve = 0.08
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.7
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.0
	env.tonemap_white = 6.0
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.glow_strength = 1.0
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.1
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.ssao_enabled = true
	env.ssao_radius = 1.1
	env.ssao_intensity = 1.6
	env.fog_enabled = true
	env.fog_light_color = Color(0.78, 0.58, 0.5)
	env.fog_density = 0.0012
	env.fog_sun_scatter = 0.25
	env.fog_aerial_perspective = 0.4
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.06
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-16.0, 32.0, 0.0)
	sun.light_color = Color(1.0, 0.72, 0.5)
	sun.light_energy = 1.5
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 140.0
	sun.shadow_blur = 1.5
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-40.0, -150.0, 0.0)
	fill.light_color = Color(0.45, 0.55, 0.9)
	fill.light_energy = 0.25
	add_child(fill)


func _process(delta: float) -> void:
	var p := player.global_position
	var inside := absf(p.x) < 10.2 and p.z < 0.2 and p.z > -12.2
	var target_amb := 0.22 if inside else 0.7
	env.ambient_light_energy = lerpf(env.ambient_light_energy, target_amb, clampf(delta * 3.0, 0.0, 1.0))
	env.fog_density = lerpf(env.fog_density, 0.0003 if inside else 0.0012, clampf(delta * 3.0, 0.0, 1.0))
	if menu_cam.current:
		_menu_t += delta
		var a := sin(_menu_t * 0.05)
		menu_cam.global_position = Vector3(-34.0 + a * 4.0, 1.7, 9.6)
		menu_cam.look_at(Vector3(6.0 + a * 2.0, 30.0 + sin(_menu_t * 0.06) * 5.0, -6.0))
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 1.5)
		player.cam.h_offset = randf_range(-1, 1) * _shake * 0.08
		player.cam.v_offset = randf_range(-1, 1) * _shake * 0.08
	elif player.cam.h_offset != 0.0:
		player.cam.h_offset = 0.0
		player.cam.v_offset = 0.0


func use_menu_camera(on: bool) -> void:
	menu_cam.current = on
	player.cam.current = not on


func get_room(id: int) -> PaintRoom:
	if level and level is FloorLevel:
		return (level as FloorLevel).rooms_nodes.get(id)
	return null


func jump_to(f: int) -> void:
	_unload_level()
	if f > 0 and f <= Balance.FLOORS:
		var fl := FloorLevel.new()
		add_child(fl)
		fl.build(f, open_elevator, order_paint)
		level = fl
	elif f == 101:
		level = _build_atelier()
	Game.player_floor = f
	player.teleport(Vector3(BuildingLayout.X_MIN - 0.6, BuildingLayout.floor_y(f) + 0.05, BuildingLayout.ELEVATOR_Z), -90.0)
	_doors(true)


func respawn_player() -> void:
	_unload_level()
	Game.player_floor = 0
	player.teleport(Vector3(0, 0.05, 7.0), 0.0)


# ---------- shops ----------

func open_paint_shop() -> void:
	var lines := ["Bonjour ! Peinture, rouleaux, escabeaux. Tout pour la tour d'en face.", "Encore un plein ?", "Les peintres qui tiennent jusqu'au 10e, j'en ai vu deux. Bon courage.", "Un vieux monsieur m'achetait du bleu, avant. Que du bleu."]
	shop_ui.open("peinture", "« %s »" % lines[randi() % lines.size()])


func open_concierge() -> void:
	var line := _concierge_line()
	Game.say.emit("Le concierge", line)
	shop_ui.open("concierge", "« %s »" % line)


func _concierge_line() -> String:
	var ev := Game.events
	if not ev.get("met_concierge", false):
		ev["met_concierge"] = true
		Game.say.emit("Le concierge", "Ah ! Vous êtes le peintre. Enfin.")
		Game.say.emit("Le concierge", "Cent étages, quatre cents pièces. Tout est gris, tout est vide. Personne n'habite ici depuis des années.")
		return "Personne. Je vends les clés et l'accès aux étages. Les conseils sont gratuits, le reste non."
	var fp := int(ev.get("footprints", 0))
	var stages := [
		[fp >= 1 and not ev.get("cl_fp", false), "cl_fp", "Des traces de pas ? Impossible. Il n'y a personne. Personne, vous m'entendez ?"],
		[Game.floors_done >= 10 and not ev.get("cl_10", false), "cl_10", "Le bouton 101 ? Une erreur du fabricant. Il n'y a jamais eu de 101e étage."],
		[Game.floors_done >= 25 and not ev.get("cl_25", false), "cl_25", "Autrefois, il y avait un peintre, ici. Anselme. Il repeignait tout en bleu. Il est parti. Enfin… je crois."],
		[Game.floors_done >= 50 and not ev.get("cl_50", false), "cl_50", "La nuit, j'entends des pots qu'on traîne, là-haut. C'est la tuyauterie. Sûrement."],
		[Game.floors_done >= 75 and not ev.get("cl_75", false), "cl_75", "Si vous montez au 101… dites-lui bonjour de ma part. Non, oubliez. Il n'y a pas de 101."],
		[Game.floors_done >= 100 and not ev.get("cl_100", false), "cl_100", "Le bouton est allumé. Allez-y. Il vous attend depuis longtemps."],
	]
	for s in stages:
		if s[0]:
			ev[s[1]] = true
			return s[2]
	return CONCIERGE_GREETINGS[randi() % CONCIERGE_GREETINGS.size()]


func on_speaker_talk(speaker: String, dur: float) -> void:
	if speaker == "Le concierge" and city.concierge:
		city.concierge.call("talk", dur)
	elif speaker == "Anselme" and level and level.has_meta("painter"):
		var npc: Node = level.get_meta("painter")
		npc.call("talk", dur)


func open_elevator() -> void:
	if traveling:
		return
	elev_ui.open()


func order_paint() -> void:
	Game.order_paint(false)


# ---------- travel ----------

func _unload_level() -> void:
	if level:
		level.queue_free()
		level = null
	Game.current_room_id = -1


func _doors(open: bool) -> void:
	var doors: Array = []
	if Game.player_floor == 0:
		doors = city.lobby_doors
	elif level is FloorLevel:
		doors = (level as FloorLevel).elevator_doors
	elif level and level.has_meta("doors"):
		doors = level.get_meta("doors")
	for d: Node3D in doors:
		var tw := create_tween()
		tw.tween_property(d, "position:z", d.get_meta("open_z") if open else d.get_meta("closed_z"), 0.6).set_trans(Tween.TRANS_SINE)


func travel_to(f: int) -> void:
	if traveling or f == Game.player_floor:
		return
	if f == 101 and Game.floors_done < Balance.FLOORS:
		return
	traveling = true
	Game.ui_blocking = true
	var from := Game.player_floor
	_doors(false)
	Sfx.play("slide")
	await get_tree().create_timer(0.55).timeout
	await hud.fade_to(1.0, 0.3).finished
	Sfx.set_hum(true)
	_unload_level()
	var y := BuildingLayout.floor_y(f)
	if f > 0 and f <= Balance.FLOORS:
		var fl := FloorLevel.new()
		add_child(fl)
		fl.build(f, open_elevator, order_paint)
		level = fl
		for d in fl.elevator_doors:
			d.position.z = d.get_meta("closed_z")
	elif f == 101:
		level = _build_atelier()
	else:
		for d in city.lobby_doors:
			d.position.z = d.get_meta("closed_z")
	player.teleport(Vector3(BuildingLayout.X_MIN - 0.6, y + 0.05, BuildingLayout.ELEVATOR_Z), -90.0)
	Game.player_floor = f
	var dur := Game.elevator_time(from, f)
	hud.travel_lbl.visible = true
	var t := 0.0
	while t < dur:
		var k := smoothstep(0.0, 1.0, t / dur)
		var shown := int(roundf(lerpf(from, f, k)))
		hud.travel_lbl.text = "RDC" if shown == 0 else ("ÉTAGE %d" % shown)
		await get_tree().process_frame
		t += get_process_delta_time()
	hud.travel_lbl.text = "RDC" if f == 0 else ("ÉTAGE %d" % f)
	Sfx.set_hum(false)
	Sfx.play("elevator_ding")
	await get_tree().create_timer(0.25).timeout
	hud.travel_lbl.visible = false
	hud.fade_to(0.0, 0.4)
	_doors(true)
	traveling = false
	Game.ui_blocking = false
	Game.save_game()
	_on_arrive(f)


func _on_arrive(f: int) -> void:
	if f >= 1 and f <= Balance.FLOORS:
		_maybe_footprints(f, false)
	elif f == 101:
		await get_tree().create_timer(1.2).timeout
		Game.say.emit("Anselme", "Te voilà enfin. Approche, approche.")


# ---------- mystery ----------

func _maybe_footprints(f: int, force: bool) -> void:
	if not (level is FloorLevel):
		return
	var fl := level as FloorLevel
	var ev := Game.events
	var last := float(ev.get("fp_time", -9999.0))
	if not force:
		if Game.rooms_done < 1 or Game.play_time - last < 150.0 or randf() > 0.4:
			return
	var candidates := []
	for id in fl.rooms_nodes:
		if Game.room_state(id) > 0:
			candidates.append(id)
	if candidates.is_empty():
		for id in fl.rooms_nodes:
			candidates.append(id)
	var rid: int = candidates[randi() % candidates.size()]
	var r := BuildingLayout.room(rid)
	ev["fp_time"] = Game.play_time
	ev["footprints"] = int(ev.get("footprints", 0)) + 1
	var y := BuildingLayout.floor_y(f) + 0.012
	var room_c := Vector3((r.x0 + r.x1) * 0.5, y, (r.z0 + r.z1) * 0.5)
	var door := Vector3(r.door_x, y, (BuildingLayout.CORRIDOR_Z1 + 0.4) if r.front else (BuildingLayout.CORRIDOR_Z0 - 0.4))
	var corr := Vector3(r.door_x, y, BuildingLayout.ELEVATOR_Z + (0.3 if r.front else -0.3))
	var elev := Vector3(BuildingLayout.X_MIN + 0.4, y, BuildingLayout.ELEVATOR_Z)
	var path := [room_c, door, corr, elev]
	var mat := ShaderMaterial.new()
	mat.shader = Geo.shader("res://shaders/decal.gdshader")
	mat.set_shader_parameter("tint", Balance.OLD_PAINTER_BLUE)
	mat.set_shader_parameter("shape", 0)
	var step := 0
	for i in path.size() - 1:
		var a: Vector3 = path[i]
		var b: Vector3 = path[i + 1]
		var d := a.distance_to(b)
		var dir := (b - a).normalized()
		var n := int(d / 0.42)
		for k in n:
			var pos := a + dir * (k * 0.42)
			var side := Vector3(-dir.z, 0, dir.x) * (0.09 if step % 2 == 0 else -0.09)
			var holder := Node3D.new()
			fl.add_child(holder)
			holder.global_position = pos + side
			holder.rotation.y = atan2(dir.x, dir.z)
			var q := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.13, 0.3)
			q.mesh = qm
			q.rotation.x = -PI * 0.5
			q.rotation.z = PI
			q.material_override = mat
			holder.add_child(q)
			step += 1
	var room_node: PaintRoom = fl.rooms_nodes.get(rid)
	if room_node and Game.room_state(rid) == 1:
		var wi := randi() % room_node.walls_def.size()
		var wd: Dictionary = room_node.walls_def[wi]
		var u := randf_range(0.5, maxf(0.6, wd.w - 0.5))
		var v := randf_range(0.5, minf(1.8, wd.h - 0.4))
		var hole: Rect2 = wd.hole
		if not hole.has_point(Vector2(u, v)):
			_ghost_paint(room_node, wi, u, v)
	var count := int(ev.footprints)
	if count == 1:
		Game.say.emit("Toi", "Des traces de pas… dans ma peinture ? Et ce bleu, d'où il sort ?")
		Game.toast.emit("Quelqu'un est passé à cet étage.", "mystery")
	else:
		Game.say.emit("Toi", FOOT_LINES[randi() % FOOT_LINES.size()])
		if randf() < 0.35 and Game.paint > 1.0:
			Game.paint -= 1.0
			Game.paint_changed.emit()
			Game.toast.emit("Il te manque un litre de peinture. Bizarre.", "mystery")
	Sfx.play("mystery", 1.0, -4.0)
	if count >= 2 and randf() < 0.6:
		_spawn_note(fl, f)


func _ghost_paint(room: PaintRoom, wi: int, u: float, v: float) -> void:
	var wd: Dictionary = room.walls_def[wi]
	var w: Dictionary = Game.rooms[room.id].walls[wi]
	if w.done:
		return
	var data: PackedByteArray = w.data
	var s := 100.0 / Balance.PX_CM
	var want := Orders.wanted(room.id, wi)
	var col: int = want if want >= 0 else (int(w.color) if int(w.color) >= 0 else Game.current_color)
	var c := room._stamp(data, wd.pw, wd.ph, u * s, v * s, 0.32 * s, 1000000, col + 1)
	w.data = data
	Game.mask_dirty.emit(room.id, wi)
	Game.register_paint(room.id, wi, c.x, c.y, false, col)
	var mat := ShaderMaterial.new()
	mat.shader = Geo.shader("res://shaders/decal.gdshader")
	mat.set_shader_parameter("tint", Balance.OLD_PAINTER_BLUE)
	mat.set_shader_parameter("shape", 1)
	mat.set_shader_parameter("noise_tex", Geo.noise())
	mat.set_shader_parameter("seed", randf() * 10.0)
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(0.75, 0.75)
	q.mesh = qm
	q.material_override = mat
	room.add_child(q)
	q.transform = Transform3D(room.wall_basis(wi), room.wall_point(wi, u, v, 0.008))


func _spawn_note(fl: FloorLevel, f: int) -> void:
	var y := BuildingLayout.floor_y(f)
	var pos := Vector3(BuildingLayout.X_MIN + 1.6, y + 0.02, BuildingLayout.ELEVATOR_Z + randf_range(-0.5, 0.5))
	var paper := Geo.box(fl, Vector3(0.21, 0.004, 0.29), pos, Geo.std(Color(0.95, 0.93, 0.85), 0.9))
	paper.rotation.y = randf() * TAU
	var idx := int(Game.events.get("notes", 0))
	var text: String = NOTES[idx % NOTES.size()]
	var prompt := func() -> String:
		return "Lire le mot griffonné"
	var use := func() -> void:
		Sfx.play("paper")
		Game.say.emit("Mot griffonné", text)
		Game.events["notes"] = idx + 1
		paper.queue_free()
	Interactable.make(fl, Vector3(0.5, 0.3, 0.5), pos + Vector3(0, 0.1, 0), prompt, use)


# ---------- bomb ----------

func place_bomb() -> void:
	if Game.bombs <= 0:
		hud.show_hint("Tu n'as pas de bombe de peinture.")
		return
	var rid := Game.current_room_id
	if rid < 0 or Game.room_state(rid) != 1:
		hud.show_hint("Pose la bombe dans une pièce ouverte et pas finie.")
		return
	var room := get_room(rid)
	if room == null:
		return
	Game.bombs -= 1
	Game.stats_changed.emit()
	var pos := player.global_position - player.global_transform.basis.z * 0.8
	pos.y = BuildingLayout.floor_y(BuildingLayout.room_floor(rid))
	var bomb := Node3D.new()
	room.add_child(bomb)
	bomb.global_position = pos
	var paint_mat := Geo.std(Game.color(Game.current_color), 0.35)
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1, 0.1, 0.05)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1, 0.1, 0.05)
	var model := (load("res://models/bombe.glb") as PackedScene).instantiate() as Node3D
	model.scale = Vector3.ONE * 1.7
	bomb.add_child(model)
	for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m and m.resource_name == "Paint":
				mi.set_surface_override_material(s, paint_mat)
			elif m and m.resource_name == "Led":
				mi.set_surface_override_material(s, lamp_mat)
	var light := Geo.omni(bomb, Vector3(0, 0.5, 0), Color(1, 0.2, 0.1), 0.0, 4.0)
	hud.show_hint("Bombe posée ! Recule…")
	for k in 4:
		lamp_mat.emission_energy_multiplier = 8.0
		light.light_energy = 2.0
		Sfx.play("fuse", 1.0 + k * 0.15)
		await get_tree().create_timer(0.15).timeout
		lamp_mat.emission_energy_multiplier = 0.5
		light.light_energy = 0.0
		await get_tree().create_timer(0.55 - k * 0.08).timeout
	if not is_instance_valid(room):
		return
	Sfx.play("bomb")
	Sfx.play("splat", 0.8)
	_shake = 1.0
	if Game.current_room_id == rid:
		_splat.color = Game.color(Game.current_color)
		_splat.color.a = 0.85
		var tw := create_tween()
		tw.tween_interval(0.25)
		tw.tween_property(_splat, "color:a", 0.0, 1.4)
	var p := CPUParticles3D.new()
	p.amount = 220
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 1.4
	p.spread = 180.0
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3(0, -9.0, 0)
	var sm := SphereMesh.new()
	sm.radius = 0.05
	sm.height = 0.1
	var mm := StandardMaterial3D.new()
	mm.albedo_color = Game.color(Game.current_color)
	sm.material = mm
	p.mesh = sm
	room.add_child(p)
	p.global_position = pos + Vector3(0, 0.3, 0)
	p.emitting = true
	get_tree().create_timer(2.0).timeout.connect(p.queue_free)
	bomb.queue_free()
	room.bomb_fill()


# ---------- celebrations ----------

func _on_room_completed(_id: int) -> void:
	Sfx.play("complete")
	Sfx.play("cash", 1.0, -4.0)


func _on_floor_completed(f: int) -> void:
	await get_tree().create_timer(0.8).timeout
	Sfx.play("floor")
	if f == 1:
		Game.say.emit("Toi", "Un étage entier. Plus que quatre-vingt-dix-neuf.")
	if Game.floors_done % 10 == 0 and Game.floors_done < Balance.FLOORS:
		Game.toast.emit("Le bouton 101 de l'ascenseur brille un peu plus.", "mystery")
	if Game.floors_done >= Balance.FLOORS:
		Game.toast.emit("Toute la tour est repeinte. Le bouton 101 s'est allumé.", "mystery")
		Game.say.emit("Toi", "Le bouton 101 vient de s'allumer…")


func _on_game_reset() -> void:
	_unload_level()
	Game.player_floor = 0
	player.teleport(Vector3(0, 0.05, 7.0), 0.0, 30.0)


# ---------- ending ----------

func _build_atelier() -> Node3D:
	var a := Node3D.new()
	add_child(a)
	var y := BuildingLayout.floor_y(101)
	var x0 := BuildingLayout.X_MIN
	var x1 := -1.0
	var z0 := -9.5
	var z1 := -2.5
	var h := 3.4
	Geo.hquad(a, x0, x1, z0, z1, y + 0.01, Geo.surface_mat(0, Color(0.5, 0.36, 0.22), Color(0.36, 0.24, 0.14), 1.0), true, true)
	Geo.hquad(a, x0, x1, z0, z1, y + h, Geo.surface_mat(2, Color(0.85, 0.85, 0.8), Color(0.8, 0.8, 0.75)), false)
	var walls := [
		[Vector3(x0, y, z0), Vector3(1, 0, 0), Vector3(0, 0, 1), x1 - x0, []],
		[Vector3(x1, y, z1), Vector3(-1, 0, 0), Vector3(0, 0, -1), x1 - x0, [Rect2(1.5, 0.8, 1.4, 1.8), Rect2(4.2, 0.8, 1.4, 1.8), Rect2(6.6, 0.8, 1.4, 1.8)]],
		[Vector3(x0, y, z1), Vector3(0, 0, -1), Vector3(1, 0, 0), z1 - z0, [Rect2(z1 - BuildingLayout.ELEVATOR_Z - 0.6, 0.0, 1.2, 2.2)]],
		[Vector3(x1, y, z0), Vector3(0, 0, 1), Vector3(-1, 0, 0), z1 - z0, []],
	]
	for wdef in walls:
		var m := ShaderMaterial.new()
		m.shader = Geo.shader("res://shaders/wall.gdshader")
		m.set_shader_parameter("noise_tex", Geo.noise())
		m.set_shader_parameter("paint_color", Balance.OLD_PAINTER_BLUE)
		m.set_shader_parameter("full", 1.0)
		m.set_shader_parameter("wall_size", Vector2(wdef[3], h))
		Geo.add_face(a, wdef[0], wdef[1], wdef[2], wdef[3], h, wdef[4], m)
	for hole: Rect2 in walls[1][4]:
		var pm := ShaderMaterial.new()
		pm.shader = Geo.shader("res://shaders/window_view.gdshader")
		pm.set_shader_parameter("height01", 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = Geo.face_mesh(Vector3(x1 - hole.position.x, y + hole.position.y, z1 + 0.1), Vector3(-1, 0, 0), Vector3(0, 0, -1), hole.size.x, hole.size.y, [Rect2(0, 0, hole.size.x, hole.size.y)])
		mi.material_override = pm
		a.add_child(mi)
	var adoors := FloorLevel.build_elevator(a, y, open_elevator)
	for d in adoors:
		d.position.z = d.get_meta("closed_z")
	a.set_meta("doors", adoors)
	Geo.omni(a, Vector3(-5.5, y + 3.0, -6.0), Color(1.0, 0.85, 0.65), 2.2, 10.0, true)
	for k in 4:
		var easel := Node3D.new()
		a.add_child(easel)
		easel.position = Vector3(-8.0 + k * 1.7, y, -8.6 + (k % 2) * 0.4)
		easel.rotation.y = 0.2 - k * 0.12
		var wood := Geo.std(Color(0.45, 0.3, 0.18), 0.7)
		Geo.box(easel, Vector3(0.05, 1.6, 0.05), Vector3(-0.35, 0.8, 0), wood, false, Vector3(0, 0, 0.15))
		Geo.box(easel, Vector3(0.05, 1.6, 0.05), Vector3(0.35, 0.8, 0), wood, false, Vector3(0, 0, -0.15))
		var art := MeshInstance3D.new()
		var qm := QuadMesh.new()
		qm.size = Vector2(0.8, 0.6)
		art.mesh = qm
		art.position = Vector3(0, 1.25, 0.05)
		var am := ShaderMaterial.new()
		am.shader = Geo.shader("res://shaders/canvas_art.gdshader")
		am.set_shader_parameter("seed", 40.0 + k)
		am.set_shader_parameter("c1", Balance.OLD_PAINTER_BLUE)
		am.set_shader_parameter("c2", Color.from_hsv(0.08 * k, 0.6, 0.9))
		am.set_shader_parameter("c3", Color(0.95, 0.92, 0.85))
		art.material_override = am
		easel.add_child(art)
	for k in 8:
		var c: Color = Balance.OLD_PAINTER_BLUE if k % 3 != 0 else Balance.COLORS[k % Balance.COLORS.size()].color
		Geo.cyl(a, 0.16, 0.32, Vector3(-2.0 - (k % 4) * 0.36, y + 0.16 + (k / 4) * 0.32, -9.1), Geo.std(c, 0.5))
	var npc := Node3D.new()
	npc.set_script(preload("res://scripts/world/npc.gd"))
	a.add_child(npc)
	npc.position = Vector3(-4.5, y, -5.2)
	npc.rotation.y = PI * 0.5
	var fig := Geo.figure(npc, Color(0.92, 0.92, 0.88), Color(0.86, 0.68, 0.56), Balance.OLD_PAINTER_BLUE, true, true)
	npc.call("attach", fig)
	for k in 6:
		var spot := Geo.sphere(fig, 0.03 + randf() * 0.03, Vector3(randf_range(-0.2, 0.2), randf_range(0.5, 1.3), -0.24), Geo.std(Balance.OLD_PAINTER_BLUE, 0.4))
		spot.scale = Vector3(1, 1, 0.3)
	var gold := Geo.std(Color(1.0, 0.8, 0.3), 0.2, 1.0, Color(1.0, 0.7, 0.2), 0.6)
	var brush := Node3D.new()
	fig.get_node("Body/ArmR").add_child(brush)
	brush.position = Vector3(0, -0.3, -0.05)
	Geo.cyl(brush, 0.02, 0.3, Vector3(0, 0, 0), gold)
	Geo.box(brush, Vector3(0.06, 0.08, 0.03), Vector3(0, -0.18, 0), gold)
	a.set_meta("painter", npc)
	var prompt := func() -> String:
		return "Parler à Anselme"
	Interactable.make(a, Vector3(1.0, 2.0, 1.0), npc.position + Vector3(0, 1.0, 0), prompt, _talk_anselme)
	return a


func _talk_anselme() -> void:
	if Game.events.get("anselme_done", false):
		Game.say.emit("Anselme", "Va. D'autres tours t'attendent. Et garde le bleu pour les grandes occasions.")
		await get_tree().create_timer(3.5).timeout
		menus.show_end()
		Game.ui_blocking = true
		return
	Game.events["anselme_done"] = true
	var lines := [
		"Quarante ans que je repeins cette tour. La nuit, en cachette.",
		"Quand le propriétaire est parti, plus personne ne payait. Alors j'ai continué. Pour rien. Pour elle.",
		"Les traces, c'était moi. Le bleu aussi. Je voulais voir si tu tiendrais jusqu'en haut.",
		"Tu as tenu. Cent étages. Quatre cents pièces. Même le concierge n'y croyait pas.",
		"Mes genoux ne montent plus aux échelles. Prends ça : mon pinceau d'or.",
		"Il y a d'autres tours grises dans cette ville. Bien plus grandes.",
	]
	for l in lines:
		Game.say.emit("Anselme", l)
	while hud.is_talking():
		await get_tree().create_timer(0.3).timeout
	Sfx.play("floor")
	Game.ending_seen = true
	Game.save_game()
	menus.show_end()
	Game.ui_blocking = true
