extends Node

signal money_changed
signal stats_changed
signal paint_changed
signal room_state_changed(room_id: int)
signal room_completed(room_id: int)
signal wall_completed(room_id: int, wall_idx: int)
signal wall_paid(room_id: int, wall_idx: int, value: float)
signal wall_refused(room_id: int, wall_idx: int)
signal floor_completed(f: int)
signal mask_dirty(room_id: int, wall_idx: int)
signal toast(text: String, kind: String)
signal say(speaker: String, text: String)
signal tool_changed
signal order_arrived
signal game_reset

var save_path := "user://save.json"
const SETTINGS_PATH := "user://settings.cfg"

var money := 0.0
var keys := 0
var paint := 0.0
var levels := {}
var tools_owned: Array = []
var tool_levels: Array = []
var current_tool := 0
var height_level := 0
var transport_level := 0
var current_color := 1
var bombs := 0
var bombs_bought := 0
var floors_unlocked := 1
var rooms := {}
var rooms_opened := 0
var painted_px := 0
var walls_done := 0
var rooms_done := 0
var floors_done := 0
var paintings := 0
var events := {}
var prestige := 0
var play_time := 0.0
var order_timer := -1.0
var order_liters := 0.0
var intro_done := false
var ending_seen := false
var player_floor := 0
var current_room_id := -1

var ui_blocking := false
var shot_mode := false
var playing := false
var progress_image: Image
var progress_texture: ImageTexture
var palette_texture: ImageTexture
var settings := {"master": 0.9, "music": 0.6, "sfx": 0.9, "sensitivity": 0.22, "fov": 75.0, "fullscreen": false}

var _autosave_timer := 0.0
var _apprentice_room := -1
var _apprentice_carry := 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_setup_input()
	load_settings()
	progress_image = Image.create(4, Balance.FLOORS + 1, false, Image.FORMAT_RGBA8)
	progress_texture = ImageTexture.create_from_image(progress_image)
	var pal := Image.create(64, 1, false, Image.FORMAT_RGBA8)
	for i in Balance.palette_size():
		pal.set_pixel(i, 0, Balance.palette_color(i))
	palette_texture = ImageTexture.create_from_image(pal)
	reset_state()


func _setup_input() -> void:
	var keys_map := {
		"move_forward": [KEY_W], "move_back": [KEY_S], "move_left": [KEY_A], "move_right": [KEY_D],
		"jump": [KEY_SPACE], "sprint": [KEY_SHIFT], "interact": [KEY_E], "color_next": [KEY_C], "color_prev": [KEY_X],
		"bomb": [KEY_B], "flashlight": [KEY_F], "pause": [KEY_ESCAPE], "debug": [KEY_F1],
		"tool_1": [KEY_1], "tool_2": [KEY_2], "tool_3": [KEY_3], "tool_4": [KEY_4], "tool_5": [KEY_5], "tool_6": [KEY_6],
	}
	for action in keys_map:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		for k in keys_map[action]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(action, ev)
	if not InputMap.has_action("paint"):
		InputMap.add_action("paint")
		var mb := InputEventMouseButton.new()
		mb.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("paint", mb)
	for pair in [["tool_next", MOUSE_BUTTON_WHEEL_DOWN], ["tool_prev", MOUSE_BUTTON_WHEEL_UP]]:
		if not InputMap.has_action(pair[0]):
			InputMap.add_action(pair[0])
			var w := InputEventMouseButton.new()
			w.button_index = pair[1]
			InputMap.action_add_event(pair[0], w)


func reset_state() -> void:
	money = Balance.START_MONEY
	keys = 0
	paint = Balance.START_PAINT
	levels = {}
	for id in Balance.UPGRADES:
		levels[id] = 0
	tools_owned = []
	tool_levels = []
	for i in Balance.TOOLS.size():
		tools_owned.append(i == 0)
		tool_levels.append(0)
	current_tool = 0
	height_level = 0
	transport_level = 0
	current_color = 1
	bombs = 0
	bombs_bought = 0
	floors_unlocked = 1
	rooms = {}
	rooms_opened = 0
	painted_px = 0
	walls_done = 0
	rooms_done = 0
	floors_done = 0
	paintings = 0
	events = {}
	play_time = 0.0
	order_timer = -1.0
	intro_done = false
	ending_seen = false
	player_floor = 0
	current_room_id = -1
	_rebuild_progress_image()


func _process(delta: float) -> void:
	if not playing:
		return
	play_time += delta
	_autosave_timer += delta
	if _autosave_timer > 20.0:
		_autosave_timer = 0.0
		save_game()
	if order_timer > 0.0:
		order_timer -= delta
		if order_timer <= 0.0:
			order_timer = -1.0
			paint = minf(capacity(), paint + order_liters)
			Sfx.play("elevator_ding")
			toast.emit("Le monte-charge a livré %s L de peinture." % fmt_num(order_liters, 1), "good")
			paint_changed.emit()
			order_arrived.emit()
	elif level("porteur") > 0 and level("monte_charge") > 0 and paint < capacity() * 0.15 and player_floor > 0:
		order_paint(true)
	_update_apprentices(delta)


# ---------- derived values ----------

func level(id: String) -> int:
	return int(levels.get(id, 0))


func pay_mult() -> float:
	return pow(1.12, level("tarif")) * pow(2.0, prestige)


func wall_area_m2(id: int, wi: int) -> float:
	return float(BuildingLayout.walls(id)[wi].paintable) * Balance.CM2_PER_PX / 10000.0


func wall_value(id: int, wi: int) -> float:
	return (Balance.PANEL_FIXED + wall_area_m2(id, wi) * Balance.PANEL_PER_M2) * pay_mult()


func room_value(id: int) -> float:
	var v := 0.0
	for wi in BuildingLayout.walls(id).size():
		v += wall_value(id, wi)
	return v


func paint_price() -> float:
	return Balance.PAINT_PRICE_PER_LITER * (1.0 - 0.07 * level("remise"))


func rendement() -> float:
	return 1.0 + 0.35 * level("rendement")


func liters_per_px() -> float:
	return Balance.CM2_PER_PX / (Balance.CM2_PER_LITER * rendement())


func capacity() -> float:
	return Balance.TRANSPORTS[transport_level].cap


func tool_data() -> Dictionary:
	return Balance.TOOLS[current_tool]


func tool_width_cm() -> float:
	return Balance.tool_width(current_tool, tool_levels[current_tool])


func tool_speed_cms() -> float:
	return 140.0 * (1.0 + 0.28 * level("vitesse")) * float(tool_data().speed)


func reach_height() -> float:
	return float(Balance.HEIGHTS[height_level].h) + float(tool_data().reach)


func elevator_time(from_f: int, to_f: int) -> float:
	var d := absi(to_f - from_f)
	return clampf(1.0 + d * 0.11 / (1.0 + 0.6 * level("ascenseur")), 1.0, 9.0)


func order_delay() -> float:
	return 24.0 / (1.0 + 0.8 * maxf(level("monte_charge") - 1, 0))


func apprentice_rate_px() -> float:
	return level("apprentis") * Balance.APPRENTICE_RATE * (1.0 + 0.3 * level("formation")) / Balance.CM2_PER_PX


func total_px() -> int:
	return BuildingLayout.building_total_px()


func painted_cm2() -> float:
	return float(painted_px) * Balance.CM2_PER_PX


func color(idx: int) -> Color:
	return Balance.palette_color(idx)


func room_state(id: int) -> int:
	if rooms.has(id):
		return int(rooms[id].state)
	return 0


func room_painted_ratio(id: int) -> float:
	if room_state(id) == 2:
		return 1.0
	if not rooms.has(id):
		return 0.0
	var tot := BuildingLayout.room_total_px(id)
	var p := 0
	for w in rooms[id].walls:
		p += int(w.px)
	return float(p) / float(maxi(tot, 1))


func floor_done_count(f: int) -> int:
	var n := 0
	for i in Balance.ROOMS_PER_FLOOR:
		if room_state(BuildingLayout.room_id(f, i)) == 2:
			n += 1
	return n


# ---------- economy ----------

func can_afford(cost: float) -> bool:
	return money >= cost - 0.0001


func spend(cost: float) -> bool:
	if not can_afford(cost):
		Sfx.play("deny")
		toast.emit("Pas assez d'argent.", "bad")
		return false
	money -= cost
	money_changed.emit()
	Sfx.play("buy")
	return true


func earn(amount: float) -> void:
	money += amount
	money_changed.emit()


func buy_paint(liters: float) -> void:
	var room_left := capacity() - paint
	liters = minf(liters, room_left)
	if liters <= 0.01:
		toast.emit("Tu ne peux pas porter plus de peinture.", "bad")
		Sfx.play("deny")
		return
	var cost := liters * paint_price()
	if money < cost:
		liters = floorf(money / paint_price() * 10.0) / 10.0
		cost = liters * paint_price()
		if liters <= 0.0:
			Sfx.play("deny")
			toast.emit("Pas assez d'argent.", "bad")
			return
	money -= cost
	paint += liters
	Sfx.play("pour")
	money_changed.emit()
	paint_changed.emit()


func order_paint(auto := false) -> bool:
	if level("monte_charge") <= 0 or order_timer > 0.0:
		return false
	var liters := capacity() - paint
	if liters < 0.2:
		if not auto:
			toast.emit("Ton stock est déjà plein.", "bad")
		return false
	var cost := liters * paint_price() * (1.0 + Balance.ORDER_FEE)
	if money < cost:
		liters = floorf(money / (paint_price() * (1.0 + Balance.ORDER_FEE)) * 10.0) / 10.0
		cost = liters * paint_price() * (1.0 + Balance.ORDER_FEE)
		if liters < 0.2:
			if not auto:
				Sfx.play("deny")
				toast.emit("Pas assez d'argent pour commander.", "bad")
			return false
	money -= cost
	money_changed.emit()
	order_liters = liters
	order_timer = order_delay()
	Sfx.play("click")
	toast.emit(("Ton porteur a commandé" if auto else "Commandé :") + " %s L, livraison dans %d s." % [fmt_num(liters, 1), int(order_timer)], "info")
	return true


func buy_key() -> void:
	if spend(Balance.key_price(rooms_opened + keys)):
		keys += 1
		stats_changed.emit()


func buy_floor() -> void:
	if floors_unlocked >= Balance.FLOORS:
		return
	var f := floors_unlocked + 1
	if spend(Balance.floor_price(f)):
		floors_unlocked = f
		Sfx.play("unlock")
		toast.emit("L'étage %d est ouvert. L'ascenseur t'y emmène." % f, "good")
		stats_changed.emit()
		_rebuild_progress_image()


func buy_upgrade(id: String) -> void:
	var u: Dictionary = Balance.UPGRADES[id]
	var lv := level(id)
	if lv >= int(u.max):
		return
	if spend(Balance.upgrade_cost(id, lv)):
		levels[id] = lv + 1
		stats_changed.emit()
		tool_changed.emit()


func buy_tool(i: int) -> void:
	if tools_owned[i]:
		return
	if spend(Balance.TOOLS[i].price):
		tools_owned[i] = true
		current_tool = i
		toast.emit("Nouvel outil : %s" % Balance.TOOLS[i].name, "good")
		tool_changed.emit()
		stats_changed.emit()


func buy_tool_level(i: int) -> void:
	if not tools_owned[i] or tool_levels[i] >= int(Balance.TOOLS[i].levels):
		return
	if spend(Balance.tool_level_cost(i, tool_levels[i])):
		tool_levels[i] += 1
		tool_changed.emit()
		stats_changed.emit()


func buy_height() -> void:
	if height_level + 1 >= Balance.HEIGHTS.size():
		return
	if spend(Balance.HEIGHTS[height_level + 1].price):
		height_level += 1
		toast.emit("Tu peux maintenant peindre jusqu'à %s m." % fmt_num(Balance.HEIGHTS[height_level].h, 2), "good")
		stats_changed.emit()
		tool_changed.emit()


func buy_transport() -> void:
	if transport_level + 1 >= Balance.TRANSPORTS.size():
		return
	if spend(Balance.TRANSPORTS[transport_level + 1].price):
		transport_level += 1
		toast.emit("%s : tu portes %s L." % [Balance.TRANSPORTS[transport_level].name, fmt_num(capacity(), 0)], "good")
		paint_changed.emit()
		stats_changed.emit()



func buy_bomb() -> void:
	if spend(Balance.bomb_price(bombs_bought)):
		bombs += 1
		bombs_bought += 1
		stats_changed.emit()


func sell_paintings() -> void:
	if paintings <= 0:
		return
	var value := paintings_value()
	earn(value)
	Sfx.play("cash")
	toast.emit("Le concierge t'a racheté %d tableau(x) pour %s." % [paintings, fmt_money(value)], "good")
	paintings = 0
	events["paintings_sold"] = int(events.get("paintings_sold", 0)) + 1
	stats_changed.emit()


func paintings_value() -> float:
	return paintings * (Balance.PAINTING_BASE_VALUE + 40.0 * player_floor) * pay_mult()


func cycle_tool(dir: int) -> void:
	var n := Balance.TOOLS.size()
	for step in n:
		var i := posmod(current_tool + dir * (step + 1), n)
		if tools_owned[i]:
			if i != current_tool:
				current_tool = i
				Sfx.play("click")
				tool_changed.emit()
			return


func select_tool(i: int) -> void:
	if i < tools_owned.size() and tools_owned[i] and i != current_tool:
		current_tool = i
		Sfx.play("click")
		tool_changed.emit()


func cycle_color(dir: int) -> void:
	var n := Balance.NUANCIER
	if current_color >= n:
		current_color = 0 if dir > 0 else n - 1
	else:
		current_color = posmod(current_color + dir, n)
	Sfx.play("click")
	tool_changed.emit()


func set_color(i: int) -> void:
	if i == current_color:
		toast.emit("Ton pot est déjà en %s." % Balance.palette_name(i).to_lower(), "info")
		return
	current_color = i
	Sfx.play("pour", 1.3, -4.0)
	toast.emit("Ton pot prend la teinte : %s" % Balance.palette_name(i), "good")
	tool_changed.emit()


# ---------- rooms & painting ----------

func room_data(id: int) -> Dictionary:
	if rooms.has(id):
		return rooms[id]
	var d := {"state": 0, "walls": [], "flags": {}}
	rooms[id] = d
	return d


func _ensure_masks(id: int) -> void:
	var d := room_data(id)
	if d.walls.size() > 0:
		return
	var ws := []
	for wd in BuildingLayout.walls(id):
		var data := PackedByteArray()
		data.resize(wd.pw * wd.ph)
		data.fill(0)
		var hp: Rect2i = wd.hole_px
		for y in range(hp.position.y, hp.end.y):
			var row: int = y * wd.pw
			for x in range(hp.position.x, hp.end.x):
				data[row + x] = 255
		ws.append({"px": 0, "color": -1, "data": data, "scan": 0, "done": false})
	d.walls = ws


func open_room(id: int) -> bool:
	if room_state(id) != 0:
		return true
	if keys <= 0:
		Sfx.play("deny")
		toast.emit("Il te faut une clé. Le concierge en vend.", "bad")
		return false
	keys -= 1
	rooms_opened += 1
	var d := room_data(id)
	d.state = 1
	_ensure_masks(id)
	Sfx.play("unlock")
	room_state_changed.emit(id)
	stats_changed.emit()
	_set_progress_pixel(id)
	return true


func wall_mask(id: int, wall_idx: int) -> PackedByteArray:
	if room_state(id) != 1:
		return PackedByteArray()
	return rooms[id].walls[wall_idx].data


func max_paintable_px() -> int:
	var lpp := liters_per_px()
	return int(floor(paint / lpp))


func register_paint(id: int, wall_idx: int, new_px: int, over_px: int, by_player: bool, color_idx: int) -> void:
	if new_px + over_px <= 0 or room_state(id) != 1:
		return
	var d: Dictionary = rooms[id]
	var w: Dictionary = d.walls[wall_idx]
	w.color = color_idx
	if w.done:
		w.done = false
		w.scan = 0
	w.px = int(w.px) + new_px
	painted_px += new_px
	if by_player:
		paint = maxf(0.0, paint - (new_px + over_px) * liters_per_px())
		paint_changed.emit()
	check_wall(id, wall_idx)
	stats_changed.emit()


func check_wall(id: int, wall_idx: int) -> void:
	if room_state(id) != 1:
		return
	var w: Dictionary = rooms[id].walls[wall_idx]
	if w.done or int(w.color) < 0:
		return
	var need := float(BuildingLayout.walls(id)[wall_idx].paintable) * Balance.COMPLETE_THRESHOLD
	if float(w.px) < need:
		return
	var data: PackedByteArray = w.data
	if float(data.count(int(w.color) + 1)) >= need:
		_complete_wall(id, wall_idx, int(w.color))


func wall_ok(id: int, wall_idx: int) -> bool:
	if room_state(id) == 2:
		return true
	if room_state(id) != 1:
		return false
	var w: Dictionary = rooms[id].walls[wall_idx]
	return w.done and w.get("paid", false) and Orders.accepts(id, wall_idx, int(w.color))


func _complete_wall(id: int, wall_idx: int, col: int) -> void:
	var d: Dictionary = rooms[id]
	var w: Dictionary = d.walls[wall_idx]
	var wd: Dictionary = BuildingLayout.walls(id)[wall_idx]
	var rest: int = int(wd.paintable) - int(w.px)
	if rest > 0:
		painted_px += rest
	w.px = wd.paintable
	w.done = true
	w.color = col
	var full_data: PackedByteArray = w.data
	full_data.fill(col + 1)
	var hp: Rect2i = wd.hole_px
	var pw: int = wd.pw
	for y in range(hp.position.y, hp.end.y):
		var row: int = y * pw
		for x in range(hp.position.x, hp.end.x):
			full_data[row + x] = 255
	w.data = full_data
	if Orders.accepts(id, wall_idx, col):
		if not w.get("paid", false):
			w.paid = true
			var value := wall_value(id, wall_idx)
			earn(value)
			walls_done += 1
			wall_paid.emit(id, wall_idx, value)
	else:
		var o := Orders.get_order(id)
		Sfx.play("deny")
		toast.emit("%s voulait du %s sur ce pan. Pas payé : repasse dessus." % [o.buyer, Balance.palette_name(Orders.wanted(id, wall_idx)).to_lower()], "bad")
		wall_refused.emit(id, wall_idx)
	wall_completed.emit(id, wall_idx)
	mask_dirty.emit(id, wall_idx)
	for i in d.walls.size():
		if not wall_ok(id, i):
			return
	_complete_room(id)


func force_complete_room(id: int, fill_color: int) -> void:
	if room_state(id) == 0:
		var d := room_data(id)
		d.state = 1
		rooms_opened += 1
		_ensure_masks(id)
	if room_state(id) != 1:
		return
	var walls_arr: Array = rooms[id].walls
	for i in walls_arr.size():
		if room_state(id) != 1:
			break
		var w: Dictionary = walls_arr[i]
		var want := Orders.wanted(id, i)
		var c: int = want if want >= 0 else (int(w.color) if int(w.color) >= 0 else fill_color)
		if not (w.done and int(w.color) == c and w.get("paid", false)):
			_complete_wall(id, i, c)


func _complete_room(id: int) -> void:
	var d: Dictionary = rooms[id]
	d.state = 2
	var cols := []
	for w in d.walls:
		cols.append(int(w.color))
		w.data = PackedByteArray()
	d["colors"] = cols
	d.walls = []
	rooms_done += 1
	var bonus := room_value(id) * Balance.ROOM_BONUS_RATIO
	earn(bonus)
	room_completed.emit(id)
	room_state_changed.emit(id)
	toast.emit("Pièce terminée ! Prime : %s" % fmt_money(bonus), "big")
	_set_progress_pixel(id)
	var f := BuildingLayout.room_floor(id)
	if floor_done_count(f) == Balance.ROOMS_PER_FLOOR:
		floors_done += 1
		var fb := 0.0
		for i in Balance.ROOMS_PER_FLOOR:
			fb += room_value(BuildingLayout.room_id(f, i))
		fb *= Balance.FLOOR_BONUS_RATIO
		earn(fb)
		floor_completed.emit(f)
		toast.emit("Étage %d terminé ! Prime d'étage : %s" % [f, fmt_money(fb)], "big")
	stats_changed.emit()


func room_colors(id: int) -> Array:
	var d := room_data(id)
	if d.state == 2:
		return d.get("colors", [0, 0, 0, 0])
	var res := []
	for w in d.walls:
		res.append(int(w.color))
	return res


func _update_apprentices(delta: float) -> void:
	var rate := apprentice_rate_px()
	if rate <= 0.0:
		return
	if _apprentice_room < 0 or room_state(_apprentice_room) != 1:
		_apprentice_room = _find_apprentice_room()
		if _apprentice_room < 0:
			return
	_apprentice_carry += rate * delta
	var budget := int(_apprentice_carry)
	if budget <= 0:
		return
	_apprentice_carry -= budget
	var id := _apprentice_room
	var walls_arr: Array = rooms[id].walls
	for i in walls_arr.size():
		if budget <= 0 or room_state(id) != 1:
			break
		var w: Dictionary = walls_arr[i]
		var want := Orders.wanted(id, i)
		var col: int = want if want >= 0 else (int(w.color) if int(w.color) >= 0 else current_color)
		if w.done and int(w.color) == col:
			continue
		var target := col + 1
		var data: PackedByteArray = w.data
		var scan: int = w.scan
		var n := data.size()
		var fresh := 0
		var over := 0
		while scan < n and budget > 0:
			var v := data[scan]
			if v != target and v != 255:
				if v == 0:
					fresh += 1
				else:
					over += 1
				data[scan] = target
				budget -= 1
			scan += 1
		if scan >= n:
			scan = 0
		w.scan = scan
		w.data = data
		if fresh + over > 0:
			money -= (fresh + over) * liters_per_px() * paint_price()
			money_changed.emit()
			mask_dirty.emit(id, i)
			register_paint(id, i, fresh, over, false, col)
		else:
			w.color = col
			check_wall(id, i)


func _find_apprentice_room() -> int:
	var best := -1
	for id in rooms:
		if int(rooms[id].state) == 1 and id != current_room_id:
			if best < 0 or id < best:
				best = id
	return best


func apprentice_room() -> int:
	return _apprentice_room if apprentice_rate_px() > 0.0 and room_state(_apprentice_room) == 1 else -1


# ---------- facade progress ----------

func _rebuild_progress_image() -> void:
	if progress_image == null:
		return
	progress_image.fill(Color(0, 0, 0, 0))
	for id in Balance.FLOORS * Balance.ROOMS_PER_FLOOR:
		_set_progress_pixel(id, false)
	progress_texture.update(progress_image)


func _set_progress_pixel(id: int, upload := true) -> void:
	var f := BuildingLayout.room_floor(id)
	var col := id % Balance.ROOMS_PER_FLOOR
	var st := room_state(id)
	var c := Color(0, 0, 0, 0.0)
	if st == 2:
		var cols := room_colors(id)
		var ci: int = cols[0] if cols.size() > 0 and cols[0] >= 0 else 0
		c = color(ci)
		c.a = 1.0
	elif st == 1:
		c = Color(1.0, 0.75, 0.45, 0.5)
	elif f <= floors_unlocked:
		c = Color(0.3, 0.3, 0.3, 0.2)
	progress_image.set_pixel(col, f - 1, c)
	if upload:
		progress_texture.update(progress_image)


# ---------- save / load ----------

func has_save() -> bool:
	if not FileAccess.file_exists(save_path):
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	return typeof(parsed) == TYPE_DICTIONARY and int(parsed.get("version", 0)) in [2, 3]


func save_game() -> void:
	if not intro_done or shot_mode:
		return
	var rooms_out := {}
	for id in rooms:
		var d: Dictionary = rooms[id]
		var o := {"state": d.state, "flags": d.flags}
		if d.state == 2:
			o["colors"] = d.get("colors", [])
		else:
			var ws := []
			for w in d.walls:
				var raw: PackedByteArray = w.data
				ws.append({"px": w.px, "color": w.color, "scan": w.scan, "done": w.done, "paid": w.get("paid", false), "size": raw.size(), "data": Marshalls.raw_to_base64(raw.compress(FileAccess.COMPRESSION_DEFLATE))})
			o["walls"] = ws
		rooms_out[str(id)] = o
	var out := {
		"version": 3, "money": money, "keys": keys, "paint": paint, "levels": levels,
		"tools_owned": tools_owned, "tool_levels": tool_levels, "current_tool": current_tool,
		"height_level": height_level, "transport_level": transport_level,
		"current_color": current_color, "bombs": bombs, "bombs_bought": bombs_bought,
		"floors_unlocked": floors_unlocked, "rooms": rooms_out, "rooms_opened": rooms_opened,
		"painted_px": painted_px, "walls_done": walls_done, "rooms_done": rooms_done, "floors_done": floors_done,
		"paintings": paintings, "events": events, "prestige": prestige, "play_time": play_time,
		"intro_done": intro_done, "ending_seen": ending_seen, "player_floor": player_floor,
	}
	var f := FileAccess.open(save_path, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(out))


func load_game() -> bool:
	if not has_save():
		return false
	var f := FileAccess.open(save_path, FileAccess.READ)
	if f == null:
		return false
	var parsed = JSON.parse_string(f.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY or not (int(parsed.get("version", 0)) in [2, 3]):
		return false
	reset_state()
	var s: Dictionary = parsed
	money = float(s.get("money", money))
	keys = int(s.get("keys", 0))
	paint = float(s.get("paint", 0.0))
	var lv: Dictionary = s.get("levels", {})
	for id in lv:
		levels[id] = int(lv[id])
	var to: Array = s.get("tools_owned", [])
	for i in mini(to.size(), tools_owned.size()):
		tools_owned[i] = bool(to[i])
	var tl: Array = s.get("tool_levels", [])
	for i in mini(tl.size(), tool_levels.size()):
		tool_levels[i] = int(tl[i])
	current_tool = int(s.get("current_tool", 0))
	height_level = int(s.get("height_level", 0))
	transport_level = int(s.get("transport_level", 0))
	current_color = clampi(int(s.get("current_color", 1)), 0, Balance.palette_size() - 1)
	var old_masks := int(s.get("version", 0)) < 3
	bombs = int(s.get("bombs", 0))
	bombs_bought = int(s.get("bombs_bought", 0))
	floors_unlocked = int(s.get("floors_unlocked", 1))
	rooms_opened = int(s.get("rooms_opened", 0))
	painted_px = int(s.get("painted_px", 0))
	walls_done = int(s.get("walls_done", 0))
	rooms_done = int(s.get("rooms_done", 0))
	floors_done = int(s.get("floors_done", 0))
	paintings = int(s.get("paintings", 0))
	events = s.get("events", {})
	prestige = int(s.get("prestige", 0))
	play_time = float(s.get("play_time", 0.0))
	intro_done = bool(s.get("intro_done", true))
	ending_seen = bool(s.get("ending_seen", false))
	player_floor = int(s.get("player_floor", 0))
	var rr: Dictionary = s.get("rooms", {})
	for key in rr:
		var o: Dictionary = rr[key]
		var id := int(key)
		var d := {"state": int(o.get("state", 0)), "walls": [], "flags": o.get("flags", {})}
		if d.state == 2:
			var cols := []
			for c in o.get("colors", []):
				cols.append(int(c))
			d["colors"] = cols
		elif d.state == 1:
			for w in o.get("walls", []):
				var comp := Marshalls.base64_to_raw(w.data)
				var raw := comp.decompress(int(w.size), FileAccess.COMPRESSION_DEFLATE)
				var done := bool(w.done)
				var wc := int(w.color)
				if old_masks:
					raw = _migrate_mask(id, d.walls.size(), raw, wc)
				d.walls.append({"px": int(w.px), "color": wc, "scan": int(w.get("scan", 0)), "done": done, "paid": bool(w.get("paid", done)), "data": raw})
		rooms[id] = d
	_rebuild_progress_image()
	return true


func _migrate_mask(id: int, wi: int, raw: PackedByteArray, wc: int) -> PackedByteArray:
	var walls_def := BuildingLayout.walls(id)
	if wi >= walls_def.size():
		return raw
	var wd: Dictionary = walls_def[wi]
	var v := maxi(wc, 0) + 1
	for k in raw.size():
		if raw[k] == 255:
			raw[k] = v
	var hp: Rect2i = wd.hole_px
	var pw: int = wd.pw
	for y in range(hp.position.y, hp.end.y):
		for x in range(hp.position.x, hp.end.x):
			raw[y * pw + x] = 255
	return raw


func delete_save() -> void:
	if has_save():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


func new_game(keep_prestige := false) -> void:
	var p := prestige
	reset_state()
	if keep_prestige:
		prestige = p
		intro_done = true
	game_reset.emit()
	money_changed.emit()
	stats_changed.emit()
	paint_changed.emit()
	tool_changed.emit()


func save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings:
		cf.set_value("settings", k, settings[k])
	cf.save(SETTINGS_PATH)


func load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load(SETTINGS_PATH) == OK:
		for k in settings:
			settings[k] = cf.get_value("settings", k, settings[k])
	apply_settings()


func apply_settings() -> void:
	var buses := {"Master": "master", "Music": "music", "SFX": "sfx"}
	for b in buses:
		var idx := AudioServer.get_bus_index(b)
		if idx >= 0:
			AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(float(settings[buses[b]]), 0.0001)))
	var fs: bool = settings.fullscreen
	var mode := DisplayServer.window_get_mode()
	if fs and mode != DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	elif not fs and mode == DisplayServer.WINDOW_MODE_FULLSCREEN:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)


# ---------- text helpers ----------

static func fmt_int(v: float) -> String:
	var s := str(int(roundf(v)))
	var neg := s.begins_with("-")
	if neg:
		s = s.substr(1)
	var out := ""
	var count := 0
	for i in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count % 3 == 0 and i > 0:
			out = " " + out
	return ("-" if neg else "") + out


static func fmt_num(v: float, decimals: int) -> String:
	if decimals <= 0:
		return fmt_int(v)
	var whole := floorf(absf(v))
	var frac := absf(v) - whole
	var fs := str(int(roundf(frac * pow(10.0, decimals))))
	if fs.length() > decimals:
		whole += 1.0
		fs = "0".repeat(decimals)
	while fs.length() < decimals:
		fs = "0" + fs
	return ("-" if v < 0.0 else "") + fmt_int(whole) + "," + fs


static func fmt_money(v: float) -> String:
	if absf(v) < 100.0:
		return fmt_num(v, 2) + " €"
	return fmt_int(v) + " €"
