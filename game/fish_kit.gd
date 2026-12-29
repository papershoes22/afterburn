class_name FishKit
extends Kit
## What the two planes with torpedoes share (kit_cormorant.gd, kit_puffin.gd): letting one go, and the sight for it. The torpedo itself: tin_fish.gd.
## The sight lies on the water: a small ring where it goes in, then the line it will run. The gold ring ahead of a ship is where she will be by then: bring the line on to
## it, and it turns red. One line of words says what is wrong with height or speed, as long as something is.

const LOOKS := 2700.0             # ships as far as this get a ring

var fish: Array[TinFish] = []     # those under way
var run := {}                     # what would come of one let go now (TinFish.plan_of); {} = none in hand
var ends := 0.0                   # ... so many metres of its way are water
var who := ""                     # the ship it would hit, and in how many seconds
var hits_in := 0.0
var ring := Vector3.INF           # where to aim: the nearest ship ahead will be here
var look_t := 0.0


func first_arm() -> String:
	return "GUNS"


## One of its own tips, now: for what happens on the ground, where the others wait (Hands.teach).
func _tip(what: String) -> void:
	if (Snd.opt.told as Dictionary).has(what):
		return
	Snd.opt.told[what] = true
	g.used.erase(what)
	g.hint = what
	g.hint_t = 7.0


func in_hand() -> bool:
	return g.arm == "bomb" and g.kind == "fish" and int(g.load_now.get("fish", 0)) > 0 and not g.player.wheels and g.state == "fly"


## Under the belly, or under a wing (planes.gd: fish).
func from_where() -> Vector3:
	var at: Vector3 = g.plane.fish
	return g.player.position + g.player.att * (at * Vector3(-1.0 if int(g.load_now.get("fish", 0)) % 2 == 0 else 1.0, 1.0, 1.0)) * float(g.plane.size)


## The button for bombs and missiles. With only the guns in hand it takes the first thing in hand that can be dropped.
func release() -> bool:
	if g.arm == "missile":
		if g.bombs > 0:
			g.next_arm(1)
			g.pad.rocket = false                      # (in hand, and no more: letting go takes another press)
			g.strike.gap_t = 0.35
		else:
			Snd.play("empty", -8.0)
			g.say_feed("NOTHING LEFT TO DROP. LAND AT %s FOR MORE" % Sorties.home_name(g.home_at), Pix.RED)
		return true
	if not in_hand():
		return false
	var f := TinFish.new(g, float(g.plane.size) * float(g.plane.get("fish_size", 1.0)))
	add_child(f)
	f.let_go(from_where(), g.player.vel, g.player.att)
	fish.append(f)
	g.load_now["fish"] -= 1
	g.bombs_out += 1
	g.used["bomb"] = true
	g.strike.gap_t = 0.45
	g.strike.sent(f, null, Vector3.INF)
	Snd.play("release", -1.0, 0.72)
	Snd.play("clunk", -6.0, 0.8)
	if int(g.load_now["fish"]) <= 0:                  # the guns again: that is what he needs on the way out
		g.arm = "missile"
	return true


func always(dt: float) -> void:
	for f: TinFish in fish.duplicate():
		if f.step(dt):
			fish.erase(f)
			f.queue_free()
	for m: Dictionary in g.player.moving:             # what is gone from under the plane is gone to look at, too
		if m.kind == "store":
			(m.node as Node3D).visible = int(m.way) <= int(g.load_now.get("fish", 0))


func tick(dt: float) -> void:
	look_t -= dt
	if g.arm == "bomb" and g.bombs == 0:              # nothing left: the guns again
		g.arm = "missile"
	if not in_hand():
		run = {}
		return
	run = TinFish.plan_of(from_where(), g.player.vel, -g.player.att.z)
	if look_t <= 0.0:
		look_t = 0.1
		_look()


## How far its way is free, whom it would hit, and where to aim.
func _look() -> void:
	var start: Vector3 = run.start
	var way: Vector3 = run.way
	var far := TinFish.FAST * (TinFish.RUNS_S - TinFish.UP_S)
	ends = 0.0
	while ends < far and World.land(start.x + way.x * ends, start.z + way.z * ends) < -2.0:
		ends += 45.0
	who = ""
	hits_in = 1e9
	ring = Vector3.INF
	var least := 1e9
	for f in g.foes:
		if not TinFish.can_hit(f) or f.position.distance_to(g.player.position) > LOOKS:
			continue
		var secs := 0.0                               # until it is there, and she has sailed on meanwhile
		var at := f.position
		for i in 4:
			at = f.position + f.vel * (float(run.secs) + TinFish.UP_S + secs)
			secs = Vector2(at.x - start.x, at.z - start.z).length() / TinFish.FAST
		var off := absf(way.signed_angle_to(Vector3(at.x - start.x, 0, at.z - start.z), Vector3.UP))
		if off < 0.9 and secs < TinFish.RUNS_S and secs * (1.0 + off * 4.0) < least:
			least = secs * (1.0 + off * 4.0)
			ring = Vector3(at.x, 0.5, at.z)
		for i in 21:                                  # (a long ship is met sooner or later than her middle)
			var s := secs + (i - 10) * 0.4
			if s > 0.0 and s < hits_in and s * TinFish.FAST < ends and TinFish.under(f, start + way * TinFish.FAST * s - f.position - f.vel * (float(run.secs) + TinFish.UP_S + s)):
				who = f.t.title
				hits_in = s


# ---------------------------------------------------------------- the sight

func draw(c: Control, w: float, h: float) -> void:
	if run.is_empty() or g.view == "sight":
		return
	var hud := c.get_parent() as Hud
	var right: bool = run.no == ""
	var col := (Pix.RED if who != "" else Pix.GOLD) if right else Color(0.62, 0.66, 0.74)
	var start: Vector3 = run.start
	var way: Vector3 = run.way
	var low := h * (0.76 if hud.k > 0.5 else 0.97)
	var q := hud._see(run.at as Vector3)
	if q.z > 0.0 and q.y < low:
		hud._ring(c, Vector2(q.x, q.y), 4.0, col)
	var on := fmod(g.clock * TinFish.FAST, 60.0)      # the dashes run as fast as it will
	while on < ends:
		var a := hud._see(start + way * on + Vector3.UP * 0.5)
		var b := hud._see(start + way * minf(on + 32.0, ends) + Vector3.UP * 0.5)
		if a.z > 0.0 and b.z > 0.0 and a.y < low:
			Pix.line(c, Vector2(a.x, a.y), Vector2(b.x, b.y), Color(col, 0.9 if on < 900.0 else 0.6))
		on += 60.0
	if ring != Vector3.INF:
		q = hud._see(ring)
		if q.z > 0.0:
			hud._ring(c, Vector2(q.x, q.y), 7.0, Pix.GOLD if who == "" else Pix.RED)
	if ring == Vector3.INF or g.player.gear_out or g.player.notch == 3:      # (no ship ahead, or he wants to land: then nobody asks)
		return
	Pix.text(c, Vector2(w * 0.5, h * 0.29), words(), Pix.GREEN if right and who == "" else (Pix.RED if right else Pix.GOLD), 1, 1)


## What the line under the sight says.
func words() -> String:
	if run.is_empty():
		return ""
	match String(run.no):
		"": return "HEIGHT AND SPEED ARE RIGHT" if who == "" else "LET GO: %s, %d S" % [who, int(hits_in + TinFish.UP_S + float(run.secs))]
		"TOO FAST": return "TOO FAST FOR A TORPEDO.  UNDER %d MPH" % roundi(TinFish.TOO_FAST * 2.23694)
		"TOO HIGH": return "TOO HIGH FOR A TORPEDO.  UNDER 60 M"
		"TOO STEEP": return "TOO STEEP FOR A TORPEDO.  LEVEL OUT"
	return "TORPEDO: %s" % run.no
