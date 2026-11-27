class_name Orders
extends RefCounted

static var _cache := {}


static func get_order(id: int) -> Dictionary:
	if _cache.has(id):
		return _cache[id]
	var o := _make(id)
	_cache[id] = o
	return o


static func _make(id: int) -> Dictionary:
	var f := BuildingLayout.room_floor(id)
	var ri := id % Balance.ROOMS_PER_FLOOR
	if f < 2 or f > Balance.FLOORS:
		return {}
	var anselme := (f >= 80 and f <= 90 and BuildingLayout.hash01(id, 707) < 0.22) or (f == 85 and ri == 1)
	var chance := clampf(0.3 + 0.006 * f, 0.3, 0.8)
	if f == 2 and ri == 0:
		chance = 1.0
	if not anselme and BuildingLayout.hash01(id, 701) >= chance:
		return {}
	var tint_span := clampi(6 + f / 5, 6, Balance.TINTS.size())
	var main := Balance.NUANCIER + int(BuildingLayout.hash01(id, 702) * tint_span) % tint_span
	if anselme:
		main = Balance.ANSELME
	var o := {
		"buyer": Balance.BUYERS[int(BuildingLayout.hash01(id, 703) * Balance.BUYERS.size()) % Balance.BUYERS.size()],
		"main": main,
		"accent": -1,
		"accent_wall": -1,
	}
	if f >= 4 and not anselme and BuildingLayout.hash01(id, 704) < 0.5:
		var walls := BuildingLayout.walls(id)
		var cands := []
		for i in walls.size():
			if walls[i].kind != "corridor" and float(walls[i].w) >= 1.2:
				cands.append(i)
		if cands.size() >= 2:
			o.accent_wall = cands[int(BuildingLayout.hash01(id, 705) * cands.size()) % cands.size()]
			var acc := Balance.NUANCIER + int(BuildingLayout.hash01(id, 706) * Balance.TINTS.size()) % Balance.TINTS.size()
			if acc == main:
				acc = Balance.NUANCIER + (acc - Balance.NUANCIER + 7) % Balance.TINTS.size()
			o.accent = acc
	return o


static func has_order(id: int) -> bool:
	return not get_order(id).is_empty()


static func wanted(id: int, wi: int) -> int:
	var o := get_order(id)
	if o.is_empty():
		return -1
	if wi == int(o.accent_wall):
		return int(o.accent)
	return int(o.main)


static func accepts(id: int, wi: int, color_idx: int) -> bool:
	var w := wanted(id, wi)
	return w < 0 or w == color_idx


static func swatches(id: int) -> Array:
	var o := get_order(id)
	if o.is_empty():
		return []
	var res := [int(o.main)]
	if int(o.accent) >= 0:
		res.append(int(o.accent))
	return res
