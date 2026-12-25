class_name Look
## How much the picture may cost. 0 = the Steam Deck and ordinary PCs, 1 = a big graphics card. Everything that differs stands here.

const PUFFS := [9000, 48000]                     # smoke, fire and sparks in the air at once
const SHARDS := [1800, 9000]                     # flying pieces
const LIGHTS := [4, 12]                          # fires and blasts that light up what is near them
const SUN_SIDE := [2048, 4096]                   # the shadow picture, so many pixels a side
const SMOKE_SPLIT := [1, 3]                      # one cloud of smoke is made of so many
const DEBRIS := [1, 3]
const LINES := [420.0, 420.0]                    # the picture is about so many pixels tall

static var level := 0
static var lines := 0.0                          # another height, to try it out


static func of(what: Array) -> Variant:
	return what[level]


static func rich() -> bool:
	return level > 0


static func tall() -> float:
	return lines if lines > 0.0 else float(LINES[level])


## Bigger pixels lose more of the glow round bright things: they get more of it, so that it looks the same.
static func glow(px: float) -> float:
	return 0.55 * clampf(pow(1440.0 / px, 0.65), 1.0, 2.2) if rich() else 0.55


## Told once at the start, before anything is built. --look 1, --lines 720
static func begin(args: PackedStringArray) -> void:
	if args.has("--look"):
		level = clampi(int(args[args.find("--look") + 1]), 0, 1)
	if args.has("--lines"):
		lines = float(args[args.find("--lines") + 1])
	RenderingServer.global_shader_parameter_set("lavish", float(level))
