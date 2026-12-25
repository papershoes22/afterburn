class_name Town
extends Node3D
## Buildings by the hundred: the city at the bay, and the huts, tents, trucks and sheds around the enemy's bases. All of one kind are drawn
## in one go, nobody thinks for them, and a grid says what stands where. Every one of them can be hit, burn, fall (a tower on to its
## neighbours) and leave a ruin. The houses of the villages, which only the land's shader draws, fall here too.

## hp: what it takes (bombs: Bomb.KINDS; a 105 mm shell is worth 420). boom: how big its own explosion is. pts: score. chain, spread: what
## it does to its neighbours when it blows up. fall: "over" = tips over, "maybe" = towers, half the time. soft: burns easily (0 .. 1).
## dust: the colour of what flies about.
const KINDS := {
	"c_flats": {"title": "APARTMENTS", "hp": 330, "pts": 60, "boom": 16.0, "soft": 0.5, "dust": Color(0.66, 0.61, 0.50)},
	"c_flats2": {"title": "APARTMENTS", "hp": 380, "pts": 70, "boom": 17.0, "soft": 0.5, "dust": Color(0.56, 0.58, 0.60)},
	"c_flats3": {"title": "APARTMENTS", "hp": 460, "pts": 90, "boom": 18.0, "soft": 0.4, "fall": "maybe", "dust": Color(0.60, 0.44, 0.38)},
	"c_row": {"title": "OLD HOUSES", "hp": 170, "pts": 40, "boom": 12.0, "soft": 0.9, "dust": Color(0.58, 0.46, 0.38)},
	"c_house": {"title": "HOUSE", "hp": 90, "pts": 20, "boom": 9.0, "soft": 1.0, "dust": Color(0.64, 0.58, 0.48)},
	"c_house2": {"title": "HOUSE", "hp": 90, "pts": 20, "boom": 9.0, "soft": 1.0, "dust": Color(0.68, 0.68, 0.66)},
	"c_office": {"title": "OFFICES", "hp": 480, "pts": 100, "boom": 20.0, "soft": 0.35, "dust": Color(0.56, 0.58, 0.60)},
	"c_office2": {"title": "OFFICES", "hp": 560, "pts": 120, "boom": 20.0, "soft": 0.35, "fall": "maybe", "dust": Color(0.48, 0.40, 0.32)},
	"c_tower": {"title": "TOWER", "hp": 900, "pts": 300, "boom": 26.0, "soft": 0.2, "fall": "maybe", "dust": Color(0.68, 0.63, 0.52)},
	"c_tower2": {"title": "GLASS TOWER", "hp": 860, "pts": 320, "boom": 26.0, "soft": 0.15, "fall": "maybe", "dust": Color(0.42, 0.54, 0.60)},
	"c_tower3": {"title": "HOTEL", "hp": 760, "pts": 260, "boom": 24.0, "soft": 0.3, "fall": "maybe", "round": true, "dust": Color(0.62, 0.48, 0.42)},
	"c_shops": {"title": "SHOPS", "hp": 180, "pts": 40, "boom": 12.0, "soft": 0.9, "dust": Color(0.66, 0.61, 0.52)},
	"c_garage": {"title": "GARAGE", "hp": 420, "pts": 80, "boom": 18.0, "soft": 0.4, "dust": Color(0.56, 0.55, 0.52)},
	"c_market": {"title": "MARKET HALL", "hp": 420, "pts": 160, "boom": 20.0, "soft": 0.8, "dust": Color(0.50, 0.40, 0.36)},
	"c_church": {"title": "CHURCH", "hp": 420, "pts": 0, "boom": 18.0, "soft": 0.6, "dust": Color(0.60, 0.58, 0.52)},
	"c_hall": {"title": "CITY HALL", "hp": 640, "pts": 260, "boom": 24.0, "soft": 0.4, "dust": Color(0.66, 0.60, 0.48)},
	"c_station": {"title": "STATION", "hp": 620, "pts": 240, "boom": 24.0, "soft": 0.5, "dust": Color(0.50, 0.38, 0.34)},
	"c_store": {"title": "WAREHOUSE", "hp": 240, "pts": 80, "boom": 20.0, "soft": 0.9, "dust": Color(0.50, 0.48, 0.48)},
	"c_factory": {"title": "FACTORY", "hp": 420, "pts": 160, "boom": 24.0, "soft": 0.7, "dust": Color(0.50, 0.38, 0.34)},
	"c_holder": {"title": "GASHOLDER", "hp": 160, "pts": 300, "boom": 54.0, "soft": 0.5, "chain": 420.0, "spread": 105.0, "dust": Color(0.42, 0.46, 0.42)},
	"c_silos": {"title": "SILOS", "hp": 380, "pts": 100, "boom": 22.0, "soft": 0.3, "dust": Color(0.66, 0.62, 0.52)},
	"c_gas": {"title": "GAS STATION", "hp": 60, "pts": 120, "boom": 34.0, "soft": 1.0, "chain": 260.0, "spread": 58.0, "dust": Color(0.6, 0.55, 0.5)},
	"c_crane": {"title": "CRANE", "hp": 110, "pts": 60, "boom": 10.0, "soft": 0.0, "fall": "over", "dust": Color(0.75, 0.55, 0.20)},
	"c_tv": {"title": "TV TOWER", "hp": 700, "pts": 600, "boom": 26.0, "soft": 0.1, "fall": "over", "dust": Color(0.66, 0.64, 0.60)},
	"c_water": {"title": "WATER TOWER", "hp": 140, "pts": 60, "boom": 12.0, "soft": 0.0, "fall": "over", "dust": Color(0.40, 0.52, 0.52)},
	"c_stadium": {"title": "STADIUM", "ours": true, "hp": 2600, "pts": 0, "boom": 40.0, "soft": 0.1, "round": true, "dust": Color(0.6, 0.6, 0.6)},
	"c_bridge": {"title": "BRIDGE", "hp": 620, "pts": 200, "boom": 26.0, "soft": 0.0, "dust": Color(0.54, 0.52, 0.48)},
	"c_trees": {"title": "", "hp": 50, "pts": 0, "boom": 0.0, "soft": 1.0, "dust": Color(0.20, 0.30, 0.14)},
	"c_hut": {"title": "HUT", "hp": 55, "pts": 40, "boom": 9.0, "soft": 1.0, "dust": Color(0.40, 0.36, 0.26)},
	"c_tent": {"title": "TENT", "hp": 24, "pts": 30, "boom": 6.0, "soft": 1.0, "dust": Color(0.42, 0.42, 0.28)},
	"c_drums": {"title": "FUEL DRUMS", "hp": 24, "pts": 80, "boom": 22.0, "soft": 1.0, "chain": 170.0, "spread": 38.0, "dust": Color(0.55, 0.25, 0.18)},
	"c_lorry": {"title": "TRUCK", "hp": 34, "pts": 60, "boom": 12.0, "soft": 0.8, "dust": Color(0.34, 0.36, 0.22)},
	"c_guard": {"title": "WATCHTOWER", "hp": 40, "pts": 60, "boom": 8.0, "soft": 0.8, "fall": "over", "dust": Color(0.42, 0.38, 0.28)},
	"c_tank": {"title": "OIL TANK", "hp": 60, "pts": 120, "boom": 28.0, "soft": 1.0, "chain": 220.0, "spread": 46.0, "dust": Color(0.5, 0.5, 0.5)},
	"c_radar": {"title": "RADAR TRUCK", "hp": 70, "pts": 150, "boom": 14.0, "soft": 0.4, "dust": Color(0.38, 0.40, 0.30)},
	# ---- the desert (tools/towns.py)
	"d_house": {"title": "CLAY HOUSE", "hp": 100, "pts": 25, "boom": 9.0, "soft": 0.4, "dust": Color(0.74, 0.58, 0.40)},
	"d_home": {"title": "HOUSE", "hp": 130, "pts": 30, "boom": 10.0, "soft": 0.4, "dust": Color(0.80, 0.70, 0.54)},
	"d_row": {"title": "OLD HOUSES", "hp": 200, "pts": 50, "boom": 13.0, "soft": 0.4, "dust": Color(0.76, 0.60, 0.42)},
	"d_wind": {"title": "WIND TOWER", "hp": 170, "pts": 50, "boom": 12.0, "soft": 0.4, "dust": Color(0.76, 0.62, 0.44)},
	"d_souk": {"title": "BAZAAR", "hp": 380, "pts": 180, "boom": 20.0, "soft": 0.8, "dust": Color(0.82, 0.72, 0.56)},
	"d_palace": {"title": "PALACE", "hp": 1100, "pts": 500, "boom": 34.0, "soft": 0.3, "dust": Color(0.80, 0.70, 0.54)},
	"d_wall": {"title": "OLD WALL", "hp": 160, "pts": 20, "boom": 9.0, "soft": 0.0, "dust": Color(0.72, 0.56, 0.38)},
	"d_gate": {"title": "TOWN GATE", "hp": 300, "pts": 80, "boom": 14.0, "soft": 0.1, "dust": Color(0.76, 0.60, 0.42)},
	"d_light": {"title": "BEACON", "hp": 260, "pts": 200, "boom": 14.0, "soft": 0.1, "fall": "over", "round": true, "dust": Color(0.82, 0.74, 0.60)},
	"r_column": {"title": "OIL COLUMNS", "hp": 260, "pts": 260, "boom": 34.0, "soft": 0.8, "chain": 260.0, "spread": 60.0, "dust": Color(0.46, 0.44, 0.42)},
	"r_sphere": {"title": "GAS SPHERES", "hp": 190, "pts": 320, "boom": 60.0, "soft": 0.7, "chain": 440.0, "spread": 110.0, "dust": Color(0.70, 0.70, 0.70)},
	"r_tank": {"title": "OIL TANK", "hp": 150, "pts": 200, "boom": 46.0, "soft": 1.0, "chain": 300.0, "spread": 72.0, "dust": Color(0.30, 0.28, 0.27)},
	"r_rack": {"title": "PIPES", "hp": 110, "pts": 80, "boom": 18.0, "soft": 1.0, "chain": 90.0, "spread": 26.0, "dust": Color(0.48, 0.42, 0.38)},
	"r_heater": {"title": "OVENS", "hp": 260, "pts": 160, "boom": 26.0, "soft": 0.7, "chain": 160.0, "spread": 40.0, "dust": Color(0.48, 0.42, 0.38)},
	"r_flare": {"title": "FLARE STACK", "hp": 90, "pts": 160, "boom": 20.0, "soft": 0.3, "fall": "over", "dust": Color(0.55, 0.30, 0.24)},
	"r_derrick": {"title": "OIL DERRICK", "hp": 90, "pts": 140, "boom": 22.0, "soft": 0.8, "fall": "over", "chain": 120.0, "spread": 30.0, "dust": Color(0.42, 0.32, 0.26)},
	"r_pump": {"title": "OIL PUMP", "hp": 40, "pts": 60, "boom": 14.0, "soft": 0.8, "dust": Color(0.42, 0.32, 0.26)},
	# ---- the north
	"n_house": {"title": "TIMBER HOUSE", "hp": 80, "pts": 25, "boom": 9.0, "soft": 1.0, "dust": Color(0.80, 0.78, 0.78)},
	"n_house2": {"title": "TIMBER HOUSE", "hp": 80, "pts": 25, "boom": 9.0, "soft": 1.0, "dust": Color(0.80, 0.80, 0.84)},
	"n_house3": {"title": "TIMBER HOUSE", "hp": 80, "pts": 25, "boom": 9.0, "soft": 1.0, "dust": Color(0.82, 0.80, 0.76)},
	"n_row": {"title": "APARTMENTS", "hp": 330, "pts": 70, "boom": 16.0, "soft": 0.5, "dust": Color(0.78, 0.77, 0.74)},
	"n_block": {"title": "APARTMENTS", "hp": 430, "pts": 90, "boom": 18.0, "soft": 0.4, "fall": "maybe", "dust": Color(0.74, 0.76, 0.78)},
	"n_hall": {"title": "HALL", "hp": 300, "pts": 160, "boom": 26.0, "soft": 0.7, "dust": Color(0.66, 0.70, 0.74)},
	"n_plant": {"title": "HEATING PLANT", "hp": 640, "pts": 320, "boom": 34.0, "soft": 0.6, "chain": 160.0, "spread": 50.0, "dust": Color(0.58, 0.52, 0.50)},
	"n_cabin": {"title": "POLAR STATION", "hp": 110, "pts": 90, "boom": 12.0, "soft": 0.7, "dust": Color(0.84, 0.76, 0.58)},
	"n_mast": {"title": "RADIO MAST", "hp": 150, "pts": 260, "boom": 14.0, "soft": 0.0, "fall": "over", "dust": Color(0.72, 0.50, 0.46)},
	"n_breaker": {"title": "ICEBREAKER", "hp": 900, "pts": 700, "boom": 44.0, "soft": 0.5, "chain": 200.0, "spread": 40.0, "dust": Color(0.52, 0.30, 0.24)},
	# ---- the jungle
	"j_block": {"title": "WORKERS' FLATS", "hp": 380, "pts": 70, "boom": 17.0, "soft": 0.5, "dust": Color(0.54, 0.54, 0.48)},
	"j_flats": {"title": "APARTMENTS", "hp": 460, "pts": 90, "boom": 18.0, "soft": 0.4, "fall": "maybe", "dust": Color(0.52, 0.50, 0.44)},
	"j_shack": {"title": "HUT", "hp": 45, "pts": 20, "boom": 7.0, "soft": 1.0, "dust": Color(0.46, 0.40, 0.34)},
	"j_shacks": {"title": "HUTS", "hp": 80, "pts": 40, "boom": 10.0, "soft": 1.0, "dust": Color(0.46, 0.40, 0.34)},
	"j_smelter": {"title": "SMELTER", "hp": 720, "pts": 360, "boom": 40.0, "soft": 0.7, "chain": 200.0, "spread": 60.0, "dust": Color(0.42, 0.34, 0.30)},
	"j_furnace": {"title": "BLAST FURNACE", "hp": 1200, "pts": 900, "boom": 60.0, "soft": 0.6, "chain": 380.0, "spread": 90.0, "dust": Color(0.42, 0.32, 0.27)},
	"j_stack": {"title": "CHIMNEY", "hp": 280, "pts": 200, "boom": 16.0, "soft": 0.0, "fall": "over", "round": true, "dust": Color(0.52, 0.36, 0.30)},
	"j_belt": {"title": "CONVEYOR", "hp": 130, "pts": 90, "boom": 14.0, "soft": 0.4, "dust": Color(0.48, 0.42, 0.36)},
	"j_heap": {"title": "ORE", "hp": 500, "pts": 20, "boom": 10.0, "soft": 0.0, "dust": Color(0.50, 0.30, 0.20)},
	"j_planes": {"title": "TRANSPORTS", "ours": true, "hp": 2400, "pts": 0, "boom": 50.0, "soft": 0.3, "dust": Color(0.6, 0.6, 0.6)},
}
const CELL := 48.0
const TURNS: Array[float] = [0.0, 1.5708, 3.14159, -1.5708]

static var plan := {}             # data/city.json: how big each kind is, and where the city's buildings stand
static var maps := {}             # the same for the other towns (tools/towns.py)


class Block:
	extends RefCounted
	var kind := ""
	var k: Dictionary
	var at := Vector3.ZERO        # its middle, on the ground
	var yaw := 0.0
	var half := Vector2.ONE       # half its size east and south, turned the way it stands
	var tall := 10.0
	var hp := 100.0
	var full := 100.0
	var row := 0                  # which one of its kind in the picture of all of them
	var seed_of := 0.0
	var fire := 0.0               # seconds it still burns
	var hot := 0.0
	var puff_t := 0.0
	var ours := false             # the shelter: not to be hit


var g: Game
var blocks: Array[Block] = []
var cells := {}                   # Vector2i -> the blocks standing there
var packs := {}                   # part -> [MultiMesh, how many are used]
var burning: Array[Block] = []
var total := 0                    # how many count as buildings, and how many of those are down
var down := 0
var houses_down := 0
var tallest := 0.0
var roofs := 0.0                  # nothing here is higher than this
var line := []
var house_hp := {}
var shelter: Block
var here := {}                    # the plan of the town that stands in this sortie: its streets (ns, ew), its river
var centre := Vector3.ZERO        # ... and its middle
var chain := 0
var chain_t := 0.0


func _init(game: Game) -> void:
	g = game
	if plan.is_empty():
		plan = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))


# ---------------------------------------------------------------- setting it up

## Where everything stands in a town: the city, or one of the three beyond the islands.
static func map_of(which: String) -> Dictionary:
	if which == "city":
		return plan
	if not maps.has(which):
		maps[which] = JSON.parse_string(FileAccess.get_file_as_string("res://data/%s.json" % which))
	return maps[which]


## The whole city, its streets included. (Or another town.)
func raise_city(c: Vector3, which := "city") -> void:
	here = map_of(which)
	centre = c
	var list := []
	for q: Array in here.plots:
		list.append([q[0], q[1], q[2], TURNS[int(q[3])]])
	raise(list, c)
	var tiles: Array = here.get("tiles", [4, 3])
	for i in int(tiles[0]):
		for j in int(tiles[1]):
			var y := Models.make("yard_%s_%d%d" % [which, i, j], 1.0, 0.0, false)
			(y.material_override as ShaderMaterial).set_shader_parameter("ground_k", 1.0)
			(y.material_override as ShaderMaterial).set_shader_parameter("glow", 1.0 if World.DAYS[g.world.day].night > 0.5 else -0.4)
			y.position = c
			add_child(y)
	g.shaded.push_front([c, 700.0 if which == "city" else float((here.half as Array).max()) + 90.0])


## list: [kind, metres east, metres south, turned by]
func raise(list: Array, c: Vector3) -> void:
	var by := {}
	for q: Array in list:
		var b := Block.new()
		b.kind = q[0]
		b.k = KINDS[b.kind]
		b.yaw = q[3]
		var size: Array = plan.kinds[b.kind]
		var quarter := absf(sin(b.yaw)) > 0.7
		b.half = Vector2(size[1], size[0]) if quarter else Vector2(size[0], size[1])
		b.tall = size[2]
		b.at = c + Vector3(q[1], 0, q[2])
		b.at.y = _stand(b)
		b.full = b.k.hp
		b.hp = b.full
		b.seed_of = randf()
		blocks.append(b)
		if b.k.has("ours"):
			shelter = b
			b.ours = true
		elif b.kind != "c_trees":
			total += 1
		roofs = maxf(roofs, b.at.y + b.tall)
		for cell in _cells(b.at, b.half):
			if not cells.has(cell):
				cells[cell] = []
			cells[cell].append(b)
		if not by.has(b.kind):
			by[b.kind] = []
		by[b.kind].append(b)
	for kind: String in by:
		var mm := _pack(kind, by[kind].size())
		_pack("ruin_" + kind, by[kind].size())
		for i in by[kind].size():
			var b: Block = by[kind][i]
			b.row = int(packs[kind][1]) + i
			mm.set_instance_transform(b.row, _stands(b))
			_show(b)
		packs[kind][1] += by[kind].size()
		mm.visible_instance_count = packs[kind][1]


func _stands(b: Block) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, b.yaw), b.at)


## As high as the ground under it: on a slope the lowest corner, so that nothing floats.
func _stand(b: Block) -> float:
	if b.kind == "c_bridge":
		return centre.y
	var y := World.floor_y(b.at.x, b.at.z)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		y = minf(y, World.floor_y(b.at.x + s.x * b.half.x, b.at.z + s.y * b.half.y) + 0.6)
	return y


## All of one part in one picture. (Room for more is made by copying: raise() can be called again.)
func _pack(part: String, more: int) -> MultiMesh:
	if packs.has(part):
		var old: MultiMesh = packs[part][0]
		var keep := []
		for i in old.instance_count:
			keep.append([old.get_instance_transform(i), old.get_instance_custom_data(i)])
		old.instance_count = keep.size() + more
		for i in keep.size():
			old.set_instance_transform(i, keep[i][0])
			old.set_instance_custom_data(i, keep[i][1])
		old.visible_instance_count = packs[part][1]
		return old
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = Models.mesh(part)
	mm.instance_count = more
	mm.visible_instance_count = 0
	var like := Models.make(part, 1.0, 0.0, not part.begins_with("ruin_"))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = like.material_override
	mi.layers = like.layers
	like.free()
	var m := mi.material_override as ShaderMaterial
	if KINDS.get(part, {}).get("round", false):
		m.set_shader_parameter("round_k", 1.0)
	m.set_shader_parameter("heat", 0.30 if not part.begins_with("ruin_") else 0.42)
	m.set_shader_parameter("glow", 1.0 if World.DAYS[g.world.day].night > 0.5 else -0.25)      # nobody burns lamps by day
	if m.next_pass:
		(m.next_pass as ShaderMaterial).set_shader_parameter("reach", 0.75)      # their dark edges only from close up
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	packs[part] = [mm, 0]
	return mm


func _show(b: Block) -> void:
	var burnt := clampf(1.0 - b.hp / b.full, 0.0, 1.0)
	(packs[b.kind][0] as MultiMesh).set_instance_custom_data(b.row, Color(burnt * 0.9, b.seed_of, b.hot, 0.0))


func _cells(at: Vector3, half: Vector2) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for x in range(floori((at.x - half.x) / CELL), floori((at.x + half.x) / CELL) + 1):
		for z in range(floori((at.z - half.y) / CELL), floori((at.z + half.y) / CELL) + 1):
			out.append(Vector2i(x, z))
	return out


# ---------------------------------------------------------------- questions

## Which building a line from a to b runs into first: [block, where], or nothing.
func struck(a: Vector3, b: Vector3) -> Array:
	if minf(a.y, b.y) > roofs or cells.is_empty():
		return []
	var best := []
	var far := INF
	var seen := {}
	var n := maxi(ceili(Vector2(b.x - a.x, b.z - a.z).length() / (CELL * 0.7)), 1)
	for i in n + 1:
		var p := a.lerp(b, float(i) / n)
		var c := Vector2i(floori(p.x / CELL), floori(p.z / CELL))
		if seen.has(c) or not cells.has(c):
			continue
		seen[c] = true
		for q: Block in cells[c]:
			var hit: Variant = AABB(Vector3(q.at.x - q.half.x, q.at.y - 4.0, q.at.z - q.half.y), Vector3(q.half.x * 2.0, q.tall + 4.0, q.half.y * 2.0)).intersects_segment(a, b)
			if hit != null and a.distance_squared_to(hit) < far:
				far = a.distance_squared_to(hit)
				best = [q, hit]
	return best


## The building this place is inside of, or null.
func inside(p: Vector3) -> Block:
	if p.y > roofs:
		return null
	for q: Block in cells.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), []):
		if absf(p.x - q.at.x) < q.half.x and absf(p.z - q.at.z) < q.half.y and p.y < q.at.y + q.tall:
			return q
	return null


## The highest roof within `r` metres of here (0 = nothing stands here): cameras and autopilots stay above it.
func roof_at(x: float, z: float, r := 0.0) -> float:
	var top := 0.0
	for c in _cells(Vector3(x, 0, z), Vector2(r, r)):
		for q: Block in cells.get(c, []):
			if absf(x - q.at.x) < q.half.x + r and absf(z - q.at.z) < q.half.y + r:
				top = maxf(top, q.at.y + q.tall)
	return top


func around(at: Vector3, wide: float) -> Array[Block]:
	var out: Array[Block] = []
	var seen := {}
	for c in _cells(at, Vector2(wide, wide)):
		for q: Block in cells.get(c, []):
			if not seen.has(q):
				seen[q] = true
				if gap(q, at) < wide:
					out.append(q)
	return out


static func gap(q: Block, at: Vector3) -> float:
	return Vector2(maxf(absf(at.x - q.at.x) - q.half.x, 0.0), maxf(absf(at.z - q.at.z) - q.half.y, 0.0)).length()


func share() -> float:
	return float(down) / maxf(total, 1.0)


# ---------------------------------------------------------------- what bombs, shells and robots do to it

## A blast: everything near gets its share. fire: how likely it is to set things alight. Returns how many came down.
func blast(at: Vector3, power: float, wide: float, fire := 0.35, mine := true) -> int:
	var n := 0
	if at.y < roofs + wide:
		for q in around(at, wide):
			var d := gap(q, at)
			if at.y > q.at.y + q.tall + wide:
				continue
			var dmg := power * (1.0 - 0.75 * d / wide) * (1.35 if d < 1.0 else 1.0)
			if dmg < 3.0:
				continue
			if randf() < fire * float(q.k.soft) * minf(dmg / 60.0, 1.0):
				ignite(q, randf_range(18.0, 40.0))
			if hurt(q, dmg, at, mine):
				n += 1
	n += _villages(at, power, wide, mine)
	return n


## True = that was the end of it.
func hurt(q: Block, dmg: float, from: Vector3, mine := true) -> bool:
	if q.hp <= 0.0:
		return false
	if q.ours:
		if mine:
			g.friendly_fire(q, dmg)
		dmg *= 0.35 if mine else 1.0
	q.hp -= dmg
	if q.hp > 0.0:
		_show(q)
		if dmg > 25.0:
			g.fx.debris(Vector3(from.x, clampf(from.y, q.at.y + 2.0, q.at.y + q.tall), from.z), clampi(int(dmg / 16.0), 2, 16), 26.0, 1.6, q.k.dust)
		return false
	_collapse(q, from, mine)
	return true


func ignite(q: Block, secs: float) -> void:
	if q.hp <= 0.0 or q.kind == "c_bridge" or q.ours:
		return
	if q.fire <= 0.0:
		burning.append(q)
	q.fire = maxf(q.fire, secs)


func _collapse(q: Block, from: Vector3, mine: bool) -> void:
	q.hp = 0.0
	burning.erase(q)
	for c in _cells(q.at, q.half):
		(cells[c] as Array).erase(q)
	var wide := q.half.length()
	var mm: MultiMesh = packs[q.kind][0]
	mm.set_instance_transform(q.row, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), q.at + Vector3.DOWN * 500.0))
	var ruin: Array = packs["ruin_" + q.kind]
	(ruin[0] as MultiMesh).set_instance_transform(ruin[1], _stands(q))
	(ruin[0] as MultiMesh).set_instance_custom_data(ruin[1], Color(0.55, q.seed_of, 0.5 * float(q.k.soft), 0.0))
	ruin[1] += 1
	(ruin[0] as MultiMesh).visible_instance_count = ruin[1]
	g.ground.burn(q.at, wide * 1.25, 0.85)
	if q.kind != "c_trees":
		_score(q, mine)
	if q == shelter:
		g.shelter_gone()
	# ---- the noise and the dust
	var boom: float = q.k.boom
	var busy := clampf(1.0 - chain * 0.12, 0.25, 1.0)      # many at once: fewer puffs for each
	chain += 1
	chain_t = 0.6
	if boom > 0.0:
		for i in ceili(clampi(int(wide / 9.0) + 1, 1, 4) * busy):
			var p := q.at + Vector3(randf_range(-0.7, 0.7) * q.half.x, randf_range(0.1, 0.7) * minf(q.tall, 60.0), randf_range(-0.7, 0.7) * q.half.y)
			g.strike._later(i * randf_range(0.05, 0.16), func() -> void:
				g.fx.boom(p, boom * 0.55)
				g.bang(p, 0.7))
	g.fx.debris(q.at + Vector3.UP * minf(q.tall, 50.0) * 0.4, int(clampf(wide * 1.1, 8.0, 46.0) * busy), 30.0 + boom * 0.8, clampf(wide * 0.14, 1.0, 3.4), q.k.dust, Vector3(q.half.x * 1.6, minf(q.tall, 60.0) * 0.8, q.half.y * 1.6))
	if q.k.soft > 0.3 or q.k.has("chain"):
		g.strike.fires.append([q.at + Vector3.UP * 3.0, clampf(wide * 0.16, 2.0, 6.5), randf_range(40.0, 90.0), randf_range(0.2, 0.8)])
	Snd.at("collapse", q.at, g.cam, minf(wide * 0.10, 5.0) - 2.0)
	if q.k.has("chain"):
		g.strike._later(randf_range(0.12, 0.4), func() -> void: g.strike.blast(q.at + Vector3.UP * 3.0, q.k.chain, float(q.k.chain) * 0.3, q.k.spread))
	if q.kind == "c_trees":
		return
	_topple(q, from)


## The building itself, on its way down: it sinks into its own dust, or a tower goes over and lands on whatever stands there.
func _topple(q: Block, from: Vector3) -> void:
	var like := Models.make(q.kind, 1.0, 0.0)
	add_child(like)
	like.transform = _stands(q)
	var m := like.material_override as ShaderMaterial
	m.set_shader_parameter("seed", q.seed_of)
	m.set_shader_parameter("burn", 0.8)
	m.set_shader_parameter("round_k", 1.0 if q.k.get("round", false) else 0.0)
	var wide := q.half.length()
	var how: String = q.k.get("fall", "")
	if how == "maybe":
		how = "over" if randf() < 0.55 else ""
	if how != "over":
		g.strike._tumble(like, randf_range(0.03, 0.10) if q.tall < q.half.x * 2.4 else 0.22, 0.9 + q.tall * 0.026, q.tall * 1.08, wide)
		return
	var away := Vector3(q.at.x - from.x, 0, q.at.z - from.z)
	if away.length() < 2.0:
		away = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	away = away.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
	var secs := 1.7 + q.tall * 0.018
	g.strike._tumble(like, 1.52, secs, 0.0, wide, Vector3.UP.cross(away))
	g.strike._later(secs * 0.94, func() -> void: _lands_on(q, away))


## A tower's length comes down along the street, and on the houses beside it.
func _lands_on(q: Block, way: Vector3) -> void:
	var n := maxi(int(q.tall / 16.0), 2)
	for i in n:
		var p := q.at + way * (q.half.length() + (i + 0.5) * (q.tall - q.half.length()) / n)
		p.y = World.floor_y(p.x, p.z)
		g.fx.dust(p, 30.0)
		g.fx.debris(p + Vector3.UP * 5.0, 9, 26.0, 2.4, q.k.dust, Vector3(16, 6, 16))
		blast(p, 210.0, 24.0, 0.2)
		g.crush(p, 16.0)
		g.ground.burn(p, 13.0, 0.5)
	Snd.at("boom2", q.at + way * q.tall * 0.5, g.cam, 5.0)
	g.shake = maxf(g.shake, clampf(1.0 - q.at.distance_to(g.cam.position) / 900.0, 0.0, 0.7))


func _score(q: Block, mine: bool) -> void:
	if q.ours:
		return
	down += 1
	if not mine:
		return
	g.razed += 1
	g.score += int(q.k.pts)
	g.damage += float(q.k.pts) * 0.06
	g.feed.erase(line)
	g.say_feed("%s DOWN   %d SO FAR" % [q.k.title, g.razed], Pix.GOLD)
	line = g.feed.back()


# ---------------------------------------------------------------- the villages' houses

func _villages(at: Vector3, power: float, wide: float, mine: bool) -> int:
	var low := World.floor_y(at.x, at.z)
	if at.y > low + wide + 10.0 or low < 4.0 or low > 90.0:
		return 0
	var n := 0
	var r := int(wide / 30.0) + 1
	var cx := floori(at.x / 30.0)
	var cz := floori(at.z / 30.0)
	for x in range(cx - r, cx + r + 1):
		for z in range(cz - r, cz + r + 1):
			var h := World.house(x, z)
			if h.is_empty():
				continue
			var d := maxf(Vector2(at.x - h[0].x, at.z - h[0].z).length() - float(h[1]), 0.0)
			if d < wide:
				var c := Vector2i(x, z)
				house_hp[c] = float(house_hp.get(c, 85.0)) - power * (1.0 - 0.75 * d / wide)
				if house_hp[c] <= 0.0:
					n += 1
					_house_falls(c, h[0], mine, n)
	return n


## Flames on the ground eat the villages' houses, too.
func scorch(at: Vector3, power: float, wide: float) -> void:
	_villages(at, power, wide, true)


func _house_falls(c: Vector2i, at: Vector3, mine: bool, nth: int) -> void:
	house_hp.erase(c)
	g.ground.fell(c)
	houses_down += 1
	g.strike._later(0.04 + nth * randf_range(0.03, 0.09), func() -> void:
		g.fx.boom(at + Vector3.UP * 3.0, 7.0)
		g.fx.dust(at, 16.0)
		g.fx.debris(at + Vector3.UP * 3.0, 9, 26.0, 1.4, Color(0.62, 0.42, 0.32), Vector3(10, 5, 10)))
	if nth <= 3:
		g.strike.fires.append([at + Vector3.UP * 1.5, randf_range(1.8, 3.0), randf_range(20.0, 50.0), 0.4])
	if mine:
		g.razed += 1
		g.score += 10
		g.damage += 0.4
		g.feed.erase(line)
		g.say_feed("HOUSE DOWN   %d SO FAR" % g.razed, Pix.GOLD)
		line = g.feed.back()


## A shell or a bullet comes down here: is there a house in the way?
func hit_house(p: Vector3, dmg: float) -> bool:
	if p.y > 80.0 or p.y > World.floor_y(p.x, p.z) + 9.0 or World.roof_y(p.x, p.z) < p.y or World.roof_y(p.x, p.z) < World.floor_y(p.x, p.z) + 3.0:
		return false
	var c := Vector2i(floori(p.x / 30.0), floori(p.z / 30.0))
	var h := World.house(c.x, c.y)
	if h.is_empty():
		return false
	house_hp[c] = float(house_hp.get(c, 85.0)) - dmg
	if house_hp[c] <= 0.0:
		_house_falls(c, h[0], true, 1)
	return true


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	chain_t -= dt
	if chain_t <= 0.0:
		chain = 0
	var shown := 0
	for q: Block in burning.duplicate():
		q.fire -= dt
		if q.fire <= 0.0 or q.hp <= 0.0:
			q.hot = 0.0
			burning.erase(q)
			if q.hp > 0.0:
				_show(q)
			continue
		q.puff_t -= dt
		if q.puff_t > 0.0:
			continue
		q.puff_t = randf_range(0.30, 0.55)
		q.hot = move_toward(q.hot, 1.0, 0.12)
		if hurt(q, q.full * 0.011 * float(q.k.soft), q.at, true):
			continue
		if randf() < 0.022 * float(q.k.soft):         # it jumps across the street
			for o in around(q.at, q.half.length() + 26.0):
				if o.fire <= 0.0 and randf() < 0.30 * float(o.k.soft):
					ignite(o, randf_range(16.0, 34.0))
					break
		if shown < 14 and q.at.distance_squared_to(g.cam.position) < 9.0e6:
			shown += 1
			var top := q.at + Vector3(randf_range(-0.8, 0.8) * q.half.x, q.tall * randf_range(0.5, 1.0), randf_range(-0.8, 0.8) * q.half.y)
			g.fx.burn(top, clampf(q.half.length() * 0.16, 2.0, 5.0))
			if shown < 9 and q.half.length() > 9.0 and randf() < 0.5:
				g.fx.column(top, clampf(q.half.length() * 0.13, 2.0, 4.4))
			if randf() < 0.25:
				g.fx.light(top, 60.0 + q.half.length() * 1.6, 1.4, true)
