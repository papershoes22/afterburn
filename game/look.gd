class_name Look
## How much the picture may cost. 0 = NORMAL: the Steam Deck and ordinary PCs, 1 = HEAVY: a big graphics card, 2 = MEDIUM: a newer PC
## without one (it came last, and saves remember the number). Everything that differs stands here, in that order.

const ORDER := [0, 2, 1]                         # from cheap to dear, as the options go through them
const NAMES := ["NORMAL", "HEAVY", "MEDIUM"]

const PUFFS := [9000, 90000, 22000]              # smoke, fire and sparks in the air at once
const SHARDS := [2600, 18000, 6000]              # flying pieces
const LIGHTS := [4, 12, 4]                       # fires and blasts that light up what is near them
const SUN_SIDE := [2048, 4096, 2048]             # the shadow picture, so many pixels a side
const SMOKE_SPLIT := [1, 3, 2]                   # one cloud of smoke is made of so many
const DEBRIS := [1, 5, 2]
const BLAST := [1.0, 1.4, 1.2]                   # the ball of fire, its smoke and its burning pieces, so much bigger (only to look at: what a bomb breaks stays the same)
const BLAST_FROM := 6.0                          # MEDIUM and HEAVY: blasts from this size on get a ball of fire
const PIECES := [16, 56, 28]                     # parts of buildings that fall at the same time; what comes on top only makes dust
const PIECES_SEEN := [2600.0, 5200.0, 3600.0]    # further away than this (metres) they are not worth it
const BURNING_SEEN := [14, 45, 24]               # burning buildings that show flames at the same time
const COLUMNS := [26, 90, 45]                    # so many big fires at once send up a column of smoke
const LINES := [420.0, 1440.0, 720.0]            # the picture is about so many pixels tall (HEAVY: as sharp as a big monitor)
const COARSER := [1, 1, 3]                       # so many steps coarser it may get if the graphics chip can't keep up
const EDGES := [Viewport.MSAA_DISABLED, Viewport.MSAA_4X, Viewport.MSAA_DISABLED]      # HEAVY has no ink lines: its edges are smoothed instead

## The land's shader (terrain.gdshader) gets these numbers instead of its own: every tree and house by itself much further out, smoother
## edges, finer clouds, mountains in the water from further away.
const LAND := {
	"int STEPS": 420, "float NEAT": 0.45, "float HURRY": 240.0, "int PUFFS": 190, "float PUFF_HURRY": 110.0,
	"float TREE_T": 5200.0, "float HOUSE_T": 5600.0, "float WALL_T": 1200.0, "float SHADE_T": 3200.0, "int SHADE_STEPS": 8,
	"int MIRROR_STEPS": 26, "float MIRROR_T": 12000.0, "float MIRROR_GROW": 1.18, "float FINE_W": 11.0, "int SHAFTS": 14,
}

## The same for MEDIUM: trees and houses further out than on a Steam Deck, the rest nearly as cheap.
const LAND_MEDIUM := {
	"float SKIP": 0.9, "float PUFF_S": 2.0,      # (wider steps through the clouds: nobody sees it at this size, and they were a third of the land's time)
	"int STEPS": 220, "float NEAT": 0.9, "float HURRY": 100.0, "float TREE_T": 2600.0, "float HOUSE_T": 2900.0, "float SHADE_T": 1700.0,
	"int MIRROR_STEPS": 13, "float MIRROR_T": 7000.0, "float MIRROR_GROW": 1.45, "float FINE_W": 8.0,
}

const NEXT: Array[String] = ["light", "ground", "matter"]      # (trial: show_next)
const PLAIN := preload("res://terrain.gdshader")

static var level := 0
static var lands := {}                           # the dearer versions by level, each built once
static var lines := 0.0                          # another height, to try it out
static var tried := {}                           # other numbers for the land's shader, to try them out (dev/look_medium.gd)


static func of(what: Array) -> Variant:
	return what[level]


static func land_shader(anew := false) -> Shader:
	if not rich() and not anew:
		return PLAIN
	if not lands.has(level):
		var code := PLAIN.code
		var with: Dictionary = ((LAND if heavy() else LAND_MEDIUM) if rich() else {}).merged(tried, true)
		for k: String in with:
			var at := code.find("const %s = " % k)
			assert(at >= 0, "terrain.gdshader has no " + k)
			var v: Variant = with[k]
			code = code.substr(0, at) + "const %s = %s;" % [k, str(v) if v is int else "%.4f" % v] + code.substr(code.find(";", at) + 1)
		var land := Shader.new()
		land.code = code
		lands[level] = land
	return lands[level]


## MEDIUM and HEAVY: balls of fire, sunbeams, more smoke.
static func rich() -> bool:
	return level > 0


## Only HEAVY: what a graphics chip built into the processor can't carry (soft shadows, shadows on smoke).
static func heavy() -> bool:
	return level == 1


static func tall() -> float:
	return lines if lines > 0.0 else float(LINES[level])


## Bigger pixels lose more of the glow round bright things: they get more of it, so that it looks the same.
static func glow(px: float) -> float:
	return 0.55 * clampf(pow(1440.0 / px, 0.65), 1.0, 2.2) if rich() else 0.55


## Told once at the start, before anything is built. --look 0, 1 or 2, --lines 720
static func begin(args: PackedStringArray, chosen := 0) -> void:
	if args.has("--lines"):
		lines = float(args[args.find("--lines") + 1])
	set_level(int(args[args.find("--look") + 1]) if args.has("--look") else chosen)
	if args.has("--next"):
		show_next(args[args.find("--next") + 1].split("+"))


## Trial switches for the next look (dev/look_next.gd): nothing of it shows unless a test asks for it.
static func show_next(on: PackedStringArray) -> void:
	for k in NEXT:
		RenderingServer.global_shader_parameter_set("next_" + k, 1.0 if k in on else 0.0)
	tried = {"float TRY_LIGHT": float("light" in on), "float TRY_GROUND": float("ground" in on)}
	lands.clear()


static func set_level(n: int) -> void:
	level = clampi(n, 0, 2)
	RenderingServer.global_shader_parameter_set("lavish", 1.0 if heavy() else 0.0)


## The light that spills over the edges of bright things, small and wide.
static func spill(e: Environment, px: float) -> void:
	e.glow_intensity = glow(px)
	for i in 7:
		e.set_glow_level(i, ([0.5, 0.8, 1.0, 1.0, 0.8, 0.6, 0.4] if rich() else [0.6, 0.9, 1.0, 0.7, 0.4, 0.0, 0.0])[i])
