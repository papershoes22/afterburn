class_name Bases
## The enemy's bases: what stands where. [what, metres east, metres south, turned by (radians, to the left)]. The ground they stand on, with
## its roads and fences, is a model of its own (yard_... in tools/buildings.py) laid out in the same numbers.

const EAST := -1.5708
const WEST := 1.5708

const DEPOT := [["tank", -150, -90], ["tank", -88, -96], ["tank", 88, -84], ["tank", 150, -90], ["tank", -150, 66], ["tank", -88, 60], ["tank", 92, 72], ["tank", 154, 66],
	["shed", -34, -52, 1.57], ["pump", 36, -30], ["store", -30, 152, 1.57], ["barracks", 90, 146], ["barracks", 118, 146],
	["flak", -190, -180], ["flak", 190, -176], ["flak", -96, 176]]

const WORKS := [["works", 0, 0], ["bunker", -150, 150, 0.4], ["bunker", 158, 130, -0.5], ["bunker", 10, -168], ["store", -150, -70], ["pump", -150, 0, 1.57], ["barracks", 160, -84], ["barracks", 190, -84],
	["tank", 150, -160], ["flak", -200, -110], ["flak", 200, -150], ["flak", -90, 200], ["flak", 110, 200], ["sam", -196, 20], ["sam", 190, 14]]

const AIRBASE := [["runway", 0, -344], ["runway", 0, -172], ["runway", 0, 0], ["runway", 0, 172], ["runway", 0, 344],
	["parked", 108, -290, WEST], ["parked", 108, -215, WEST], ["parked", 108, -140, WEST], ["parked", 108, -40, WEST], ["parked", 108, 35, WEST], ["parked", 108, 110, WEST], ["parked", 108, 215, WEST],
	["shed", -100, -190, EAST], ["shed", -100, -20, EAST], ["shed", -100, 150, EAST], ["tower", -96, 66, EAST], ["barracks", -106, -112], ["barracks", -78, -112],
	["flak", 130, -390], ["flak", -120, -360], ["flak", 134, 330], ["flak", -124, 350]]

const AIRSTRIP := [["runway", 0, -344], ["runway", 0, -172], ["runway", 0, 0], ["runway", 0, 172], ["runway", 0, 344],
	["tower", 112, 0, WEST], ["jet", 104, -108, WEST], ["jet", 104, -80, WEST], ["jet", 104, -52, WEST], ["jet", 104, 52, WEST], ["jet", 104, 80, WEST], ["jet", 104, 108, WEST],
	["shed", 118, -180, WEST], ["shed", 118, 180, WEST], ["barracks", -112, -90], ["barracks", -84, -90], ["barracks", -112, -20], ["store", -98, 60],
	["tank", -110, 130], ["tank", -110, 170], ["pump", -76, 150, 1.57], ["flak", -92, -300], ["flak", 104, -390], ["flak", 104, 390], ["flak", -92, 320], ["flak", -120, -190]]

const HARBOR := [["pens", 2, -130], ["dock", 64, 0], ["dock", 64, 151], ["crane", 22, -30], ["crane", 22, 62], ["crane", 22, 152],
	["store", -52, -18], ["store", -52, 56], ["store", -52, 130], ["tank", -132, -180], ["tank", -132, -138], ["tank", -132, -96], ["barracks", -122, 0], ["barracks", -122, 60], ["pump", -66, -180, 1.57],
	["flak", -132, -34], ["flak", 14, 212], ["flak", -60, -110], ["flak", -136, 196], ["sam", -128, 128]]

const POWER := [["turbines", 0, -20], ["cooler", -104, -118], ["cooler", -104, -58], ["cooler", -50, -130], ["grid", 108, -96, 1.57], ["store", -96, 34, 1.57], ["pump", -150, -10], ["barracks", 100, 120], ["barracks", 130, 120],
	["tank", 0, 130], ["tank", -40, 130], ["flak", -190, -190], ["flak", 186, -110], ["flak", 180, 180], ["flak", -160, 150], ["sam", -190, 30], ["sam", 190, 30]]

const COMMAND := [["hq", 0, -10], ["radome", -122, -96], ["radome", 126, -104], ["mast", 0, -156], ["barracks", -136, 20], ["barracks", -108, 20], ["barracks", -136, 90], ["barracks", -108, 90], ["bunker", -44, 190], ["bunker", 44, 190],
	["ammo", 126, -28, WEST], ["store", 126, 60], ["flak", -190, -170], ["flak", 190, -170], ["flak", -196, 100], ["flak", 196, 100], ["flak", 0, 206], ["sam", -190, -40], ["sam", 190, -20]]

const ROCKETS := [["rocket", -112, -70], ["rocket", 0, -136], ["rocket", 112, -70], ["bunker", -44, 14], ["store", -110, 130, 1.57], ["store", -40, 136, 1.57], ["tank", 112, 150], ["tank", 60, 2], ["pump", 160, 14], ["barracks", 176, 120],
	["flak", -190, -150], ["flak", 190, -150], ["flak", -60, -190], ["flak", 70, -196], ["flak", -190, 160], ["sam", -196, 10], ["sam", 192, -40]]

const ARSENAL := [["ammo", -132, -122], ["ammo", -44, -122], ["ammo", 44, -122], ["ammo", 132, -122], ["ammo", -132, -42], ["ammo", -44, -42], ["ammo", 44, -42], ["ammo", 132, -42], ["ammo", -132, 36], ["ammo", -44, 36], ["ammo", 44, 36], ["ammo", 132, 36],
	["store", -120, 146, 1.57], ["store", -46, 146, 1.57], ["barracks", 150, 146], ["tower", 26, 140], ["flak", -204, -190], ["flak", 204, -190], ["flak", -204, 120], ["flak", 204, 120], ["flak", 0, -196], ["sam", -200, -40], ["sam", 206, -40]]


## What has grown up around a base since it was built: camps, truck parks, fuel dumps, workers' houses. For town.gd: [kind, metres east,
## metres south, turned by]. Always the same for the same base. targets: what stands on it, so that nothing lands on top of that.
static func around(name_of: String, c: Vector3, targets: Array) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash(name_of)
	var strip := name_of in ["airbase", "airstrip"]
	var half := Vector2(168, 470) if strip else Vector2(236, 236)
	var out := []
	var taken := []                                   # [middle, half its size]
	for q: Array in targets:
		taken.append([Vector2(q[1], q[2]), 40.0])
	var kinds := ["huts", "tents", "trucks", "dump", "houses", "sheds", "huts", "tents", "trucks", "radars", "tanks"]
	for n in 1500:
		if taken.size() - targets.size() >= 30:
			break
		var what: String = kinds[(taken.size() - targets.size()) % kinds.size()]
		var way := r.randf() * TAU
		var out_to := 38.0 + r.randf() * (150.0 + n * 0.28)      # near the fence first, then further and further out
		var p := Vector2(cos(way) * (half.x + out_to), sin(way) * (half.y + out_to))
		if absf(p.x) < half.x + 34 and absf(p.y) < half.y + 34:
			continue
		var size: float = {"huts": 34.0, "tents": 32.0, "trucks": 24.0, "dump": 24.0, "houses": 40.0, "sheds": 34.0, "radars": 12.0, "tanks": 22.0}[what]
		if not _good_ground(c.x + p.x, c.z + p.y, size):
			continue
		var free := true
		for t: Array in taken:
			free = free and (t[0] as Vector2).distance_to(p) > float(t[1]) + size
		if not free:
			continue
		taken.append([p, size])
		var turned := r.randf() < 0.5
		match what:
			"huts": _rows(out, r, "c_hut", p, 3, 3, Vector2(17, 15), turned)
			"tents": _rows(out, r, "c_tent", p, 3, 3, Vector2(18, 13), turned)
			"trucks": _rows(out, r, "c_lorry", p, 5, 2, Vector2(6, 15), turned)
			"dump": _rows(out, r, "c_drums", p, 2, 2, Vector2(17, 15), turned)
			"houses": _rows(out, r, "c_house" if r.randf() < 0.5 else "c_house2", p, 3, 2, Vector2(24, 26), turned)
			"sheds": out.append_array([["c_store", p.x, p.y, EAST if turned else 0.0], ["c_guard", p.x + 30, p.y, 0.0]])
			"radars": out.append(["c_radar", p.x, p.y, 0.0])
			"tanks": _rows(out, r, "c_tank", p, 2, 2, Vector2(16, 16), false)
	return out


static func _rows(out: Array, r: RandomNumberGenerator, kind: String, mid: Vector2, n: int, m: int, gap: Vector2, turned: bool) -> void:
	for i in n:
		for j in m:
			if r.randf() < 0.08:
				continue
			var q := Vector2((i - (n - 1) * 0.5) * gap.x, (j - (m - 1) * 0.5) * gap.y)
			if turned:
				q = Vector2(q.y, q.x)
			out.append([kind, mid.x + q.x, mid.y + q.y, EAST if turned else 0.0])


## Dry, nearly flat, no forest, no village.
static func _good_ground(x: float, z: float, size: float) -> bool:
	var low := 1e9
	var high := -1e9
	for i in 9:
		var qx := x + (i % 3 - 1) * size * 0.8
		var qz := z + (i / 3 - 1) * size * 0.8
		var y := World.land(qx, qz)
		low = minf(low, y)
		high = maxf(high, y)
		if World.solid_y(qx, qz) > maxf(y, 0.0) + 1.0 or World.village(qx, qz):
			return false
	return low > 5.0 and high - low < size * 0.24
