class_name BuildingLayout
extends RefCounted

const ROOM_NAMES := ["Cuisine", "Chambre", "Salon", "Salle de bain", "Bureau", "Salle à manger", "Chambre d'enfant", "Débarras", "Atelier", "Bibliothèque", "Buanderie", "Petit salon"]
const SURPRISES := ["chat", "piano", "coffre", "tableau", "noir", "pigeons"]
const LETTERS := ["A", "B", "C", "D"]
const CORRIDOR_Z0 := -7.15
const CORRIDOR_Z1 := -4.85
const X_MIN := -9.85
const X_MAX := 9.85
const DOOR_W := 0.95
const DOOR_H := 2.1
const WALL_GAP := 0.15
const ELEVATOR_Z := -6.0

static var _rooms_cache := {}
static var _walls_cache := {}
static var _total_px_cache := {}
static var _building_total := -1


static func ceiling_height(f: int) -> float:
	if f <= 0:
		return 3.6
	if f <= 30:
		return 2.6
	if f <= 70:
		return 3.0
	return 3.5


static func floor_y(f: int) -> float:
	return f * Balance.FLOOR_SPACING


static func hash01(a: int, b: int) -> float:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ 0x5bd1e995
	h = (h ^ (h >> 13)) * 1274126177
	h = h ^ (h >> 16)
	return float(h & 0xFFFF) / 65535.0


static func room_id(f: int, index: int) -> int:
	return (f - 1) * Balance.ROOMS_PER_FLOOR + index


static func room_floor(id: int) -> int:
	return id / Balance.ROOMS_PER_FLOOR + 1


static func room(id: int) -> Dictionary:
	return rooms(room_floor(id))[id % Balance.ROOMS_PER_FLOOR]


static func rooms(f: int) -> Array:
	if _rooms_cache.has(f):
		return _rooms_cache[f]
	var t := clampf(float(f - 1) / 99.0, 0.0, 1.0)
	var grow := pow(t, 0.75)
	var res := []
	for row in 2:
		var avail := X_MAX - X_MIN
		var base_w := lerpf(2.4, 8.6, grow)
		var w1 := base_w * lerpf(0.86, 1.14, hash01(f, row * 10 + 1))
		var w2 := base_w * lerpf(0.86, 1.14, hash01(f, row * 10 + 2))
		if w1 + w2 + 0.3 > avail:
			var k := (avail - 0.3) / (w1 + w2)
			w1 *= k
			w2 *= k
		var d := minf(lerpf(2.3, 4.5, grow) * lerpf(0.9, 1.0, hash01(f, row * 10 + 3)), 4.5)
		var xs := [X_MIN, X_MIN + w1 + 0.3]
		var ws := [w1, w2]
		for i in 2:
			var idx := row * 2 + i
			var r := {}
			r["floor"] = f
			r["index"] = idx
			r["id"] = room_id(f, idx)
			r["front"] = row == 0
			r["x0"] = xs[i]
			r["x1"] = xs[i] + ws[i]
			if row == 0:
				r["z0"] = CORRIDOR_Z1 + WALL_GAP
				r["z1"] = CORRIDOR_Z1 + WALL_GAP + d
			else:
				r["z1"] = CORRIDOR_Z0 - WALL_GAP
				r["z0"] = CORRIDOR_Z0 - WALL_GAP - d
			r["h"] = ceiling_height(f)
			var w: float = ws[i]
			r["door_x"] = xs[i] + 0.75 + hash01(f, idx + 30) * maxf(w - 1.5, 0.0)
			r["name"] = ROOM_NAMES[int(hash01(f, idx + 40) * ROOM_NAMES.size()) % ROOM_NAMES.size()]
			r["label"] = "Apt %d%s" % [f, LETTERS[idx]]
			r["surprise"] = _pick_surprise(f, idx)
			res.append(r)
	_rooms_cache[f] = res
	return res


static func _pick_surprise(f: int, idx: int) -> String:
	if f == 1:
		return ["", "coffre", "chat", ""][idx]
	if f == 2 and idx == 3:
		return "tableau"
	if hash01(f, idx + 50) < 0.3:
		return SURPRISES[int(hash01(f, idx + 60) * SURPRISES.size()) % SURPRISES.size()]
	return ""


static func walls(id: int) -> Array:
	if _walls_cache.has(id):
		return _walls_cache[id]
	var r := room(id)
	var y := floor_y(r.floor)
	var h: float = r.h
	var x0: float = r.x0
	var x1: float = r.x1
	var z0: float = r.z0
	var z1: float = r.z1
	var res := []
	res.append({"origin": Vector3(x0, y, z0), "u": Vector3(1, 0, 0), "normal": Vector3(0, 0, 1), "w": x1 - x0, "h": h})
	res.append({"origin": Vector3(x1, y, z1), "u": Vector3(-1, 0, 0), "normal": Vector3(0, 0, -1), "w": x1 - x0, "h": h})
	res.append({"origin": Vector3(x0, y, z1), "u": Vector3(0, 0, -1), "normal": Vector3(1, 0, 0), "w": z1 - z0, "h": h})
	res.append({"origin": Vector3(x1, y, z0), "u": Vector3(0, 0, 1), "normal": Vector3(-1, 0, 0), "w": z1 - z0, "h": h})
	var corridor_idx := 0 if r.front else 1
	var exterior_idx := 1 if r.front else 0
	for i in 4:
		res[i]["hole"] = Rect2()
		res[i]["kind"] = "side"
	var cw: Dictionary = res[corridor_idx]
	var door_u: float = (r.door_x - x0) if r.front else (x1 - r.door_x)
	cw["hole"] = Rect2(door_u - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H)
	cw["kind"] = "corridor"
	var ew: Dictionary = res[exterior_idx]
	var ww := minf(1.5, ew.w * 0.45)
	var wh := minf(1.45, h - 1.05)
	ew["hole"] = Rect2(ew.w * 0.5 - ww * 0.5, 0.9, ww, wh)
	ew["kind"] = "exterior"
	for wd in res:
		wd["pw"] = int(ceil(wd.w * 100.0 / Balance.PX_CM))
		wd["ph"] = int(ceil(wd.h * 100.0 / Balance.PX_CM))
		wd["hole_px"] = hole_px_rect(wd)
		var hp: Rect2i = wd.hole_px
		wd["paintable"] = wd.pw * wd.ph - hp.size.x * hp.size.y
	_walls_cache[id] = res
	return res


static func hole_px_rect(wd: Dictionary) -> Rect2i:
	var hole: Rect2 = wd.hole
	if hole.size.x <= 0.0:
		return Rect2i()
	var s := Balance.PX_CM / 100.0
	var ix0 := int(ceil(hole.position.x / s - 0.5))
	var ix1 := int(floor(hole.end.x / s - 0.5))
	var iy0 := int(ceil(hole.position.y / s - 0.5))
	var iy1 := int(floor(hole.end.y / s - 0.5))
	ix0 = clampi(ix0, 0, wd.pw - 1)
	ix1 = clampi(ix1, 0, wd.pw - 1)
	iy0 = clampi(iy0, 0, wd.ph - 1)
	iy1 = clampi(iy1, 0, wd.ph - 1)
	return Rect2i(ix0, iy0, ix1 - ix0 + 1, iy1 - iy0 + 1)


static func room_total_px(id: int) -> int:
	if _total_px_cache.has(id):
		return _total_px_cache[id]
	var total := 0
	for wd in walls(id):
		total += wd.paintable
	_total_px_cache[id] = total
	return total


static func building_total_px() -> int:
	if _building_total >= 0:
		return _building_total
	var total := 0
	for id in Balance.FLOORS * Balance.ROOMS_PER_FLOOR:
		total += room_total_px(id)
	_building_total = total
	return total
