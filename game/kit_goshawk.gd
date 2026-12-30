extends Flight
## GOSHAWK: two drones ride on its wings. The trick button sends them after somebody, and once more calls them back; held, they fly out to the side with flares and
## a lot of noise, and the missiles that are after him go for them. They let go the first time they are needed, and are back on the wings after a landing.

const ON_WING := Vector3(4.2, 0.98, 1.3)      # where they hang, in the model's own metres (tools/flock.py)
const PLACE := Vector3(31.0, 3.0, -7.0)       # where they fly beside him: to the side, up, back
const HEAVY := 0.06               # what each of them adds to its drag ...
const LAZY := 0.07                # ... and takes away from how fast it rolls
const POINTS := 11.0              # so near to where he points somebody has to be (degrees), and so near to him (m)
const FAR := 6500.0
const NEAR := 1100.0              # beside him they go for whoever comes nearer than this
const ON := 4200.0                # one down, they take the next one, as far from him as this
const DRAW_S := 14.0              # so long they draw missiles away, and so long they need until they can do it again
const DRAW_AGAIN := 12.0
const WIDE := 164.0               # their panel
const COLOURS := {"wing": Pix.PAPER, "place": Pix.BLUE, "strike": Pix.GOLD, "draw": Pix.FIRE, "lost": Pix.DIM}
const WORDS := {"wing": "ON WINGS", "place": "WITH YOU", "strike": "ATTACKING", "draw": "DECOYS", "lost": "LOST"}

var wing: Array[bool] = [true, true]      # still on it: right, left
var gone: Array[bool] = [false, false]
var target: Foe                   # whom they were sent after ...
var after_him := false                # ... and that they were (he may be gone by now)
var aimed: Foe                    # ... and whom he points at now: the button would send them there
var aim_t := 0.0
var draw_t := 0.0
var again_t := 0.0
var clean := 0.0                  # its drag with nothing on its wings
var quick := 0.0                  # ... and how fast it rolls then


func _init(game: Game) -> void:
	super(game)
	team = [null, null]


func fresh() -> void:
	for i in 2:
		var w := team[i]
		team[i] = null
		if w and is_instance_valid(w):                # (they have come down with him, or they fly home)
			_forget(w)
			if g.player.wheels:
				g.drop(w)
			else:
				w.leave()
				w.mates = []
				w.fled = true
	wing = [true, true]
	gone = [false, false]
	_forget_him()
	draw_t = 0.0
	again_t = 0.0
	_show()


func needs() -> bool:
	return wing.has(false)


# ---------------------------------------------------------------- orders

func trick(held: bool) -> void:
	if g.player.wheels:
		say("DRONES: ONLY IN THE AIR", Pix.DIM, "empty")
		return
	if gone[0] and gone[1]:
		say("NO DRONES LEFT. LAND FOR NEW ONES", Pix.RED, "empty")
		return
	if held:
		_draw_them()
		return
	if not is_instance_valid(target):
		target = null
	var f := meant(POINTS, FAR, target)
	if f == null:
		_back()
		return
	if not hurtable(f):
		say("%s: THEIR GUNS ARE TOO SMALL" % f.t.title, Pix.DIM, "empty")
		return
	var fell := _let_go()
	target = f
	after_him = true
	draw_t = 0.0
	for w in team:
		if w:
			w.strike(f)
	say("DRONES: ATTACK %s" % f.t.title, Pix.GOLD, "release" if fell else "click")


func _forget_him() -> void:
	target = null
	after_him = false


func _back() -> void:
	var fell := _let_go()
	_forget_him()
	draw_t = 0.0
	for w in team:
		if w:
			w.leave()
	say("DRONES: STAY WITH ME" if fell else "DRONES: BACK TO ME", Pix.BLUE, "release" if fell else "click")


func _draw_them() -> void:
	if draw_t > 0.0 or again_t > 0.0:
		say("DRONES: STILL AT IT" if draw_t > 0.0 else "DRONES: FLARES IN %d S" % ceili(again_t), Pix.DIM, "empty")
		return
	_let_go()
	_forget_him()
	draw_t = DRAW_S
	for w in team:
		if w:
			w.leave()
			w.job = "draw"
	say("DRONES: DRAW THEIR MISSILES", Pix.FIRE, "charge")


## Off the wings, if they still hang there: a step down and to the side first.
func _let_go() -> bool:
	if not wing.has(true):
		return false
	var p := g.player
	for i in 2:
		if not wing[i]:
			continue
		wing[i] = false
		var out := 1.0 if i == 0 else -1.0
		var w := Wingman.call_in(g, "chick", p.position + p.pose() * (ON_WING * Vector3(out, 1, 1)) * float(g.plane.size), p.ahead(), p.speed)
		_join(i, w, PLACE * Vector3(out, 1, 1))
		w.mode = "break"
		w.mode_t = 0.7
		w.break_dir = (p.ahead() + p.frame.x * out * 0.22 - p.frame.y * 0.10).normalized()
		g.fx.puff(w.position, p.vel * 0.9, 1.0, 3.0, 0.4, Color(0.95, 0.96, 0.98), 0, 0.0, 0.5)
	_show()
	Snd.play("clunk", -3.0, 1.25)
	Snd.rumble(0.4, 0.2, 0.15)
	return true


func _show() -> void:
	for m: Dictionary in g.player.moving if g.player else []:
		if m.kind == "chick":
			(m.node as Node3D).visible = wing[0 if float(m.side) > 0.0 else 1]
	if g.shade:                                       # (its flat shadow, near the ground)
		g.shade.mesh = Models.mesh("goshawk" if wing.has(true) else "goshawk_b")


func _lost(i: int) -> void:
	gone[i] = true
	say("DRONE LOST" if not gone.all(func(q: bool) -> bool: return q) else "BOTH DRONES LOST. LAND FOR NEW ONES", Pix.RED, "jam")


# ---------------------------------------------------------------- every moment

func tick(dt: float) -> void:
	var p := g.player
	if clean == 0.0:
		clean = p.cd0
		quick = p.roll_rate
	p.cd0 = clean * (1.0 + HEAVY * wing.count(true))
	p.roll_rate = quick * (1.0 - LAZY * wing.count(true))
	again_t = maxf(again_t - dt, 0.0)
	aim_t -= dt
	if aim_t <= 0.0:
		aim_t = 0.1
		aimed = meant(POINTS, FAR, target if is_instance_valid(target) else null) if not p.wheels else null
	if after_him and (not is_instance_valid(target) or not can(target)):
		target = null
		after_him = false
		if draw_t <= 0.0 and not _goes_on():
			say("DRONES: DONE, COMING BACK", Pix.BLUE)
	elif after_him and here() > 0 and team.all(func(w: Wingman) -> bool: return w == null or w.job == "place"):      # (hills all round it: they have tried)
		_forget_him()
		say("DRONES: CAN'T GET AT IT, COMING BACK", Pix.DIM)
	if draw_t > 0.0:
		_draws(dt)
	elif not p.wheels and not after_him:
		_guard(dt, NEAR, 2)


## One down: they take the next one by themselves, whoever in the air is nearest to them, as long as he is not too far from their leader. (The button calls them back.)
func _goes_on() -> bool:
	var best: Foe = null
	var least := INF
	for f in g.foes:
		if not f.kind in ["air", "path"] or not can(f) or not hurtable(f) or f.position.distance_to(g.player.position) > ON:
			continue
		for w in team:
			if w and w.position.distance_to(f.position) < least:
				least = w.position.distance_to(f.position)
				best = f
	if best == null:
		return false
	target = best
	after_him = true
	for w in team:
		if w:
			w.strike(best)
	say("DRONES: NEXT ONE, %s" % best.t.title, Pix.GOLD)
	return true


## Whatever flies at him goes for the nearest of them, as soon as that one is far enough out.
func _draws(dt: float) -> void:
	draw_t -= dt
	for m in g.rockets:
		if m.mine or m.lost or m.target != g.player:
			continue
		var best: Wingman = null
		var far := 2500.0
		for w in team:
			if w and w.job == "draw" and w.position.distance_to(g.player.position) > 90.0 and w.position.distance_to(m.position) < far:
				far = w.position.distance_to(m.position)
				best = w
		if best:
			m.target = best
			g.say_feed("MISSILE GOES FOR A DRONE", Pix.BLUE)
	if draw_t <= 0.0:
		again_t = DRAW_AGAIN
		for w in team:
			if w:
				w.leave()
		if here() > 0:
			say("DRONES: OUT OF FLARES, COMING BACK", Pix.BLUE)


## (Whoever has them for a target already stays with them. A new missile takes the noisy one.)
func bait(f: Foe) -> Craft:
	return super(f) if draw_t <= 0.0 or f.position.distance_to(g.player.position) > GUNS else _noisiest(f)


func _noisiest(f: Foe) -> Craft:
	var best: Wingman = null
	for w in team:
		if w and (best == null or w.position.distance_to(f.position) < best.position.distance_to(f.position)):
			best = w
	return best


func tips() -> Array:
	return [["kit_goshawk_one", 3.0, "POINT AT AN ENEMY.  %s: BOTH DRONES ATTACK IT" % Main.key("seat")], ["kit_goshawk_two", 15.0, "%s AGAIN: THEY COME BACK TO YOU" % Main.key("seat")],
		["kit_goshawk_three", 27.0, "HOLD %s: THEY DRAW MISSILES AWAY FROM YOU" % Main.key("seat")]]


# ---------------------------------------------------------------- what he sees of them

func _state(i: int) -> String:
	if wing[i]:
		return "wing"
	var w := team[i]
	return "lost" if w == null else ("strike" if w.job == "bomb" else w.job)


## The drones' own panel, always there: who still flies, how many small missiles each has, what they are doing, and what the button would do now. And on the enemy he points at: the button itself.
func draw(c: Control, w: float, _h: float) -> void:
	_on_them(c)
	var at := Vector2(w - WIDE - 4.0, 34.0)           # (high up: further down one of them flies behind it)
	Pix.panel(c, Rect2(at, Vector2(WIDE, 35)), Color(0.04, 0.05, 0.10, 0.62), Color(0.3, 0.33, 0.42, 0.7))
	Pix.text(c, at + Vector2(5, 5), "DRONES", Pix.DIM)
	var word := ""
	for i: int in [1, 0]:                             # the left one on the left
		var s := _state(i)
		var x := at.x + 46.0 + 27.0 * (1 - i)
		_mark(c, Vector2(x, at.y + 4.0), s, COLOURS[s])
		var left := int(Foe.TYPES.chick.darts) if team[i] == null else team[i].darts
		for n in int(Foe.TYPES.chick.darts) if s != "lost" else 0:
			c.draw_rect(Rect2(x + 10.0 + n * 4.0, at.y + 4.0, 2, 7), Pix.PAPER if n < left else Color(0.25, 0.27, 0.34))
		if s != "lost" or word == "":
			word = s
	Pix.text(c, at + Vector2(WIDE - 4.0, 5.0), WORDS[word] if draw_t <= 0.0 or fmod(draw_t, 0.5) < 0.35 else "", COLOURS[word] if word != "lost" else Pix.RED, 1, 2)
	var tap := _would()
	Pix.text(c, at + Vector2(5, 15), tap[0], tap[1])
	var key := Main.key("seat")
	var hold := ["HOLD %s: DRAW MISSILES" % key, Pix.PAPER]
	if gone[0] and gone[1]:
		hold = ["", Pix.DIM]
	elif draw_t > 0.0:
		hold = ["DRAWING THEM AWAY: %d S" % ceili(draw_t), Pix.FIRE]
	elif again_t > 0.0:
		hold = ["NEW FLARES IN %d S" % ceili(again_t), Pix.DIM]
	Pix.text(c, at + Vector2(5, 25), hold[0], hold[1])


## What a tap on the button would do now.
func _would() -> Array:
	var key := Main.key("seat")
	if gone[0] and gone[1]:
		return ["LAND FOR NEW ONES", Pix.RED]
	if g.player.wheels:
		return ["THEY START WITH YOU", Pix.DIM]
	if is_instance_valid(aimed) and can(aimed):
		return ["%s: ATTACK %s" % [key, str(aimed.t.title).left(12)], Pix.GOLD] if hurtable(aimed) else ["%s: TOO THICK" % str(aimed.t.title).left(12), Pix.DIM]
	if after_him or draw_t > 0.0:
		return ["%s: BACK TO ME" % key, Pix.BLUE]
	return ["POINT AT AN ENEMY", Pix.DIM]


## In the picture: the button on the one he points at, and a word on the one they are after.
func _on_them(c: Control) -> void:
	if after_him and is_instance_valid(target):
		var q := see(c, Choice.middle(target))
		if q.z > 0.0:
			Pix.text(c, Vector2(q.x, q.y - 22.0), "DRONES", Pix.GOLD, 1, 1)
	if is_instance_valid(aimed) and can(aimed) and hurtable(aimed) and not g.player.wheels and not (gone[0] and gone[1]):
		var q := see(c, Choice.middle(aimed))
		if q.z > 0.0:
			var word := "%s: DRONES" % Main.key("seat")
			Pix.panel(c, Rect2(roundf(q.x - Pix.wide(word) * 0.5) - 3.0, roundf(q.y) + 13.0, Pix.wide(word) + 6.0, 11.0), Color(0.04, 0.05, 0.10, 0.70), Color(Pix.GOLD, 0.7))
			Pix.text(c, Vector2(q.x, q.y + 15.0), word, Pix.GOLD, 1, 1)


## A small jet seen from above; a lost one is only its outline, crossed out.
func _mark(c: Control, p: Vector2, s: String, col: Color) -> void:
	p = p.round()
	c.draw_rect(Rect2(p + Vector2(-1, -1), Vector2(9, 9)), Color(0.04, 0.05, 0.10, 0.62))
	if s == "lost":
		for i in 7:
			c.draw_rect(Rect2(p + Vector2(i, i), Vector2.ONE), Pix.RED)
			c.draw_rect(Rect2(p + Vector2(6 - i, i), Vector2.ONE), Pix.RED)
		return
	c.draw_rect(Rect2(p + Vector2(3, 0), Vector2(1, 7)), col)
	c.draw_rect(Rect2(p + Vector2(1, 3), Vector2(5, 1)), col)
	c.draw_rect(Rect2(p + Vector2(0, 4), Vector2(7, 1)), col)
	c.draw_rect(Rect2(p + Vector2(2, 6), Vector2(3, 1)), col)
