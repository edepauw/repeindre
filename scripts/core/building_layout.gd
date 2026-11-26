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
	var grow := pow(t, 0.7)
	var res := []
	for row in 2:
		var avail := X_MAX - X_MIN
		var base_w := lerpf(3.6, 9.0, grow)
		var w1 := base_w * lerpf(0.9, 1.12, hash01(f, row * 10 + 1))
		var w2 := base_w * lerpf(0.9, 1.12, hash01(f, row * 10 + 2))
		if w1 + w2 + 0.3 > avail:
			var k := (avail - 0.3) / (w1 + w2)
			w1 *= k
			w2 *= k
		var max_d := 4.35 if row == 0 else 4.5
		var d := minf(lerpf(3.0, max_d, grow) * lerpf(0.94, 1.0, hash01(f, row * 10 + 3)), max_d)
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
			r["features"] = _features(f, idx, r, t)
			res.append(r)
	_rooms_cache[f] = res
	return res


static func _features(f: int, idx: int, r: Dictionary, t: float) -> Array:
	var res := []
	var x0: float = r.x0
	var x1: float = r.x1
	var z0: float = r.z0
	var z1: float = r.z1
	var w := x1 - x0
	var d := z1 - z0
	var front: bool = r.front
	var ext_z := z1 if front else z0
	var cor_z := z0 if front else z1
	var door_x: float = r.door_x
	var door_zone := Rect2(door_x - 0.9, (cor_z if front else cor_z - 1.4), 1.8, 1.4)
	var wanted := 1 + int(t * 2.6 + hash01(f, idx + 70) * 1.4)
	if f == 1 and idx == 0:
		wanted = 1
	wanted = clampi(wanted, 1, 4)
	var tries := 0
	while res.size() < wanted and tries < 40:
		tries += 1
		var s := f * 131 + idx * 17 + tries * 7
		var kind := hash01(s, 1)
		var h2 := hash01(s, 2)
		var h3 := hash01(s, 3)
		var h4 := hash01(s, 4)
		var rect := Rect2()
		if kind < 0.3:
			var sw := lerpf(0.8, 1.4, h2)
			var sd := lerpf(0.3, 0.55, h3)
			if d < sw + 1.0:
				continue
			var zc := lerpf(z0 + sw * 0.5 + 0.5, z1 - sw * 0.5 - 0.5, hash01(s, 5))
			rect = Rect2(x0 if h4 < 0.5 else x1 - sd, zc - sw * 0.5, sd, sw)
		elif kind < 0.55:
			var ln := lerpf(0.9, minf(1.8, d * 0.45), h2)
			if w < 2.6:
				continue
			var xc := lerpf(x0 + 1.1, x1 - 1.1, h3)
			rect = Rect2(xc - 0.06, (ext_z - ln) if front else ext_z, 0.12, ln)
		elif kind < 0.8:
			if w < 3.2 or d < 2.8:
				continue
			var cw := w * lerpf(0.22, 0.36, h2)
			var cd := d * lerpf(0.25, 0.4, h3)
			rect = Rect2(x0 if h4 < 0.5 else x1 - cw, (z1 - cd) if front else z0, cw, cd)
		else:
			if w < 3.4 or d < 3.0:
				continue
			var ps := 0.36
			rect = Rect2(lerpf(x0 + 1.1, x1 - 1.1 - ps, h2), lerpf(z0 + 1.0, z1 - 1.0 - ps, h3), ps, ps)
		if rect.intersects(door_zone):
			continue
		var ok := true
		for o: Rect2 in res:
			if rect.grow(0.6).intersects(o):
				ok = false
				break
		if ok:
			res.append(rect)
	return res


static func wall_index(id: int, kind: String) -> int:
	var ws := walls(id)
	var best := -1
	for i in ws.size():
		if ws[i].kind == kind and (best < 0 or ws[i].w > ws[best].w):
			best = i
	return best


static func side_walls_by_length(id: int) -> Array:
	var ws := walls(id)
	var idx := []
	for i in ws.size():
		var hole: Rect2 = ws[i].hole
		if ws[i].kind == "side" and hole.size.x <= 0.0:
			idx.append(i)
	idx.sort_custom(func(a: int, b: int) -> bool: return ws[a].w > ws[b].w)
	return idx


static func point_free(id: int, p: Vector2, margin: float) -> bool:
	var r := room(id)
	if p.x < r.x0 + margin or p.x > r.x1 - margin or p.y < r.z0 + margin or p.y > r.z1 - margin:
		return false
	for fr: Rect2 in r.features:
		if fr.grow(margin).has_point(p):
			return false
	return true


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
	var front: bool = r.front
	var cor_z := z0 if front else z1
	var ext_z := z1 if front else z0
	var xs := [x0, x1]
	var zs := [z0, z1]
	for fr: Rect2 in r.features:
		xs.append_array([fr.position.x, fr.end.x])
		zs.append_array([fr.position.y, fr.end.y])
	xs = _uniq(xs)
	zs = _uniq(zs)
	var nx := xs.size() - 1
	var nz := zs.size() - 1
	var inside := []
	for i in nx:
		var col := []
		for j in nz:
			var c := Vector2((xs[i] + xs[i + 1]) * 0.5, (zs[j] + zs[j + 1]) * 0.5)
			var ins := true
			for fr: Rect2 in r.features:
				if fr.has_point(c):
					ins = false
					break
			col.append(ins)
		inside.append(col)
	var lines := {}
	for i in nx:
		for j in nz:
			if not inside[i][j]:
				continue
			if i == 0 or not inside[i - 1][j]:
				_add_seg(lines, "x", xs[i], 1, zs[j], zs[j + 1])
			if i == nx - 1 or not inside[i + 1][j]:
				_add_seg(lines, "x", xs[i + 1], -1, zs[j], zs[j + 1])
			if j == 0 or not inside[i][j - 1]:
				_add_seg(lines, "z", zs[j], 1, xs[i], xs[i + 1])
			if j == nz - 1 or not inside[i][j + 1]:
				_add_seg(lines, "z", zs[j + 1], -1, xs[i], xs[i + 1])
	var res := []
	for key in lines:
		var info := String(key).split("|")
		var axis: String = info[0]
		var c := float(info[1])
		var sgn := int(info[2])
		var segs: Array = lines[key]
		segs.sort_custom(func(a: Vector2, b: Vector2) -> bool: return a.x < b.x)
		var merged := []
		for s: Vector2 in segs:
			if merged.size() > 0 and absf(merged[-1].y - s.x) < 0.001:
				merged[-1] = Vector2(merged[-1].x, s.y)
			else:
				merged.append(s)
		for m: Vector2 in merged:
			var wd := {"h": h, "w": m.y - m.x, "hole": Rect2(), "kind": "side"}
			if axis == "x":
				if sgn > 0:
					wd["origin"] = Vector3(c, y, m.y)
					wd["u"] = Vector3(0, 0, -1)
					wd["normal"] = Vector3(1, 0, 0)
				else:
					wd["origin"] = Vector3(c, y, m.x)
					wd["u"] = Vector3(0, 0, 1)
					wd["normal"] = Vector3(-1, 0, 0)
			else:
				if sgn > 0:
					wd["origin"] = Vector3(m.x, y, c)
					wd["u"] = Vector3(1, 0, 0)
					wd["normal"] = Vector3(0, 0, 1)
				else:
					wd["origin"] = Vector3(m.y, y, c)
					wd["u"] = Vector3(-1, 0, 0)
					wd["normal"] = Vector3(0, 0, -1)
				var into_room := (sgn > 0) == front
				if absf(c - cor_z) < 0.001 and into_room and m.x < r.door_x - 0.5 and m.y > r.door_x + 0.5:
					wd["kind"] = "corridor"
				elif absf(c - ext_z) < 0.001 and (sgn > 0) != front:
					wd["kind"] = "exterior"
			res.append(wd)
	res.sort_custom(BuildingLayout._wall_order)
	for wd in res:
		if wd.kind == "corridor":
			var o: Vector3 = wd.origin
			var u: Vector3 = wd.u
			var door_u: float = (r.door_x - o.x) * u.x
			wd["hole"] = Rect2(door_u - DOOR_W * 0.5, 0.0, DOOR_W, DOOR_H)
	var best_ext := -1
	for i in res.size():
		if res[i].kind == "exterior" and (best_ext < 0 or res[i].w > res[best_ext].w):
			best_ext = i
	if best_ext >= 0 and res[best_ext].w >= 1.3:
		var ew: Dictionary = res[best_ext]
		var ww := minf(1.5, ew.w * 0.45)
		var wh := minf(1.45, h - 1.05)
		ew["hole"] = Rect2(ew.w * 0.5 - ww * 0.5, 0.9, ww, wh)
		ew["window"] = true
	for wd in res:
		wd["pw"] = int(ceil(wd.w * 100.0 / Balance.PX_CM))
		wd["ph"] = int(ceil(wd.h * 100.0 / Balance.PX_CM))
		wd["hole_px"] = hole_px_rect(wd)
		var hp: Rect2i = wd.hole_px
		wd["paintable"] = wd.pw * wd.ph - hp.size.x * hp.size.y
	_walls_cache[id] = res
	return res


static func _uniq(a: Array) -> Array:
	a.sort()
	var out := []
	for v in a:
		if out.is_empty() or absf(v - out[-1]) > 0.001:
			out.append(v)
	return out


static func _add_seg(lines: Dictionary, axis: String, c: float, sgn: int, a: float, b: float) -> void:
	var key := "%s|%.4f|%d" % [axis, c, sgn]
	if not lines.has(key):
		lines[key] = []
	lines[key].append(Vector2(a, b))


static func _wall_order(a: Dictionary, b: Dictionary) -> bool:
	var rank := {"corridor": 0, "exterior": 1, "side": 2}
	if rank[a.kind] != rank[b.kind]:
		return rank[a.kind] < rank[b.kind]
	if absf(a.w - b.w) > 0.001:
		return a.w > b.w
	var ka: Vector3 = a.origin
	var kb: Vector3 = b.origin
	return ka.x + ka.z * 100.0 < kb.x + kb.z * 100.0


static var _total_walls := -1


static func building_total_walls() -> int:
	if _total_walls >= 0:
		return _total_walls
	var total := 0
	for id in Balance.FLOORS * Balance.ROOMS_PER_FLOOR:
		total += walls(id).size()
	_total_walls = total
	return total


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
