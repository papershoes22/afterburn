extends Node
## The player's planes with pieces missing (wounds.gd). res://dev/look_wounds.tscn -- --fly = without a picture: can each still be flown, in every way of steering, and what does it cost? Without --fly:
## pictures, --out DIR --only merlin,kite --look 1. A line "AB BAD" is something a player couldn't live with.

const DT := 1.0 / 60.0
const CASES := {"whole": [], "a wing tip": ["tip_l"], "half a wing": ["wing_l"], "one aileron": ["ail_l"], "no ailerons": ["ail_l", "ail_r"], "half the tail": ["stab_l"], "no tail": ["stab_l", "stab_r"],
	"no fin": ["fin", "fin_l", "fin_r"], "an engine": ["eng", "eng_l"], "tip and half the tail": ["tip_l", "stab_r"]}
## (He does what the manual says: without a tail, and in full real with half a wing, he turns gently; in full real without a tail he keeps his height with the throttle. A tailless plane may wander further.)
const WAYS: Array[String] = ["simple", "assisted", "full real", "circle"]

var bad := 0
var off := 0.0                    # how long it has leaned the wrong way: he holds against that, like anybody


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var only: PackedStringArray = a[a.find("--only") + 1].split(",") if a.has("--only") else PackedStringArray(["merlin", "swift", "kite", "albatross", "nightjar", "goshawk", "puffin", "cormorant"])
	Snd.deaf = true
	add_child(Snd.new())
	if a.has("--list"):                              # what each plane can lose, and where it is cut
		for pl: Dictionary in Planes.LIST:
			var g := _game(pl.id)
			if g.wounds.on:
				print("CUT %s %.3f %.3f" % [pl.id, g.wounds.tip_in, g.wounds.wing_in])
			print("AB %-10s %s" % [pl.id, "only its hull" if not g.wounds.on else ", ".join(g.wounds.parts.keys().map(func(n: String) -> String: return n + (" %s" % str((g.wounds.parts[n].cut as Vector4).snappedf(0.01)) if g.wounds.parts[n].has("cut") else "")))])
			g.free()
		get_tree().quit()
		return
	if a.has("--fly"):
		for id in only:
			for what: String in CASES:
				_fly(id, what)
		print("AB DONE %d bad" % bad)
		get_tree().quit()
		return
	Look.set_level(int(a[a.find("--look") + 1]) if a.has("--look") else 0)
	await _pictures(only, a[a.find("--out") + 1])
	get_tree().quit()


func _game(id: String) -> Game:
	var g := Game.new()
	g.plane = Planes.find(id)
	add_child(g)
	g.begin(-1)
	g.steps = []
	g.sortie = 0
	g.safe = 1e9
	for f in g.foes.duplicate():
		g.drop(f)
	return g


func _break(g: Game, what: String) -> bool:
	var any: bool = (CASES[what] as Array).is_empty()
	for n: String in CASES[what]:
		if g.wounds.parts.has(n):
			g.wounds.lose(n)
			any = true
	return any


## A minute of flying by somebody who isn't very good: hold this height, then half a circle to either side, then slow down to land. Straight on the craft, so that every way of steering gets the same hand.
func _fly(id: String, what: String) -> void:
	var line := "AB %-10s %-22s" % [id, what]
	for way in 4:
		seed(3)
		Snd.opt.steer = way
		var g := _game(id)
		var p := g.player
		p.position = Vector3(9000, 1400, 6500)
		p.speed = p.cruise
		p.face(Vector3.FORWARD)
		if not _break(g, what):
			g.free()
			return
		var low := 1e9
		var high := -1e9
		var turned := [0.0, 0.0]
		var room := 700.0 if what == "no tail" and way == 2 else 420.0
		off = 0.0
		for i in int(75.0 / DT):
			var t := i * DT
			var side := 0.0 if t < 25.0 else (1.0 if t < 45.0 else (-1.0 if t < 65.0 else 0.0))
			_hand(p, way, 1400.0, side)
			var was := p.ahead()
			p.fly(DT)
			g.wounds.tick(DT)
			if t < 25.0 and t > 6.0:
				low = minf(low, p.position.y)
				high = maxf(high, p.position.y)
			elif side != 0.0:
				turned[0 if side < 0.0 else 1] += Vector2(was.x, was.z).angle_to(Vector2(p.ahead().x, p.ahead().z)) * side
		var held := p.eng_k <= 0.0 or low > 1400.0 - room and high < 1400.0 + room
		var ok: bool = held and turned[0] > 0.4 and turned[1] > 0.4 and p.position.y > (350.0 if p.eng_k > 0.0 else 0.0)      # (without its only engine it has to come down)
		bad += int(not ok)
		line += "| %s%-9s %5d to %4d m, %3.0f and %3.0f deg in 20 s, ends %4d m %3d km/h " % ["" if ok else "BAD ", WAYS[way], int(low - 1400.0), int(high - 1400.0), rad_to_deg(turned[0]), rad_to_deg(turned[1]), int(p.position.y), int(p.speed * 3.6)]
		g.free()
	print(line)


func _hand(p: Craft, way: int, high: float, side: float) -> void:
	var up := clampf((high - p.position.y) * 0.004 - p.vel.y * 0.012, -0.5, 0.6)
	if p.eng_k <= 0.0:                                # a glider: down along a slope of one in eight
		up = clampf((-0.12 * p.speed - p.vel.y) * 0.02, -0.4, 0.4)
	p.auto = way == 0
	p.guided = way == 3
	p.bare = way == 2
	p.by_lever = way > 0
	p.lever = clampf(0.72 + (p.cruise - p.speed) * 0.012, 0.0, 1.0)
	if way == 2 and p.tail_k <= 0.0:
		p.lever = clampf(0.6 + (high - p.position.y) * 0.002 - p.vel.y * 0.02, 0.0, 1.0)
	p.push = 0.0
	p.rudder = 0.0
	if way == 0:
		p.want = Vector2(side * 0.8, up)
		return
	if way == 3:
		var dir := p.ahead()
		dir = Vector3(dir.x, 0, dir.z).normalized().rotated(Vector3.UP, -side * 0.35)
		p.guide = (dir + Vector3.UP * up * 0.6).normalized()
		p.stick = Vector2.ZERO
		return
	var tilt := atan2(p.att.x.y, p.att.y.y)           # to the left is more than nothing
	var want := -side * (0.95 if p.tail_k > 0.0 and (way == 1 or minf(p.area.x, p.area.y) > 0.7) else 0.6)
	off = clampf(off + (tilt - want) * DT * 0.7, -0.8, 0.8)
	p.stick = Vector2(clampf((tilt - want) * 1.1 - p.rates.z * 0.25 + off, -1.0, 1.0), clampf((0.30 if side != 0.0 else 0.0) + up, -0.6, 0.9))
	p.rudder = clampf((tilt - want) * 0.8, -1.0, 1.0) if p.ail_k < 0.3 else 0.0


func _pictures(only: PackedStringArray, out: String) -> void:
	for id in only:
		for what: String in CASES if not OS.get_cmdline_user_args().has("--three") else ["half a wing", "a wing tip", "no tail", "no fin"]:      # (--three: the ones where most can look wrong)
			if what == "whole":
				continue
			seed(5)
			var g := _game(id)
			g.world.set_day("noon")
			g.player.position = Vector3(9000, 900, 6500)
			g.player.speed = g.player.cruise
			g.player.face(Vector3.FORWARD)
			for i in 12:
				g.tick(DT)
			if not _break(g, what):
				g.queue_free()
				await get_tree().process_frame
				continue
			for i in 26:
				g.pad.steer = Vector2.ZERO
				g.tick(DT)
				await get_tree().process_frame
			var far: float = maxf(g.plane.nose + g.plane.tail, (g.plane.tips as Vector3).x * 2.0) * float(g.plane.size) * 1.05
			g.cam.position = g.player.position + g.player.att * (Vector3(-0.75, 0.55, 0.95).normalized() * far)
			g.cam.look_at(g.player.position)
			for i in 3:
				await get_tree().process_frame
			get_viewport().get_texture().get_image().save_png("%s/%s_%s.png" % [out, id, what.replace(" ", "_")])
			g.queue_free()
			await get_tree().process_frame
