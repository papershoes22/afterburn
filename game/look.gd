class_name Look
## How much the picture may cost. 0 = the Steam Deck and ordinary PCs, 1 = a big graphics card. Everything that differs stands here.

const PUFFS := [9000, 90000]                     # smoke, fire and sparks in the air at once
const SHARDS := [2600, 18000]                    # flying pieces
const LIGHTS := [4, 12]                          # fires and blasts that light up what is near them
const SUN_SIDE := [2048, 4096]                   # the shadow picture, so many pixels a side
const SMOKE_SPLIT := [1, 3]                      # one cloud of smoke is made of so many
const DEBRIS := [1, 5]
const BLAST := 1.4                               # HEAVY: the ball of fire, its smoke and its burning pieces, so much bigger (only to look at: what a bomb breaks stays the same)
const BLAST_FROM := 6.0                          # HEAVY: blasts from this size on get a ball of fire
const PIECES := [16, 56]                         # parts of buildings that fall at the same time; what comes on top only makes dust
const PIECES_SEEN := [2600.0, 5200.0]            # further away than this (metres) they are not worth it
const BURNING_SEEN := [14, 45]                   # burning buildings that show flames at the same time
const COLUMNS := [26, 90]                        # so many big fires at once send up a column of smoke
const LINES := [420.0, 1440.0]                   # the picture is about so many pixels tall (HEAVY: as sharp as a big monitor)

## The land's shader (terrain.gdshader) gets these numbers instead of its own: every tree and house by itself much further out, smoother
## edges, finer clouds, mountains in the water from further away.
const LAND := {
	"int STEPS": 420, "float NEAT": 0.45, "float HURRY": 240.0, "int PUFFS": 190, "float PUFF_HURRY": 110.0,
	"float TREE_T": 5200.0, "float HOUSE_T": 5600.0, "float SHADE_T": 3200.0, "int SHADE_STEPS": 8,
	"int MIRROR_STEPS": 26, "float MIRROR_T": 12000.0, "float MIRROR_GROW": 1.18, "float FINE_W": 11.0,
}

const PLAIN := preload("res://terrain.gdshader")

static var level := 0
static var land: Shader                          # the heavy version, built once
static var lines := 0.0                          # another height, to try it out


static func of(what: Array) -> Variant:
	return what[level]


static func land_shader() -> Shader:
	if not rich():
		return PLAIN
	if land == null:
		var code := PLAIN.code
		for k: String in LAND:
			var at := code.find("const %s = " % k)
			assert(at >= 0, "terrain.gdshader has no " + k)
			var v: Variant = LAND[k]
			code = code.substr(0, at) + "const %s = %s;" % [k, str(v) if v is int else "%.4f" % v] + code.substr(code.find(";", at) + 1)
		land = Shader.new()
		land.code = code
	return land


static func rich() -> bool:
	return level > 0


static func tall() -> float:
	return lines if lines > 0.0 else float(LINES[level])


## Bigger pixels lose more of the glow round bright things: they get more of it, so that it looks the same.
static func glow(px: float) -> float:
	return 0.55 * clampf(pow(1440.0 / px, 0.65), 1.0, 2.2) if rich() else 0.55


## Told once at the start, before anything is built. --look 1, --lines 720
static func begin(args: PackedStringArray, chosen := 0) -> void:
	if args.has("--lines"):
		lines = float(args[args.find("--lines") + 1])
	set_level(int(args[args.find("--look") + 1]) if args.has("--look") else chosen)


static func set_level(n: int) -> void:
	level = clampi(n, 0, 1)
	RenderingServer.global_shader_parameter_set("lavish", float(level))


## The light that spills over the edges of bright things, small and wide.
static func spill(e: Environment, px: float) -> void:
	e.glow_intensity = glow(px)
	for i in 7:
		e.set_glow_level(i, ([0.5, 0.8, 1.0, 1.0, 0.8, 0.6, 0.4] if rich() else [0.6, 0.9, 1.0, 0.7, 0.4, 0.0, 0.0])[i])
