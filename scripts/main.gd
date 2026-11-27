extends Node

const INTRO := [
	"On t'a confié un chantier.",
	"Un vieil immeuble, vide depuis des années.",
	"100 étages. 400 pièces.",
	"",
	"Et un pinceau.",
]

var world: World
var ui: CanvasLayer
var hud: Hud
var shop_ui: ShopUi
var elev_ui: ElevatorUi
var menus: Menus
var paused := false
var _shot := ""
var _shot_out := ""


func _ready() -> void:
	world = World.new()
	add_child(world)
	ui = CanvasLayer.new()
	ui.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(ui)
	hud = Hud.new()
	ui.add_child(hud)
	shop_ui = ShopUi.new()
	ui.add_child(shop_ui)
	elev_ui = ElevatorUi.new()
	ui.add_child(elev_ui)
	menus = Menus.new()
	ui.add_child(menus)
	world.attach_ui(hud, shop_ui, elev_ui, menus)
	menus.play_pressed.connect(_on_play)
	menus.resume_pressed.connect(_resume)
	menus.quit_to_menu.connect(_quit_to_menu)
	menus.prestige_pressed.connect(_prestige)
	menus.debug_action.connect(_debug)
	var intro_lines: Array = INTRO.duplicate()
	intro_lines[3] = "%s cm² de murs." % Game.fmt_int(Game.total_px() * Balance.CM2_PER_PX)
	INTRO_LINES = intro_lines
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shot="):
			_shot = a.substr(7)
		elif a.begins_with("--out="):
			_shot_out = a.substr(6)
	if _shot != "":
		Game.shot_mode = true
		Game.save_path = "user://save_test.json"
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_run_shot.call_deferred()
		return
	_show_menu()


var INTRO_LINES: Array = []


func _show_menu() -> void:
	Game.playing = false
	hud.set_play_visible(false)
	world.use_menu_camera(true)
	menus.show_main()


func _on_play(cont: bool) -> void:
	menus.hide_menus()
	if cont and Game.load_game():
		Game.player_floor = 0
		world.player.teleport(Vector3(BuildingLayout.X_MIN + 1.8, 0.05, BuildingLayout.ELEVATOR_Z), -90.0)
		_start_playing()
		Game.toast.emit("Bon retour sur le chantier.", "info")
		return
	Game.delete_save()
	Game.new_game()
	menus.play_intro(INTRO_LINES, _after_intro)


func _after_intro() -> void:
	Game.intro_done = true
	world.player.teleport(Vector3(0, 0.05, 7.0), 0.0, 32.0)
	_start_playing()
	await get_tree().create_timer(1.2).timeout
	Game.say.emit("Toi", "C'est… haut. Bon. Il me faut de la peinture.")
	Game.save_game()


func _start_playing() -> void:
	world.use_menu_camera(false)
	hud.set_play_visible(true)
	hud.shown_money = Game.money
	hud.shown_px = Game.painted_px
	Game.playing = true
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if _shot != "" else Input.MOUSE_MODE_CAPTURED
	Game.money_changed.emit()
	Game.stats_changed.emit()
	Game.tool_changed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("debug") and Game.playing:
		menus.toggle_debug()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("pause"):
		if menus.debug_panel.visible:
			menus.toggle_debug()
		elif paused:
			_resume()
		elif Game.playing and not Game.ui_blocking:
			_pause()
		get_viewport().set_input_as_handled()
		return
	if Game.playing and not Game.ui_blocking and event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Game.playing and event.is_action_pressed("jump") and hud.is_talking() and not world.player.is_on_floor():
		hud.skip_sub()


func _pause() -> void:
	paused = true
	get_tree().paused = true
	menus.show_pause()


func _resume() -> void:
	paused = false
	get_tree().paused = false
	menus.hide_menus()
	Game.ui_blocking = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _quit_to_menu() -> void:
	Game.save_game()
	paused = false
	get_tree().paused = false
	world.respawn_player()
	_show_menu()


func _prestige() -> void:
	Game.prestige += 1
	Game.new_game(true)
	menus.hide_menus()
	world.player.teleport(Vector3(0, 0.05, 7.0), 0.0, 32.0)
	_start_playing()
	Game.toast.emit("Nouvel immeuble ! Tout est payé ×%d." % int(pow(2.0, Game.prestige)), "big")
	Game.save_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		Game.save_game()


func _debug(id: String) -> void:
	match id:
		"money":
			Game.earn(100000.0)
		"keys":
			Game.keys += 20
		"paint":
			Game.paint = Game.capacity()
			Game.paint_changed.emit()
		"floors":
			Game.floors_unlocked = Balance.FLOORS
			Game._rebuild_progress_image()
		"tools":
			for i in Game.tools_owned.size():
				Game.tools_owned[i] = true
			Game.height_level = Balance.HEIGHTS.size() - 1
			Game.tool_changed.emit()
		"room":
			if Game.current_room_id >= 0:
				Game.force_complete_room(Game.current_room_id, Game.current_color)
		"floor":
			if Game.player_floor >= 1 and Game.player_floor <= Balance.FLOORS:
				for i in Balance.ROOMS_PER_FLOOR:
					Game.force_complete_room(BuildingLayout.room_id(Game.player_floor, i), (i + Game.player_floor) % 6)
		"99":
			Game.floors_unlocked = Balance.FLOORS
			for f in range(1, Balance.FLOORS + 1):
				if f == Game.player_floor:
					continue
				if Game.floors_done >= 99:
					break
				for i in Balance.ROOMS_PER_FLOOR:
					Game.force_complete_room(BuildingLayout.room_id(f, i), (i + f) % 8)
		"speed":
			Engine.time_scale = 1.0 if Engine.time_scale > 1.0 else 10.0
		"footprints":
			if Game.player_floor >= 1:
				world._maybe_footprints(Game.player_floor, true)
		"shot":
			_capture("user://capture_%d.png" % Time.get_ticks_msec())
	Game.stats_changed.emit()


func _capture(path: String) -> void:
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(path)
	Game.toast.emit("Capture enregistrée : %s" % ProjectSettings.globalize_path(path), "info")


func _wait(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _check(cond: bool, what: String) -> void:
	print(("OK   " if cond else "FAIL ") + what)


func _use_all(node: Node) -> void:
	for c in node.find_children("*", "Interactable", true, false):
		var it := c as Interactable
		if it.prompt() != "":
			it.use()


func _run_smoke() -> void:
	_start_playing()
	Game.buy_paint(1.0)
	_check(Game.paint > 0.9, "achat peinture")
	Game.buy_key()
	_check(Game.keys == 1, "achat clé")
	await world.travel_to(1)
	_check(Game.player_floor == 1 and world.get_room(0) != null, "ascenseur étage 1")
	var r0 := world.get_room(0)
	r0._door_use()
	_check(Game.room_state(0) == 1, "porte ouverte avec clé")
	var m0 := Game.money
	var small := 0
	for i in r0.walls_def.size():
		if r0.walls_def[i].w < r0.walls_def[small].w:
			small = i
	var wd: Dictionary = r0.walls_def[small]
	for k in 30:
		r0.paint_disc(small, 0.2, 1.0, 0.05, Game.max_paintable_px(), false)
	_check(Game.money == m0, "pan à moitié peint : pas encore payé")
	var u := 0.0
	while u <= wd.w + 0.05:
		var v := 0.0
		while v <= wd.h + 0.05:
			r0.paint_disc(small, u, v, 0.12, Game.max_paintable_px(), false)
			v += 0.1
		u += 0.1
	_check(Game.walls_done == 1 and Game.money > m0, "pan terminé payé %s (%s m²)" % [Game.fmt_money(Game.money - m0), Game.fmt_num(Game.wall_area_m2(0, small), 2)])
	Game.earn(5000000.0)
	Game.paint = Game.capacity()
	Game.set_color(4)
	var m1 := Game.money
	u = 0.0
	while u <= wd.w + 0.05:
		var v := 0.0
		while v <= wd.h + 0.05:
			r0.paint_disc(small, u, v, 0.12, Game.max_paintable_px(), false)
			v += 0.1
		u += 0.1
	var w0: Dictionary = Game.rooms[0].walls[small]
	_check(w0.done and int(w0.color) == 4 and Game.walls_done == 1 and Game.money == m1, "repeint dans une autre couleur, sans double paie")
	var sold := BuildingLayout.room_id(2, 0)
	var order := Orders.get_order(sold)
	_check(not order.is_empty() and Orders.get_order(BuildingLayout.room_id(1, 0)).is_empty(), "fiche d'acheteur (%s)" % order.get("buyer", "?"))
	Game.keys += 1
	Game.open_room(sold)
	var want := Orders.wanted(sold, 0)
	var wrong := 0 if want != 0 else 1
	var m2 := Game.money
	var wd0 := Game.walls_done
	Game._complete_wall(sold, 0, wrong)
	_check(Game.money == m2 and Game.walls_done == wd0 and not Game.wall_ok(sold, 0), "mauvaise couleur : pas payé")
	Game._complete_wall(sold, 0, want)
	_check(Game.money > m2 and Game.walls_done == wd0 + 1 and Game.wall_ok(sold, 0), "bonne couleur : payé")
	Game.force_complete_room(sold, 0)
	var ok_cols := Game.room_state(sold) == 2
	var cols := Game.room_colors(sold)
	for i in cols.size():
		if int(cols[i]) != Orders.wanted(sold, i):
			ok_cols = false
	_check(ok_cols, "pièce vendue terminée aux couleurs de la fiche")
	var ans := 0
	for fl in range(80, 91):
		for i in 4:
			if Orders.wanted(BuildingLayout.room_id(fl, i), 0) == Balance.ANSELME:
				ans += 1
	_check(ans >= 1, "commandes en bleu Anselme (%d)" % ans)
	Game.buy_upgrade("vitesse")
	Game.buy_tool(1)
	Game.buy_tool_level(1)
	Game.buy_height()
	Game.buy_transport()
	Game.set_color(2)
	Game.buy_bomb()
	Game.buy_key()
	Game.buy_key()
	Game.buy_key()
	Game.buy_floor()
	Game.buy_upgrade("monte_charge")
	Game.buy_upgrade("apprentis")
	Game.buy_upgrade("tarif")
	_check(Game.tools_owned[1] and Game.height_level == 1 and Game.floors_unlocked == 2, "achats")
	shop_ui.open("peinture")
	shop_ui._rebuild()
	shop_ui.close_shop()
	shop_ui.open("concierge")
	shop_ui._rebuild()
	shop_ui.close_shop()
	elev_ui.open()
	elev_ui._refresh()
	elev_ui.close_ui()
	Game.buy_paint(100.0)
	for i in range(1, 4):
		world.get_room(i)._door_use()
	_check(Game.room_state(1) == 1 and Game.room_state(3) == 1, "autres portes")
	for i in range(1, 4):
		_use_all(world.get_room(i))
	Game.force_complete_room(0, 2)
	_check(Game.room_state(0) == 2 and Game.rooms_done == 2, "pièce terminée")
	Game.current_room_id = 3
	world.player.global_position = world.get_room(3).center + Vector3(0, 0.05, 0)
	await world.place_bomb()
	await get_tree().create_timer(3.0).timeout
	_check(Game.room_state(3) == 2, "bombe de peinture")
	world._maybe_footprints(1, true)
	world._maybe_footprints(1, true)
	_check(int(Game.events.get("footprints", 0)) == 2, "traces de pas")
	await get_tree().create_timer(2.0).timeout
	_check(Game.room_state(1) == 1 and Game.room_painted_ratio(1) > 0.0, "apprenti au travail (%.3f)" % Game.room_painted_ratio(1))
	Game.paint = 0.0
	_check(Game.order_paint(false), "commande monte-charge")
	Game.order_timer = 0.1
	await get_tree().create_timer(0.5).timeout
	_check(Game.paint > 0.0, "livraison monte-charge")
	await world.travel_to(0)
	_check(Game.player_floor == 0, "retour au hall")
	world.open_concierge()
	shop_ui.close_shop()
	Game.intro_done = true
	Game.shot_mode = false
	var before_px := Game.painted_px
	var before_rooms := Game.rooms_done
	Game.save_game()
	Game.shot_mode = true
	Game.load_game()
	_check(Game.painted_px == before_px and Game.rooms_done == before_rooms, "sauvegarde / chargement")
	await world.travel_to(1)
	_check(Game.room_state(1) == 1 and world.get_room(1) != null, "pièce rechargée")
	_debug("99")
	_check(Game.floors_done >= 99, "debug 99 étages (%d)" % Game.floors_done)
	_debug("floor")
	_check(Game.floors_done == 100, "100 étages")
	await world.travel_to(101)
	_check(Game.player_floor == 101 and world.level != null, "étage 101")
	world._talk_anselme()
	await get_tree().create_timer(1.0).timeout
	_prestige()
	_check(Game.prestige == 1 and Game.painted_px == 0, "nouvel immeuble")
	Game.delete_save()
	print("SMOKE DONE")
	get_tree().quit()


func _run_shot() -> void:
	Game.new_game()
	Game.intro_done = true
	if _shot == "smoke":
		await _run_smoke()
		return
	if _shot == "sold" or _shot == "fiche":
		var rid := BuildingLayout.room_id(2, 0)
		Game.floors_unlocked = 2
		Game.transport_level = 1
		Game.paint = 1.3
		Game.tools_owned[2] = true
		Game.current_tool = 2
		_start_playing()
		world.jump_to(2)
		Game.keys = 1
		Game.open_room(rid)
		await _wait(5)
		var room := world.get_room(rid)
		var sides := BuildingLayout.side_walls_by_length(rid)
		var wi: int = sides[0]
		var want := Orders.wanted(rid, wi)
		Game.current_color = 5
		for k in 34:
			for j in 16:
				room.paint_disc(wi, 0.3 + k * 0.05, 0.3 + j * 0.1, 0.09, 100000, false)
		Game.current_color = want
		for k in 22:
			for j in 12:
				room.paint_disc(wi, 1.2 + k * 0.05, 0.9 + j * 0.1, 0.09, 100000, false)
		Game.paint = 1.3
		Game.paint_changed.emit()
		Game.tool_changed.emit()
		var wd: Dictionary
		var pos: Vector3
		var n: Vector3
		if _shot == "fiche":
			var ci := BuildingLayout.wall_index(rid, "corridor")
			wd = room.walls_def[ci]
			var hole: Rect2 = wd.hole
			var uf: float = hole.end.x + 0.34 if hole.end.x + 0.6 < float(wd.w) else hole.position.x - 0.34
			n = wd.normal
			pos = wd.origin + wd.u * (uf - 0.15) + n * 0.75
		else:
			wd = room.walls_def[wi]
			n = wd.normal
			pos = wd.origin + wd.u * 1.5 + n * 2.1
		pos.y = BuildingLayout.floor_y(2) + 0.05
		world.player.teleport(pos, rad_to_deg(atan2(n.x, n.z)), -14.0 if _shot == "fiche" else -4.0)
		Game.current_room_id = rid
		await _wait(90)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_out)
		get_tree().quit()
		return
	if _shot.begins_with("plan"):
		var parts := _shot.substr(4).split("_")
		var f := int(parts[0])
		var ri := int(parts[1]) if parts.size() > 1 else 0
		Game.floors_unlocked = maxi(f, 1)
		Game.keys = 1
		_start_playing()
		world.jump_to(f)
		var rid := BuildingLayout.room_id(f, ri)
		Game.open_room(rid)
		await _wait(5)
		var r := BuildingLayout.room(rid)
		var y := BuildingLayout.floor_y(f) + 0.05
		var sx: float = r.x0 + 0.55
		var sz: float = (r.z0 + 0.55) if r.front else (r.z1 - 0.55)
		var tx: float = r.x1
		var tz: float = r.z1 if r.front else r.z0
		var yaw := rad_to_deg(atan2(-(tx - sx), -(tz - sz)))
		world.player.teleport(Vector3(sx, y, sz), yaw, -12.0)
		world.player.cam.fov = 95.0
		Game.settings.fov = 95.0
		await _wait(90)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(_shot_out)
		get_tree().quit()
		return
	match _shot:
		"menu":
			_show_menu()
			await _wait(150)
		"street":
			world.player.teleport(Vector3(1.5, 0.05, 9.5), 10.0, 38.0)
			_start_playing()
			Game.paint = 0.0
			await _wait(150)
		"lobby":
			world.player.teleport(Vector3(1.0, 0.05, -3.0), -80.0, -2.0)
			_start_playing()
			Game.keys = 1
			await _wait(60)
			Game.say.emit("Le concierge", "Ah ! Vous êtes le peintre. Enfin.")
			world.city.concierge.call("talk", 3.0)
			await _wait(120)
		"room", "shop", "elevator", "high", "brush", "spalter", "gun":
			Game.money = 4200.0
			Game.keys = 3
			Game.tools_owned[1] = true
			Game.tools_owned[2] = true
			Game.tools_owned[5] = true
			Game.current_tool = {"brush": 0, "spalter": 1, "gun": 5}.get(_shot, 2)
			Game.tool_levels[2] = 3
			Game.transport_level = 2
			Game.paint = 7.4
			Game.current_color = 3
			Game.floors_unlocked = 6
			for f in range(1, 4):
				for i in 4:
					Game.force_complete_room(BuildingLayout.room_id(f, i), [1, 2, 3, 4, 5, 6, 7, 0][(f + i) % 8])
			if _shot == "high":
				Game.floors_unlocked = 60
				for f in range(4, 46):
					for i in 4:
						if f == 45 and i > 1:
							continue
						Game.force_complete_room(BuildingLayout.room_id(f, i), (f * 3 + i) % 10)
				world.player.teleport(Vector3(-6.0, 0.05, 10.5), 20.0, 48.0)
				_start_playing()
				await _wait(150)
			else:
				_start_playing()
				world.jump_to(4)
				var rid := BuildingLayout.room_id(4, 0)
				Game.open_room(rid)
				Game.keys = 2
				await _wait(10)
				var room := world.get_room(rid)
				var wd: Dictionary = room.walls_def[1]
				Game.current_color = 3
				for k in 26:
					var u := 0.3 + k * 0.11
					for j in 16:
						room.paint_disc(1, u + sin(j * 0.7) * 0.04, 0.2 + j * 0.1, 0.09, 100000, false)
				Game.current_color = 3
				var wd2: Dictionary = room.walls_def[2]
				for k in 40:
					room.paint_disc(2, 0.3 + k * 0.05, 1.0 + sin(k * 0.4) * 0.3, 0.12, 100000, false)
				var r := BuildingLayout.room(rid)
				var c := Vector3((r.x0 + r.x1) * 0.5, BuildingLayout.floor_y(4) + 0.05, r.z0 + 0.45)
				world.player.teleport(c + Vector3(0.2, 0, 0), 200.0, -4.0)
				Game.current_room_id = rid
				await _wait(30)
				if _shot == "shop":
					shop_ui.open("peinture", "« Encore un plein ? »")
				elif _shot == "elevator":
					elev_ui.open()
				elif _shot == "room":
					Input.action_press("paint")
				else:
					world.player.teleport(c + Vector3(0.2, 0, 0.9), 180.0, -6.0)
				await _wait(120)
		"ending":
			Game.floors_unlocked = 100
			_start_playing()
			world.jump_to(101)
			world.player.teleport(Vector3(-8.2, BuildingLayout.floor_y(101) + 0.05, -6.0), -70.0, -3.0)
			await _wait(60)
			Game.say.emit("Anselme", "Te voilà enfin. Approche, approche.")
			await _wait(100)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(_shot_out if _shot_out != "" else "user://shot.png")
	get_tree().quit()
