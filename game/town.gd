class_name Town
extends Node3D
## Buildings by the hundred: the city at the bay, and the huts, tents, trucks and sheds around the enemy's bases. All of one kind are drawn
## in one go, nobody thinks for them, and a grid says what stands where. Every one of them can be hit, burn, fall (a tower on to its
## neighbours) and leave a ruin. The houses of the villages, which only the land's shader draws, fall here too.
## A building breaks where it is hit, room by room (rooms.gd): holes stay, whatever has lost its hold comes down, a tower can lose its top
## and stand on. What bullets do to it stays skin-deep: SMALL never takes a room away.

## hp: what it takes (bombs: Bomb.KINDS; a 105 mm shell is worth 420). boom: how big its own explosion is. pts: score. chain, spread: what
## it does to its neighbours when it blows up. fall: "over" = tips over, "maybe" = towers, half the time. soft: burns easily (0 .. 1).
## dust: the colour of what flies about. thing: not a building: bullets can destroy it.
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
	"c_stadium": {"title": "STADIUM", "ours": true, "hp": 2600, "pts": 500, "boom": 40.0, "soft": 0.1, "round": true, "dust": Color(0.6, 0.6, 0.6)},
	"c_bridge": {"title": "BRIDGE", "hp": 620, "pts": 200, "boom": 26.0, "soft": 0.0, "dust": Color(0.54, 0.52, 0.48)},
	"c_trees": {"title": "", "thing": true, "hp": 50, "pts": 0, "boom": 0.0, "soft": 1.0, "dust": Color(0.20, 0.30, 0.14)},
	"c_hut": {"title": "HUT", "hp": 55, "pts": 40, "boom": 9.0, "soft": 1.0, "dust": Color(0.40, 0.36, 0.26)},
	"c_tent": {"title": "TENT", "thing": true, "hp": 24, "pts": 30, "boom": 6.0, "soft": 1.0, "dust": Color(0.42, 0.42, 0.28)},
	"c_drums": {"title": "FUEL DRUMS", "thing": true, "hp": 24, "pts": 80, "boom": 22.0, "soft": 1.0, "chain": 170.0, "spread": 38.0, "dust": Color(0.55, 0.25, 0.18)},
	"c_lorry": {"title": "TRUCK", "thing": true, "hp": 34, "pts": 60, "boom": 12.0, "soft": 0.8, "dust": Color(0.34, 0.36, 0.22)},
	"c_guard": {"title": "WATCHTOWER", "hp": 40, "pts": 60, "boom": 8.0, "soft": 0.8, "fall": "over", "dust": Color(0.42, 0.38, 0.28)},
	"c_tank": {"title": "OIL TANK", "thing": true, "hp": 60, "pts": 120, "boom": 28.0, "soft": 1.0, "chain": 220.0, "spread": 46.0, "dust": Color(0.5, 0.5, 0.5)},
	"c_radar": {"title": "RADAR TRUCK", "thing": true, "hp": 70, "pts": 150, "boom": 14.0, "soft": 0.4, "dust": Color(0.38, 0.40, 0.30)},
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
	"r_tank": {"title": "OIL TANK", "thing": true, "hp": 150, "pts": 200, "boom": 46.0, "soft": 1.0, "chain": 300.0, "spread": 72.0, "dust": Color(0.30, 0.28, 0.27)},
	"r_rack": {"title": "PIPES", "hp": 110, "pts": 80, "boom": 18.0, "soft": 1.0, "chain": 90.0, "spread": 26.0, "dust": Color(0.48, 0.42, 0.38)},
	"r_heater": {"title": "OVENS", "hp": 260, "pts": 160, "boom": 26.0, "soft": 0.7, "chain": 160.0, "spread": 40.0, "dust": Color(0.48, 0.42, 0.38)},
	"r_flare": {"title": "FLARE STACK", "hp": 90, "pts": 160, "boom": 20.0, "soft": 0.3, "fall": "over", "dust": Color(0.55, 0.30, 0.24)},
	"r_derrick": {"title": "OIL DERRICK", "hp": 90, "pts": 140, "boom": 22.0, "soft": 0.8, "fall": "over", "chain": 120.0, "spread": 30.0, "dust": Color(0.42, 0.32, 0.26)},
	"r_pump": {"title": "OIL PUMP", "thing": true, "hp": 40, "pts": 60, "boom": 14.0, "soft": 0.8, "dust": Color(0.42, 0.32, 0.26)},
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
const SMALL := 96                 # bullets never leave less than this of a room (of 255: its front is off, it stands)
const CUTS := 0.22                # broken off below this share of its floors, the whole building comes down
const LEAST := 0.30               # ... and also when less than this is left of it
const TONS := 0.34                # what a cubic metre of building weighs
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
	var plan: Rooms.Plan          # how it is cut into rooms (null: it stands or falls as a whole)
	var rooms: Rooms              # what is left of them (null: still whole)
	var open_row := -1            # which one it is among the damaged ones of its kind
	var top := 10.0               # how high it still stands
	var tame := false             # a small fire: it burns, and that is all
	var hearth := Vector3.ZERO    # where it burns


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
var jobs: Array = []              # wounds that wait for their turn: what wound() takes
var loose := {}                   # Block -> [where it was hit, by us]: something in it may come down
var fresh := {}                   # Blocks whose rooms the graphics chip has yet to see
var spare := {}                   # part -> rows that are free again
var falls: Array[Fall] = []
var wrecked := {}                 # what we brought down: title -> how many
var tons := 0.0
var heaps := 0


## A part of a building on its way down.
class Fall:
	extends RefCounted
	var node: MeshInstance3D
	var rooms: Rooms
	var of: Block
	var first: Transform3D        # as it stood
	var mid0 := Vector3.ZERO      # its middle, then and now
	var mid := Vector3.ZERO
	var half := Vector3.ONE
	var pivot := Vector3.ZERO     # it tips over this ...
	var axis := Vector3.RIGHT
	var turn := 0.02
	var spin := 0.0
	var let_go := 0.9             # ... until it leans this far, then it falls freely
	var over := false             # tips over; or goes straight down into its own dust
	var free := false
	var vel := Vector3.ZERO
	var wait := 0.0
	var lands := -1e9             # it falls no lower than this: on what still stands below it
	var mine := true
	var puff := 0.0
	var size := 1                 # rooms


func _init(game: Game) -> void:
	g = game
	Rooms.reset()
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
		b.top = b.tall
		b.plan = Rooms.plan(b.kind)
		b.at = c + Vector3(q[1], 0, q[2])
		b.at.y = _stand(b)
		b.full = b.k.hp
		b.hp = b.full
		b.seed_of = randf()
		blocks.append(b)
		if b.k.has("ours"):
			shelter = b                               # (only a building like any other until somebody is in it: guard_shelter)
		if b.kind != "c_trees":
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
		if Rooms.plan(kind):
			_pack("open_" + kind, by[kind].size())
		for i in by[kind].size():
			var b: Block = by[kind][i]
			b.row = int(packs[kind][1]) + i
			mm.set_instance_transform(b.row, _stands(b))
			_show(b)
		packs[kind][1] += by[kind].size()
		mm.visible_instance_count = packs[kind][1]
	if not packs.has("heap"):
		_pack("heap", Havoc.HEAPS)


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
	var kind := part.trim_prefix("open_")
	var whole := not part.begins_with("ruin_") and part != "heap"
	mm.mesh = Models.mesh(kind)
	mm.instance_count = more
	mm.visible_instance_count = 0
	var like := Models.make(kind, 1.0, 0.0, whole)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = like.material_override
	mi.layers = like.layers
	like.free()
	var m := mi.material_override as ShaderMaterial
	if KINDS.get(kind, {}).get("round", false):
		m.set_shader_parameter("round_k", 1.0)
	m.set_shader_parameter("heat", 0.30 if whole else 0.42)
	m.set_shader_parameter("glow", 1.0 if World.DAYS[g.world.day].night > 0.5 else -0.25)      # nobody burns lamps by day
	if m.next_pass:
		(m.next_pass as ShaderMaterial).set_shader_parameter("reach", 0.75)      # their dark edges only from close up
	if part != kind:
		Models.open_up(m, Rooms.plan(kind))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	packs[part] = [mm, 0]
	return mm


func _show(b: Block) -> void:
	var burnt := clampf(1.0 - b.hp / b.full, 0.0, 1.0)
	if b.open_row >= 0:                               # (where it is black its rooms know)
		(packs["open_" + b.kind][0] as MultiMesh).set_instance_custom_data(b.open_row, Color(burnt * 0.25, b.seed_of, b.hot, b.rooms.slot()))
	else:
		(packs[b.kind][0] as MultiMesh).set_instance_custom_data(b.row, Color(burnt * 0.9, b.seed_of, b.hot, 0.0))


## Out of the picture.
func _hide(b: Block) -> void:
	var nowhere := Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), b.at + Vector3.DOWN * 500.0)
	if b.open_row >= 0:
		(packs["open_" + b.kind][0] as MultiMesh).set_instance_transform(b.open_row, nowhere)
		if not spare.has(b.kind):
			spare[b.kind] = []
		spare[b.kind].append(b.open_row)
		b.open_row = -1
	else:
		(packs[b.kind][0] as MultiMesh).set_instance_transform(b.row, nowhere)


## From its first wound on, a building's rooms are written down and it is drawn by the shader that looks through the holes.
func _open_up(b: Block) -> bool:
	if b.rooms:
		return true
	if b.plan == null or b.ours or not packs.has("open_" + b.kind):
		return false
	var r := Rooms.take(b.plan)
	if r == null:
		return false
	_hide(b)
	b.rooms = r
	r.write()
	var pack: Array = packs["open_" + b.kind]
	if spare.has(b.kind) and not (spare[b.kind] as Array).is_empty():
		b.open_row = (spare[b.kind] as Array).pop_back()
	else:
		b.open_row = pack[1]
		pack[1] += 1
		(pack[0] as MultiMesh).visible_instance_count = pack[1]
	(pack[0] as MultiMesh).set_instance_transform(b.open_row, _stands(b))
	_show(b)
	return true


## A place in the world, in the building's own metres.
func _own(b: Block, p: Vector3) -> Vector3:
	return (p - b.at).rotated(Vector3.UP, -b.yaw)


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
			var hit: Variant = AABB(Vector3(q.at.x - q.half.x, q.at.y - 4.0, q.at.z - q.half.y), Vector3(q.half.x * 2.0, q.top + 4.0, q.half.y * 2.0)).intersects_segment(a, b)
			if hit != null and a.distance_squared_to(hit) < far:
				if q.plan:                            # through its holes, and past its steps
					var t := Rooms.meets(q.plan, q.rooms.r if q.rooms else q.plan.start, _own(q, a), _own(q, b))
					if t < 0.0:
						continue
					hit = a.lerp(b, t)
					if a.distance_squared_to(hit) >= far:
						continue
				far = a.distance_squared_to(hit)
				best = [q, hit]
	return best


## The building this place is inside of, or null.
func inside(p: Vector3) -> Block:
	if p.y > roofs:
		return null
	for q: Block in cells.get(Vector2i(floori(p.x / CELL), floori(p.z / CELL)), []):
		if absf(p.x - q.at.x) < q.half.x and absf(p.z - q.at.z) < q.half.y and p.y < q.at.y + q.top:
			if q.plan == null or p.y < q.at.y or (q.rooms == null and q.plan.hall):
				return q
			if Rooms.there(q.plan, q.rooms.r if q.rooms else q.plan.start, _own(q, p)):      # past a tower's steps, through a hole
				return q
	return null


## The highest roof within `r` metres of here (0 = nothing stands here): cameras and autopilots stay above it.
func roof_at(x: float, z: float, r := 0.0) -> float:
	var top := 0.0
	for c in _cells(Vector3(x, 0, z), Vector2(r, r)):
		for q: Block in cells.get(c, []):
			if absf(x - q.at.x) < q.half.x + r and absf(z - q.at.z) < q.half.y + r:
				top = maxf(top, q.at.y + q.top)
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
		var reach := 2.6 * pow(power, 0.3333)
		for q in around(at, wide):
			var d := gap(q, at)
			if at.y > q.at.y + q.top + wide:
				continue
			var dmg := power * (1.0 - 0.75 * d / wide) * (1.35 if d < 1.0 else 1.0)
			if dmg < 3.0:
				continue
			if randf() < fire * float(q.k.soft) * minf(dmg / 60.0, 1.0):
				ignite(q, randf_range(18.0, 40.0), _near(q, at))
			if q.plan and not q.ours and q.hp > 0.0:
				var falls_now := dmg >= q.hp
				if d < reach * 0.8:                   # the hole it tears
					var job := [q, Vector3(at.x, minf(at.y, q.at.y + q.top - 1.0), at.z), reach, power / 90.0, 0, 0.85, mine]
					if (d < 1.0 or falls_now) and chain < 5:
						wound(q, job[1], reach, job[3], 0, 0.85, mine)
					elif not falls_now:
						jobs.append(job)
				elif not falls_now:                   # further off: windows and fronts
					jobs.append([q, _near(q, at), 15.0, clampf(dmg / 260.0, 0.15, 0.8), SMALL, 0.25, mine])
			if hurt(q, dmg, at, mine):
				n += 1
	n += _villages(at, power, wide, mine)
	return n


## People are in the stadium: from now on it must not fall, and our own shells on it count against us.
func guard_shelter() -> void:
	if shelter and not shelter.ours:
		shelter.ours = true
		total -= 1


## The place on this building that lies nearest to `at`.
func _near(q: Block, at: Vector3) -> Vector3:
	return Vector3(clampf(at.x, q.at.x - q.half.x, q.at.x + q.half.x), clampf(at.y, q.at.y + 2.0, q.at.y + maxf(q.top - 1.5, 2.5)), clampf(at.z, q.at.z - q.half.y, q.at.z + q.half.y))


func tough(q: Block) -> float:
	return clampf(q.full / 420.0, 0.45, 1.5)


## A bite out of one building: Rooms.bite says what the numbers mean. Returns how many rooms have gone.
func wound(q: Block, at: Vector3, reach: float, hard: float, keep: int, soot: float, mine := true) -> int:
	if q.hp <= 0.0 or not _open_up(q):
		return 0
	var gone := q.rooms.bite(_own(q, at), reach, hard / tough(q), keep, soot)
	fresh[q] = true
	if gone > 0:
		if mine:
			tons += gone * q.plan.cell.x * q.plan.cell.y * q.plan.cell.z * TONS
		loose[q] = [at, mine]
		if gone > 2 and at.distance_squared_to(g.cam.position) < 6.0e6:
			Snd.at("wall", at, g.cam, minf(gone * 0.12, 7.0) - 2.0)
	return gone


## Bullets, up to 25 mm: they break windows, tear fronts off and start small fires. No building ever falls from them.
func peck(q: Block, at: Vector3, dmg: float, mine := true) -> void:
	if q.k.has("thing"):
		hurt(q, dmg, at, mine)
		return
	if q.ours:
		if mine:
			g.friendly_fire(q, dmg)
		return
	wound(q, at, 1.2 + dmg * 0.05, 0.16 + dmg * 0.016, SMALL, 0.10 + dmg * 0.004, mine)
	if randf() < 0.004 * dmg * float(q.k.soft) and q.fire <= 0.0:
		ignite(q, randf_range(7.0, 14.0), at, true)


## A shell bursts on it. one: its line in Seats.GUNS (bite, tear, wall), way: where it was going. True = that brought it down.
func shell(q: Block, at: Vector3, way: Vector3, one: Dictionary, mine := true) -> bool:
	if q.k.has("thing") or q.ours:
		return hurt(q, float(one.wall) * (1.0 if not q.ours else 2.0), at, mine)
	var in_at := at + way * float(one.bite) * 0.30
	var gone := wound(q, in_at, one.bite, one.tear, 0, 0.62, mine)
	if gone > 0:
		g.fx.debris(at - way * 2.0, clampi(gone * 2, 4, 30), 26.0, 1.7, q.k.dust, Vector3(4, 4, 4), -way * 10.0)
	if randf() < float(one.fire) * float(q.k.soft):
		ignite(q, randf_range(16.0, 34.0), at)
	if q.full > 200.0 and not one.has("heavy"):       # (40 mm: small houses, and parts of bigger ones)
		return false
	return hurt(q, one.wall, at, mine)


## Takes from what holds it together. True = that was the end of it.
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
			g.fx.debris(Vector3(from.x, clampf(from.y, q.at.y + 2.0, q.at.y + q.top), from.z), clampi(int(dmg / 16.0), 2, 16), 26.0, 1.6, q.k.dust)
		return false
	_collapse(q, from, mine)
	return true


## at: where it burns. tame: a small fire that goes out again and does no harm to the building.
func ignite(q: Block, secs: float, at := Vector3.INF, tame := false) -> void:
	if q.hp <= 0.0 or q.kind == "c_bridge" or q.ours:
		return
	if q.fire <= 0.0:
		burning.append(q)
		q.tame = tame
		q.hearth = at if at != Vector3.INF else q.at + Vector3(randf_range(-0.8, 0.8) * q.half.x, q.top * randf_range(0.4, 1.0), randf_range(-0.8, 0.8) * q.half.y)
	elif not tame:
		q.tame = false
	q.fire = maxf(q.fire, secs)


func _collapse(q: Block, from: Vector3, mine: bool) -> void:
	q.hp = 0.0
	burning.erase(q)
	loose.erase(q)
	for c in _cells(q.at, q.half):
		(cells[c] as Array).erase(q)
	var wide := q.half.length()
	var stood := minf(q.top, 60.0)
	_hide(q)
	var ruin: Array = packs["ruin_" + q.kind]
	(ruin[0] as MultiMesh).set_instance_transform(ruin[1], _stands(q))
	(ruin[0] as MultiMesh).set_instance_custom_data(ruin[1], Color(0.55, q.seed_of, 0.5 * float(q.k.soft), 0.0))
	ruin[1] += 1
	(ruin[0] as MultiMesh).visible_instance_count = ruin[1]
	g.ground.burn(q.at, wide * 1.25, 0.85)
	if q.kind != "c_trees":
		_score(q, mine)
		if mine:
			tons += (float(q.rooms.stands if q.rooms else q.plan.total) * q.plan.cell.x * q.plan.cell.y * q.plan.cell.z if q.plan else wide * wide * q.tall * 0.15) * TONS
	if q == shelter:
		g.shelter_gone()
	# ---- the noise and the dust
	var boom: float = q.k.boom
	var busy := clampf(1.0 - chain * 0.12, 0.25, 1.0)      # many at once: fewer puffs for each
	chain += 1
	chain_t = 0.6
	if boom > 0.0:
		for i in ceili(clampi(int(wide / 9.0) + 1, 1, 4) * busy):
			var p := q.at + Vector3(randf_range(-0.7, 0.7) * q.half.x, randf_range(0.1, 0.7) * stood, randf_range(-0.7, 0.7) * q.half.y)
			g.strike._later(i * randf_range(0.05, 0.16), func() -> void:
				g.fx.boom(p, boom * 0.55)
				g.bang(p, 0.7))
	g.fx.debris(q.at + Vector3.UP * stood * 0.4, int(clampf(wide * 1.1, 8.0, 46.0) * busy), 30.0 + boom * 0.8, clampf(wide * 0.14, 1.0, 3.4), q.k.dust, Vector3(q.half.x * 1.6, stood * 0.8, q.half.y * 1.6))
	if q.k.soft > 0.3 or q.k.has("chain"):
		g.strike.fires.append([q.at + Vector3.UP * 3.0, clampf(wide * 0.16, 2.0, 6.5), randf_range(40.0, 90.0), randf_range(0.2, 0.8)])
	Snd.at("collapse", q.at, g.cam, minf(wide * 0.10, 5.0) - 2.0)
	if q.k.has("chain"):
		g.strike._later(randf_range(0.12, 0.4), func() -> void: g.strike.blast(q.at + Vector3.UP * 3.0, q.k.chain, float(q.k.chain) * 0.3, q.k.spread))
	elif mine and chain < 4 and randf() < float(q.k.soft) * 0.55:      # gas, oil, whatever was in the cellar
		for i in randi_range(1, Havoc.BLASTS):
			var p := q.at + Vector3(randf_range(-0.6, 0.6) * q.half.x, 3.0, randf_range(-0.6, 0.6) * q.half.y)
			var big := randf_range(9.0, 17.0)
			g.strike._later(randf_range(1.2, 6.5), func() -> void:
				g.fx.boom(p, big)
				g.fx.debris(p, 10, 40.0, 1.3, q.k.dust, Vector3(4, 2, 4))
				g.fx.light(p + Vector3.UP * 6.0, big * 8.0, 0.5)
				g.bang(p, 0.8))
	if q.kind == "c_bridge":                          # whoever was on it goes down with it
		for i in 5:
			g.crush(q.at + Vector3(0, 0, (i - 2) * 18.0) if q.half.y > q.half.x else q.at + Vector3((i - 2) * 18.0, 0, 0), 11.0)
		g.fx.splash(Vector3(q.at.x, 0.5, q.at.z), 30.0)
	if q.kind != "c_trees":
		_topple(q, from, mine)
	if q.rooms:
		q.rooms.give_back()
		q.rooms = null


# ---------------------------------------------------------------- on the way down

## The building itself: it sinks into its own dust, a long one in several parts, or a tower goes over and lands on whatever stands there.
func _topple(q: Block, from: Vector3, mine: bool) -> void:
	var how: String = q.k.get("fall", "")
	if how == "maybe":
		how = "over" if randf() < 0.55 and q.top > q.tall * 0.5 else ""
	var away := Vector3(q.at.x - from.x, 0, q.at.z - from.z)
	if away.length() < 2.0:
		away = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	away = away.normalized().rotated(Vector3.UP, randf_range(-0.5, 0.5))
	if q.plan == null or g.cam.position.distance_to(q.at) > float(Look.of(Look.PIECES_SEEN)) or falls.size() >= int(Look.of(Look.PIECES)) or chain > 5:
		if falls.size() < int(Look.of(Look.PIECES)) + 8:
			var f := _fall_of(q, null, Vector3(0, q.tall * 0.5, 0), Vector3(q.half.x, q.tall * 0.5, q.half.y) if absf(sin(q.yaw)) < 0.7 else Vector3(q.half.y, q.tall * 0.5, q.half.x), mine)
			_send(f, how == "over", away, 0.0, 0.0)
		return
	var r := q.rooms if q.rooms else null
	var all := PackedInt32Array()
	var bytes := r.r if r else q.plan.start
	for i in q.plan.count:
		if bytes[i * 2] > 1:
			all.append(i)
	if all.is_empty():
		return
	var help := r if r else Rooms.new()
	help.p = q.plan
	if how == "over":
		var o := help.piece(all, bytes)
		if o:
			var b := help.box_of(all)
			_send(_fall_of(q, o, b[0], b[1], mine), true, away, 0.0, 0.0)
		return
	# ---- in parts: side by side along its length, each at its own moment
	var n := q.plan.n
	var along_x := n.x >= n.z
	var long := maxi(n.x, n.z)
	var parts := clampi(int(long / 5.0), 1, Havoc.SPLIT)
	var lists: Array[PackedInt32Array] = []
	for k in parts:
		lists.append(PackedInt32Array())
	var a := n.x * n.z
	for i in all:
		var u := i % n.x if along_x else (i % a) / n.x
		var ragged := (i * 7919 >> 4) % 3 - 1             # not cut with a knife
		lists[clampi((u + ragged) * parts / long, 0, parts - 1)].append(i)
	for k in parts:
		if lists[k].is_empty():
			continue
		var o := help.piece(lists[k], bytes)
		if o == null:
			break
		var b := help.box_of(lists[k])
		var f := _fall_of(q, o, b[0], b[1], mine)
		var out := (f.mid - from) * Vector3(1, 0, 1)
		_send(f, false, out.normalized() if out.length() > 1.0 else away, randf_range(0.0, 0.9) if parts > 1 else 0.0, randf_range(0.10, 0.34))


## The piece as a thing of its own. o: its rooms (null = all of the building). mid, half: in the building's metres.
func _fall_of(q: Block, o: Rooms, mid: Vector3, half: Vector3, mine: bool) -> Fall:
	var like := Models.make(q.kind, 1.0, 0.0)
	add_child(like)
	like.transform = _stands(q)
	var m := like.material_override as ShaderMaterial
	m.set_shader_parameter("seed", q.seed_of)
	m.set_shader_parameter("burn", 0.8 if o == null else 0.12)
	m.set_shader_parameter("round_k", 1.0 if q.k.get("round", false) else 0.0)
	m.set_shader_parameter("glow", 1.0 if World.DAYS[g.world.day].night > 0.5 else -0.25)
	if o:
		Models.open_up(m, q.plan, o.slot())
		o.write()
	var f := Fall.new()
	f.node = like
	f.rooms = o
	f.of = q
	f.first = like.transform
	f.mid0 = f.first * mid
	f.mid = f.mid0
	f.half = Vector3(half.z, half.y, half.x) if absf(sin(q.yaw)) > 0.7 else half
	f.mine = mine
	f.size = o.stands if o else 200
	falls.append(f)
	return f


## Which way it goes. over: tips over towards `way`; otherwise down, leaning that way a little.
func _send(f: Fall, over: bool, way: Vector3, wait: float, lean: float) -> void:
	f.over = over
	f.wait = wait
	f.axis = Vector3.UP.cross(way).normalized()
	if over:
		var out := absf(way.x) * f.half.x + absf(way.z) * f.half.z
		f.pivot = f.mid0 + way * out * 0.8 + Vector3.DOWN * f.half.y
		f.turn = 0.015
		f.let_go = randf_range(0.7, 1.25) if f.pivot.y > World.floor_y(f.pivot.x, f.pivot.z) + 9.0 else 1.6
	else:
		f.turn = 0.0
		f.spin = lean / 1.4


func _come_down(dt: float) -> void:
	for f: Fall in falls.duplicate():
		if f.wait > 0.0:
			f.wait -= dt
			continue
		var low := World.floor_y(f.mid.x, f.mid.z)
		var there := false
		if f.over and not f.free:
			f.spin += sin(f.turn + 0.03) * 24.0 / maxf(f.half.y * 2.0, 8.0) * dt
			f.turn += f.spin * dt
			var was := f.mid
			f.mid = f.pivot + (f.mid0 - f.pivot).rotated(f.axis, f.turn)
			f.vel = (f.mid - was) / maxf(dt, 0.001)
			if f.turn > f.let_go:
				f.free = true
				f.spin = minf(f.spin, 0.9)
			there = f.turn > 1.45
		else:
			f.vel.y -= 15.0 * dt
			if not f.over:
				f.vel.y = maxf(f.vel.y, -34.0)
			f.mid += f.vel * dt
			f.turn += f.spin * dt
			there = f.mid.y < (low + minf(f.half.x, f.half.z) * 0.7 if f.over else maxf(low, f.lands) - f.half.y)
			if f.over:                                # it can come down on another house first
				var under := inside(f.mid + Vector3.DOWN * minf(f.half.x, f.half.z) * 0.6)
				there = there or (under != null and under != f.of and under.kind != "c_trees")
		var b := Basis(f.axis, f.turn)
		f.node.global_transform = Transform3D(b, f.mid) * Transform3D(Basis.IDENTITY, -f.mid0) * f.first
		f.puff -= dt
		if f.puff <= 0.0:                             # it leaves dust behind
			f.puff = 0.055 * (1.0 + falls.size() * 0.12) / Havoc.DUST
			var o := Vector3(randf_range(-1, 1) * f.half.x, randf_range(-0.8, 0.5) * f.half.y if f.over else maxf(low + 2.0 - f.mid.y, -f.half.y), randf_range(-1, 1) * f.half.z)
			g.fx.puff(f.mid + (b * o if f.over else o), Vector3(randf_range(-7, 7), randf_range(0, 6), randf_range(-7, 7)), 3.0, randf_range(9, 19), randf_range(1.6, 3.2), (f.of.k.dust as Color).lerp(Color(0.60, 0.56, 0.50), 0.6), 0, 1.0, 1.1)
			if randf() < 0.4:
				g.fx.debris(f.mid + o * 0.8, 2, 9.0, 1.4, f.of.k.dust, Vector3(3, 2, 3), f.vel * 0.7)
		if there:
			falls.erase(f)
			_arrives(f)


## It hits the ground, or the house next door.
func _arrives(f: Fall) -> void:
	var at := f.mid
	f.node.queue_free()
	if f.rooms:
		f.rooms.give_back()
	var wide := maxf(f.half.x, f.half.z)
	var low := World.floor_y(at.x, at.z)
	g.fx.dust(Vector3(at.x, low, at.z), clampf(wide * 1.6, 12.0, 60.0))
	g.shake = maxf(g.shake, clampf(1.0 - at.distance_to(g.cam.position) / (300.0 + wide * 12.0), 0.0, 0.6))
	if not f.over and f.lands > low:                  # its own top, on the floors that were left
		jobs.append([f.of, Vector3(at.x, f.lands - 2.0, at.z), clampf(wide * 0.8, 6.0, 14.0), 1.5, 0, 0.4, f.mine])
		g.fx.debris(Vector3(at.x, f.lands, at.z), 16, 26.0, 2.2, f.of.k.dust, Vector3(wide, 3, wide))
		Snd.at("collapse", at, g.cam, 0.0)
		return
	if not f.over:
		if f.of.hp > 0.0:                             # a part of a building that still stands: it lies at its foot
			_heap(Vector3(at.x, low, at.z), wide)
			Snd.at("collapse", at, g.cam, -3.0)
		return
	# ---- it lies along the way it fell
	var way := f.axis.cross(Vector3.UP).normalized() * -1.0
	var reach := f.half.y
	var n := maxi(int(reach / 8.0), 1)
	var hard := clampf(f.size * 1.1, 60.0, 230.0)
	for i in n:
		var p := at + way * ((i + 0.5) / n * 2.0 - 1.0) * reach
		p.y = World.floor_y(p.x, p.z)
		g.fx.dust(p, 30.0)
		g.fx.debris(p + Vector3.UP * 5.0, 9, 26.0, 2.4, f.of.k.dust, Vector3(16, 6, 16))
		blast(p, hard, 14.0 + minf(wide, 12.0), 0.2, f.mine)
		g.crush(p, 10.0 + minf(wide, 8.0))
		g.ground.burn(p, 13.0, 0.5)
		_heap(p, minf(wide, 13.0))
	Snd.at("boom2", at, g.cam, 5.0)


## Rubble that stays beside a building.
func _heap(at: Vector3, wide: float) -> void:
	if at.y < 0.1:
		g.fx.splash(at + Vector3.UP, wide)
		return
	var pack: Array = packs["heap"]
	var i := heaps % Havoc.HEAPS
	heaps += 1
	var k := clampf(wide / 7.0, 0.35, 2.2) * randf_range(0.85, 1.15)
	(pack[0] as MultiMesh).set_instance_transform(i, Transform3D(Basis(Vector3.UP, randf() * TAU).scaled(Vector3(k, clampf(k, 0.5, 1.4), k)), at + Vector3.UP * (0.5 if not blocks.is_empty() else 0.0)))
	(pack[0] as MultiMesh).set_instance_custom_data(i, Color(0.35, randf(), 0.0, 0.0))
	pack[1] = mini(heaps, Havoc.HEAPS)
	(pack[0] as MultiMesh).visible_instance_count = pack[1]


## Looks at a building that has lost rooms: does the rest hold?
func _settle(q: Block) -> void:
	var from: Vector3 = loose[q][0]
	var mine: bool = loose[q][1]
	loose.erase(q)
	if q.hp <= 0.0 or q.rooms == null:
		return
	var r := q.rooms
	var bytes := r.r.duplicate()
	var cut := r.cut_at()
	if cut >= 0 and cut <= maxi(1, int(q.plan.n.y * CUTS)) or r.stands < q.plan.total * LEAST:
		if q.kind != "c_silos" or r.stands < q.plan.total * 0.5:
			_collapse(q, from, mine)
			return
	var which := r.above(cut) if cut >= 0 else r.loosen()
	if which.is_empty():
		return
	if mine:
		tons += which.size() * q.plan.cell.x * q.plan.cell.y * q.plan.cell.z * TONS
	var b := r.box_of(which)
	var there := _stands(q) * (b[0] as Vector3)
	var out := (from - q.at) * Vector3(1, 0, 1)
	out = out.normalized() if out.length() > 1.0 else Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	q.top = r.top()
	if cut >= 0:                                      # its whole top: over the side that was hit, or straight down on the rest
		g.fx.boom(there + Vector3.DOWN * (b[1] as Vector3).y, 12.0)
		g.bang(there, 0.9)
		if mine:
			var worth := int(float(q.k.pts) * 0.5)
			g.score += worth
			g.damage += worth * 0.06
			g.say_feed("%s LOST ITS TOP  +%d" % [q.k.title, worth], Pix.GOLD)
		wrecked["TOPS"] = int(wrecked.get("TOPS", 0)) + 1
	if which.size() >= Havoc.PIECE_FROM and falls.size() < int(Look.of(Look.PIECES)) and there.distance_to(g.cam.position) < float(Look.of(Look.PIECES_SEEN)):
		var o := r.piece(which, bytes)
		if o:
			var f := _fall_of(q, o, b[0], b[1], mine)
			_send(f, cut >= 0 and randf() < 0.8, out.rotated(Vector3.UP, randf_range(-0.6, 0.6)), 0.0, randf_range(0.10, 0.5))
			if cut >= 0 and not f.over:
				f.lands = q.at.y + q.top
				f.spin *= 0.4
	else:
		g.fx.debris(there, clampi(which.size() * 3, 4, 26), 10.0, 2.0, q.k.dust, (b[1] as Vector3) * 2.0)
		var foot := there + out * 3.0
		foot.y = World.floor_y(foot.x, foot.z)
		g.fx.dust(foot, 14.0)
		if which.size() > 2:
			_heap(foot, 4.0)
	Snd.at("collapse", there, g.cam, minf(which.size() * 0.05, 4.0) - 5.0)
	_show(q)


## Works off what has been hit, no longer than Havoc.BUSY each frame, and shows it.
func _work() -> void:
	var t0 := Time.get_ticks_usec()
	var most := int(Havoc.BUSY * 1000.0)
	while not loose.is_empty():
		_settle(loose.keys()[0])
		if Time.get_ticks_usec() - t0 > most:
			break
	while not jobs.is_empty() and Time.get_ticks_usec() - t0 < most:
		var j: Array = jobs.pop_front()
		wound(j[0], j[1], j[2], j[3], j[4], j[5], j[6])
	for q: Block in fresh:
		if q.rooms:
			q.rooms.write()
	fresh.clear()
	Rooms.show()


# ---------------------------------------------------------------- the enemy's own buildings (Foe, kind "site") break in the same way

## Holes in it. It falls when its strength is gone (Game.harm), not from the holes.
func wound_foe(f: Foe, at: Vector3, reach: float, hard: float, keep: int, soot: float) -> void:
	var pl := f.cut_up
	if pl == null:
		return
	if f.rooms == null:
		f.rooms = Rooms.take(pl)
		if f.rooms == null:
			return
		Models.open_up(f.mats[0], pl, f.rooms.slot())
	var size := float(f.t.size)
	var to := f.body.global_transform.affine_inverse() * at
	var lo := pl.lo + pl.cell * 0.5
	to = to.clamp(lo, pl.lo + pl.cell * (Vector3(pl.n) - Vector3.ONE * 0.5))
	if not f.rooms.solid(to):                         # in the air over a lower part, or in its yard: on to the next wall or roof
		var down := Rooms.meets(pl, f.rooms.r, to, Vector3(to.x, lo.y, to.z))
		if down >= 0.0:
			to.y = lerpf(to.y, lo.y, down)
		else:
			var in_there := pl.lo + pl.cell * Vector3(pl.n) * Vector3(0.5, 0.2, 0.5)
			var u := Rooms.meets(pl, f.rooms.r, to, in_there)
			if u >= 0.0:
				to = to.lerp(in_there, u)
	var gone := f.rooms.bite(to, reach / size, hard, keep, soot)
	if gone > 0:
		var which := f.rooms.loosen()
		if gone + which.size() > 3:
			g.fx.debris(at, clampi((gone + which.size()) * 2, 4, 30), 24.0, 2.0, Color(0.5, 0.48, 0.44), Vector3(8, 5, 8))
			g.fx.dust(Vector3(at.x, World.floor_y(at.x, at.z), at.z), 22.0)
	f.rooms.write()


func _score(q: Block, mine: bool) -> void:
	if q.ours:
		return
	down += 1
	if not mine:
		return
	g.razed += 1
	wrecked[q.k.title] = int(wrecked.get(q.k.title, 0)) + 1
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
		tons += 90.0
		wrecked["VILLAGE HOUSES"] = int(wrecked.get("VILLAGE HOUSES", 0)) + 1
		g.razed += 1
		g.score += 10
		g.damage += 0.4
		g.feed.erase(line)
		g.say_feed("HOUSE DOWN   %d SO FAR" % g.razed, Pix.GOLD)
		line = g.feed.back()


## A shell or a bullet comes down here: is there a house in the way? small: a bullet, which only breaks its windows.
func hit_house(p: Vector3, dmg: float, small := false) -> bool:
	if p.y > 80.0 or p.y > World.floor_y(p.x, p.z) + 9.0 or World.roof_y(p.x, p.z) < p.y or World.roof_y(p.x, p.z) < World.floor_y(p.x, p.z) + 3.0:
		return false
	var c := Vector2i(floori(p.x / 30.0), floori(p.z / 30.0))
	var h := World.house(c.x, c.y)
	if h.is_empty():
		return false
	if small:
		return true
	house_hp[c] = float(house_hp.get(c, 85.0)) - dmg
	if house_hp[c] <= 0.0:
		_house_falls(c, h[0], true, 1)
	return true


# ---------------------------------------------------------------- every frame

func tick(dt: float) -> void:
	chain_t -= dt
	if chain_t <= 0.0:
		chain = 0
	_come_down(dt)
	_work()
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
		if not q.tame:
			if hurt(q, q.full * 0.011 * float(q.k.soft), q.hearth, true):
				continue
			if q.plan and randf() < 0.35:             # it eats its way through the floors
				q.hearth.y = minf(q.hearth.y + 0.4, q.at.y + q.top)
				jobs.append([q, q.hearth + Vector3(randf_range(-4, 4), randf_range(-1, 4), randf_range(-4, 4)), 6.0, 0.10, 0, 0.8, true])
		if not q.tame and randf() < 0.022 * float(q.k.soft):         # it jumps across the street
			for o in around(q.at, q.half.length() + 26.0):
				if o.fire <= 0.0 and randf() < 0.30 * float(o.k.soft):
					ignite(o, randf_range(16.0, 34.0))
					break
		if shown < int(Look.of(Look.BURNING_SEEN)) and q.at.distance_squared_to(g.cam.position) < 9.0e6:
			shown += 1
			var top := q.hearth + Vector3(randf_range(-0.2, 0.2) * q.half.x, randf_range(-1.0, 3.0), randf_range(-0.2, 0.2) * q.half.y)
			g.fx.burn(top, clampf(q.half.length() * 0.16, 2.0, 5.0) * (1.0 if not q.tame else 0.55))
			if q.tame:
				continue
			if shown < 9 and q.half.length() > 9.0 and randf() < 0.5:
				g.fx.column(top, clampf(q.half.length() * 0.13, 2.0, 4.4))
			if randf() < 0.25:
				g.fx.light(top, 60.0 + q.half.length() * 1.6, 1.4, true)
